#!/usr/bin/env python3
"""Fieldkit: what was seen in the game goes into the data files, without a new ForeverDB download.

Usage: python3 tools/merge_seen.py <SavedVariables/Fieldkit.lua> <addon folder>   (needs lupa)

VendorData.lua:  repairs yes or no, position, items and vendors the data does not have yet.
StationData.lua: anvils, forges and cooking fires used in the game (not closer than 25 yards to a known one).
TrainerData.lua, RankData.lua, RecipeData.lua: names of NPCs the data knows only by number.
Run it before a release, together with build_fixes.py.
"""
import os, re, sys
import lupa

saved, folder = sys.argv[1], sys.argv[2]
L = lupa.LuaRuntime()
L.execute(open(saved, encoding="utf-8").read())
rows = L.eval('''function()
    local o = {}
    for npc, v in pairs(FieldkitDB.vendorNpcs or {}) do
        if type(npc) == "number" and type(v.name) == "string" and v.map and v.x and v.y then
            local items = {}
            for id in pairs(v.items or {}) do
                local p = v.prices and v.prices[id]
                items[#items + 1] = { id, p and p[1] or 0, p and p[2] or 1 }
            end
            o[#o + 1] = { npc, v.name, v.map, v.x, v.y, v.side or "B", v.repair, items, v.title or "" }
        end
    end
    return o
end''')()
names = dict(L.eval('''function()
    local o = {}
    for id, n in pairs(FieldkitDB.npcNames or {}) do if type(n) == "string" then o[id] = n end end
    for id, t in pairs(FieldkitDB.trainerSeen or {}) do if type(t.name) == "string" then o[id] = t.name end end
    return o
end''')().items())
stations = L.eval('''function()
    local o = {}
    for kind, l in pairs(FieldkitDB.stationSeen or {}) do for _, p in ipairs(l) do o[#o + 1] = { kind, p[1], p[2], p[3] } end end
    return o
end''')()


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def num(v):
    t = "%.1f" % v
    return t[:-2] if t.endswith(".0") else t


def read(n):
    return open(os.path.join(folder, n), encoding="utf-8", newline="").read()


def write(n, s):
    open(os.path.join(folder, n), "w", encoding="utf-8", newline="").write(s)


# vendors
s = read("VendorData.lua")
a, b = s.index("    npcs = {\n"), s.index("    stock = {\n")
head, npart, spart = s[:a], s[a:b], s[b:]
new = changed = added = 0
for r in rows.values():
    npc, name, mp, x, y, side, rep, items, title = (r[i] for i in range(1, 10))
    npc = int(npc)
    m = re.search(r'^        \[%d\] = \{ ("(?:[^"\\]|\\.)*"), (\d+), ([\d.]+), ([\d.]+), ("\w"), (\w+), ("(?:[^"\\]|\\.)*"), (\d) \},$' % npc, npart, re.M)
    if m:
        state = m.group(8) if rep is None else ("2" if rep else "3")
        line = "        [%d] = { %s, %d, %s, %s, %s, true, %s, %s }," % (npc, m.group(1), mp, num(x), num(y), m.group(5), m.group(7), state)
        if line != m.group(0):
            changed += 1
            npart = npart.replace(m.group(0), line)
    else:
        new += 1
        line = "        [%d] = { %s, %d, %s, %s, %s, true, %s, %d },\n" % (npc, q(name), mp, num(x), num(y), q(side), q(title), 0 if rep is None else (2 if rep else 3))
        npart = npart.replace("    npcs = {\n", "    npcs = {\n" + line, 1)
    m = re.search(r"^        \[%d\] = \{ (.*) \},$" % npc, spart[:spart.index("    names = {")], re.M)
    have = set()
    if m:
        have = set(m.group(1).split(", ")[0::4])
    extra = ["%d, %d, %d, 0" % (int(i[1]), int(i[2]), int(i[3])) for i in items.values() if str(int(i[1])) not in have]
    if extra:
        added += len(extra)
        if m:
            spart = spart.replace(m.group(0), m.group(0)[:-3] + ", " + ", ".join(sorted(extra)) + " },", 1)
        else:
            spart = spart.replace("    stock = {\n", "    stock = {\n        [%d] = { %s },\n" % (npc, ", ".join(sorted(extra))), 1)
write("VendorData.lua", head + npart + spart)
print("vendors: %d changed, %d new, %d new items" % (changed, new, added))

# stations
s = read("StationData.lua")
n = 0
for r in stations.values():
    kind, c, x, y = r[1], int(r[2]), r[3], r[4]
    m = re.search(r"^    %s = \{ (.*) \},$" % kind, s, re.M)
    v = [float(t) for t in m.group(1).split(", ")]
    if any(v[i] == c and (v[i + 1] - x) ** 2 + (v[i + 2] - y) ** 2 < 625 for i in range(0, len(v), 3)):
        continue
    s = s.replace(m.group(0), m.group(0)[:-3] + ", %d, %.1f, %.1f }," % (c, x, y))
    n += 1
write("StationData.lua", s)
print("stations: %d new" % n)

# names
for fn in ("TrainerData.lua", "RankData.lua", "RecipeData.lua"):
    s, n = read(fn), 0
    for i in re.findall(r'"NPC (\d+)"', s):
        if int(i) in names:
            s = s.replace('"NPC %s"' % i, q(names[int(i)]))
            n += 1
    write(fn, s)
    print(fn, "names:", n, "still unknown:", len(set(re.findall(r'"NPC (\d+)"', s))))
