"""Builds Fieldkit/RecipeData.lua: every recipe of every profession, with materials, product,
skill colours and where the recipe comes from.
Forever data from the ForeverDB API (tools/raw/<profession>.json, see fetch_professions.py),
Classic fallback from the CMaNGOS Classic DB (tools/raw/cm_sources.json, see cm_extract.py):
binding of the recipe item, drop chances ForeverDB does not know, where drop NPCs stand.
    python3 tools/build_recipes.py tools/raw RecipeData.lua
"""
import json, os, re, sys

RAW, OUT = sys.argv[1], sys.argv[2]
SLUGS = ["alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring",
         "mining", "cooking", "first-aid", "herbalism", "skinning", "fishing"]
SLUG2KEY = {"first-aid": "firstaid"}
# From Blizzard's hotfixes of 17 Dec 2026, not in the ForeverDB recipe data (by recipe itemId):
# recipes that no longer bind when picked up, and quests to finish before buying the recipe.
BIND_FIX = {i: 2 for i in (250174, 250175, 250176, 250177, 250178, 250180, 250183, 250189, 249488)}
# all 18 leg recipes of Aisarra Nightmeadow (Guardians of Hyjal)
NEEDS_QUEST = {i: (96344, "Friendly Advice") for i in (
    273952, 273956, 273960, 273964, 273968, 273972, 273976, 273980, 273984,
    273988, 273992, 273996, 274000, 274004, 274008, 274012, 274016, 276542)}
INVIS = re.compile(r"[\u200b-\u200f\u2060-\u206f\ufeff]")


def clean(o):
    """ForeverDB marks its texts with invisible characters: never ship them."""
    return json.loads(INVIS.sub("", json.dumps(o, ensure_ascii=False)))


def lstr(s):
    s = INVIS.sub("", s or "").replace("\\", "\\\\").replace('"', '\\"').replace("\n", " ")
    return '"' + s + '"'


def num(v):
    if v is None:
        return "nil"
    if isinstance(v, float):
        return ("%.2f" % v).rstrip("0").rstrip(".")
    return str(v)


cm = json.load(open(os.path.join(RAW, "cm_sources.json")))
cmrec = cm["recipes"]          # recipe item id -> Classic sources
cmnpc = cm["npcs"]             # creature id -> name, levels, first spawn (world coords)
cmloot = cm["loot"]            # recipe item id -> [(creature, chance %)]

SIDE = {"alliance": "A", "horde": "H", "both": "B"}
npcs = {}      # npcId -> (name, mapId, x, y, side, seen, zone): vendors (zone coordinates)
npcw = {}      # npcId -> (name, continent, worldX, worldY, minLevel, maxLevel): drop creatures
build = None
stats = {"recipes": 0, "vendor": 0, "drop": 0, "quest": 0, "trainer": 0, "auto": 0, "bind": 0, "chanceCM": 0}
profs_out = []

for slug in SLUGS:
    d = clean(json.load(open(os.path.join(RAW, slug + ".json"))))
    build = d["meta"]["build"]
    key = SLUG2KEY.get(slug, slug)
    lines = []
    for r in d["recipes"]:
        lf = r.get("learnedFrom") or {}
        src = lf.get("sources") or {}
        ways = src.get("ways") or []
        sk = r.get("skill") or {}
        mk = r.get("makes") or {}
        learn = src.get("learnAtSkill") or sk.get("orange") or 1
        cmin = mk.get("countMin") or mk.get("count") or 1
        cmax = mk.get("countMax") or mk.get("count") or cmin
        reag = []
        for g in r.get("reagents") or []:
            if g.get("itemId"):
                reag += [str(g["itemId"]), str(g.get("count") or 1)]
        ri = (src.get("recipeItem") or {}).get("itemId") or 0
        c = cmrec.get(str(ri)) if ri else None
        bind = c["bind"] if c else None
        bind = BIND_FIX.get(ri, bind)
        if bind is not None:
            stats["bind"] += 1
        # vendors (Forever data, zone coordinates)
        vend = []
        for fac in ("alliance", "horde"):
            for v in (src.get("vendors") or {}).get(fac) or []:
                nid = v.get("npcId")
                if not nid or nid in [int(x) for x in vend[0::4]]:
                    continue
                old = npcs.get(nid)
                seen = bool(v.get("seenInForever")) or (old and old[5])
                npcs[nid] = (v.get("name") or "?", v.get("mapId") or 0, v.get("x") or 0, v.get("y") or 0,
                             SIDE.get((v.get("faction") or "").lower(), "B"), seen, v.get("zone") or "")
                limit = v.get("limitedStockCount") or (1 if v.get("limitedStock") else 0)
                vend += [str(nid), str(v.get("pricePerItem") and int(round(v["pricePerItem"])) or v.get("price") or 0),
                         str(limit), "1" if v.get("seenInForever") else "0"]
        # drops: creatures with chance in % (-1 = unknown); objects by name; world drops as a level range
        drops, objs, world = [], [], None
        loot = {c_: ch for c_, ch in cmloot.get(str(ri), [])}
        for dr in src.get("drops") or []:
            kind = dr.get("kind")
            if kind == "world drop":
                lv = dr.get("creatureLevels") or [0, 0]
                world = (lv[0] or 0, lv[-1] or 0)
            elif kind == "object":
                if dr.get("from") and dr["from"] not in objs:
                    objs.append(dr["from"])
            elif dr.get("npcId"):
                nid = dr["npcId"]
                ch = dr.get("chancePercent")
                if ch is None and nid in loot:
                    ch = loot[nid]; stats["chanceCM"] += 1
                drops.append((nid, -1 if ch is None else ch, dr.get("from") or "?"))
        drops.sort(key=lambda x: -x[1])
        drops = drops[:5]
        dout = []
        for nid, ch, name in drops:
            w = cmnpc.get(str(nid))
            if nid not in npcw:
                if w and w.get("pos"):
                    p = w["pos"]
                    npcw[nid] = (w["name"], p[0], p[1], p[2], w["lvl"][0], w["lvl"][1])
                else:
                    npcw[nid] = (name, -1, 0, 0, (w or {}).get("lvl", [0, 0])[0], (w or {}).get("lvl", [0, 0])[1])
            dout += [str(nid), num(round(ch, 2) if ch >= 0 else -1)]
        quests = []
        for q in src.get("quests") or []:
            quests += [str(q.get("questId") or 0), lstr(q.get("name")), '"%s"' % SIDE.get((q.get("faction") or "").lower(), "B")]
        rep = None
        for fac in ("alliance", "horde"):
            for v in (src.get("vendors") or {}).get(fac) or []:
                pass
        if src.get("reputationFactionId"):
            rep = src["reputationFactionId"]
        elif c and c.get("rep"):
            rep = c["rep"][0]
        repRank = (c["rep"][1] if c and c.get("rep") else None)
        w = "".join(sorted({"trainer": "T", "vendor": "V", "drop": "D", "quest": "Q", "auto": "A"}.get(x, "") for x in ways))
        for x in ways:
            if x in stats: stats[x] += 1
        stats["recipes"] += 1
        cat = (r.get("category") or {}).get("name")
        fields = [
            lstr(r.get("name")), str(mk.get("itemId") or 0), str(cmin), str(cmax),
            num(sk.get("orange")), num(sk.get("yellow")), num(sk.get("green")), num(sk.get("grey")),
            str(learn), num(r.get("requiredLevel")),
            "{ " + ", ".join(reag) + " }", str(ri), num(bind), '"%s"' % w,
            "{ " + ", ".join(vend) + " }" if vend else "nil",
            "{ " + ", ".join(dout) + " }" if dout else "nil",
            "{ %d, %d }" % world if world else "nil",
            "{ " + ", ".join(lstr(o) for o in objs[:3]) + " }" if objs else "nil",
            "{ " + ", ".join(quests) + " }" if quests else "nil",
            num(rep), num(repRank), "true" if r.get("newInForever") else "nil", lstr(cat) if cat else "nil",
            "{ %d, %s }" % (NEEDS_QUEST[ri][0], lstr(NEEDS_QUEST[ri][1])) if ri in NEEDS_QUEST else "nil",
        ]
        while fields and fields[-1] == "nil":
            fields.pop()
        lines.append("        [%d] = { %s }," % (r["spellId"], ", ".join(fields)))
    profs_out.append("    %s = {\n%s\n    }," % (key, "\n".join(lines)))

head = [
    "-- Fieldkit [Forever] - every recipe: materials, product, skill colours, sources.",
    "-- Generated by tools/build_recipes.py. Do not edit by hand.",
    "-- Data from ForeverDB.net (https://foreverdb.net), game build %s;" % build,
    "-- Classic fallback (binding, drop chances, where drop creatures stand) from the",
    "-- CMaNGOS Classic DB (https://github.com/cmangos/classic-db, GPL-3.0).",
    "-- License of the code: GPL-3.0-or-later.",
    "",
    "local ADDON, ns = ...",
    "",
    "ns.RecipeData = {",
    '    build = "%s",' % build,
    '    source = "Data from ForeverDB.net (https://foreverdb.net) and CMaNGOS (Classic)",',
    "    -- vendors: npcId = { name, mapId, x, y, side (A/H/B), seen in Forever, zone (English) }",
    "    npcs = {",
]
for nid in sorted(npcs):
    n, m, x, y, side, seen, zone = npcs[nid]
    head.append("        [%d] = { %s, %d, %s, %s, \"%s\", %s, %s }," % (nid, lstr(n), m, num(x), num(y), side, "true" if seen else "false", lstr(zone)))
head += ["    },",
         "    -- drop creatures: npcId = { name, continent (0 Eastern Kingdoms, 1 Kalimdor, -1 unknown), worldX, worldY, minLevel, maxLevel } (Classic positions)",
         "    creatures = {"]
for nid in sorted(npcw):
    n, cont, wx, wy, l1, l2 = npcw[nid]
    head.append("        [%d] = { %s, %d, %s, %s, %d, %d }," % (nid, lstr(n), cont, num(wx), num(wy), l1 or 0, l2 or 0))
head += ["    },",
         "    -- profession = { [spellId] = { 1 name, 2 product itemId, 3 count min, 4 count max,",
         "    --   5 orange, 6 yellow, 7 green, 8 grey, 9 learn at skill, 10 required level,",
         "    --   11 { reagent itemId, count, ... }, 12 recipe itemId (0 = none), 13 binding of the recipe item",
         "    --   (0 none, 1 BoP, 2 BoE, nil unknown), 14 ways (A auto, D drop, Q quest, T trainer, V vendor),",
         "    --   15 { vendor npcId, price (copper), limited stock (0 = unlimited), seen in Forever (1/0), ... },",
         "    --   16 { creature npcId, drop chance % (-1 unknown), ... } (best five), 17 { world drop min level, max level },",
         "    --   18 { object names }, 19 { questId, name, side, ... }, 20 reputation faction id, 21 reputation rank,",
         "    --   22 new in Forever, 23 category, 24 { questId (0 = unknown), name } to finish first } }",
         "    profs = {"]
txt = "\n".join(head) + "\n" + "\n".join(profs_out) + "\n    },\n}\n"
open(OUT, "w").write(txt)
print(stats, "npcs", len(npcs), "creatures", len(npcw), "bytes", len(txt.encode()))
