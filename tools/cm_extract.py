"""Recipe-item sources from the CMaNGOS Classic DB (GPL-3.0, https://github.com/cmangos/classic-db):
vendors, drops, quests, containers, and where the NPCs stand (world coordinates).
    python3 tools/cm_extract.py ClassicDB_1_12_1_z2815.sql tools/raw/cm_sources.json
"""
import json, collections, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sqlparse
d = sqlparse.load(sys.argv[1], ['item_template', 'npc_vendor', 'npc_vendor_template', 'creature_loot_template',
    'reference_loot_template', 'quest_template', 'creature_template', 'creature', 'gameobject_loot_template',
    'item_loot_template', 'creature_questrelation', 'gameobject_questrelation', 'gameobject_template', 'gameobject',
    'spell_template'])
items = {r['entry']: r for r in d['item_template']}
spells = {r['Id']: r for r in d['spell_template']}
ctpl = {r['Entry']: r for r in d['creature_template']}
gtpl = {r['entry']: r for r in d['gameobject_template']}
spawn = collections.defaultdict(list)
for r in d['creature']: spawn[r['id']].append((r['map'], round(r['position_x'], 1), round(r['position_y'], 1)))
gspawn = collections.defaultdict(list)
for r in d['gameobject']: gspawn[r['id']].append((r['map'], round(r['position_x'], 1), round(r['position_y'], 1)))

def craft_spell(it):
    for i in range(1, 6):
        sid = it.get('spellid_%d' % i)
        if not sid: continue
        sp = spells.get(sid)
        if sp and sp['Effect1'] == 36 and sp['EffectTriggerSpell1']: return sp['EffectTriggerSpell1']
        if sp: return sid
    return 0

recipes = {e: it for e, it in items.items() if it['class'] == 9}
want = set(recipes)

# vendors (direct and via vendor templates)
vt = collections.defaultdict(list)
for r in d['npc_vendor_template']: vt[r['entry']].append(r)
vendors = collections.defaultdict(list)
for r in d['npc_vendor']:
    if r['item'] in want: vendors[r['item']].append((r['entry'], r['maxcount']))
tplcol = 'VendorTemplateId' if 'VendorTemplateId' in d['creature_template'][0] else None
if tplcol:
    for c in d['creature_template']:
        for r in vt.get(c[tplcol] or 0, []):
            if r['item'] in want: vendors[r['item']].append((c['Entry'], r['maxcount']))

# references: ref id -> list of (item, chance, group) ; chance 0 in a group = equal share
ref = collections.defaultdict(list)
for r in d['reference_loot_template']: ref[r['entry']].append(r)
def group_share(rows):
    """effective chance of each row inside a loot list (groups share 100 %)"""
    out = {}
    groups = collections.defaultdict(list)
    for r in rows: groups[r['groupid']].append(r)
    for g, rs in groups.items():
        if g == 0:
            for r in rs: out[id(r)] = abs(r['ChanceOrQuestChance'])
        else:
            fixed = sum(abs(r['ChanceOrQuestChance']) for r in rs if r['ChanceOrQuestChance'])
            zero = [r for r in rs if not r['ChanceOrQuestChance']]
            for r in rs:
                out[id(r)] = abs(r['ChanceOrQuestChance']) if r['ChanceOrQuestChance'] else max(0, 100 - fixed) / max(1, len(zero))
    return out
refshare = {}
for e, rows in ref.items():
    sh = group_share(rows)
    refshare[e] = [(r['item'], sh[id(r)], r['mincountOrRef']) for r in rows]
def ref_items(e, mult=1.0, depth=0):
    if depth > 4: return
    for item, ch, mc in refshare.get(e, []):
        if mc < 0:
            yield from ref_items(-mc, mult * ch / 100.0, depth + 1)
        else:
            yield item, mult * ch

drops = collections.defaultdict(list)   # item -> [(creature, chance%)]
refusers = collections.defaultdict(int)
def scan(table, sink):
    lists = collections.defaultdict(list)
    for r in d[table]: lists[r['entry']].append(r)
    for e, rows in lists.items():
        sh = group_share(rows)
        for r in rows:
            ch = sh[id(r)]
            if r['mincountOrRef'] < 0:
                for item, c in ref_items(-r['mincountOrRef'], ch / 100.0):
                    if item in want: sink[item].append((e, c, -r['mincountOrRef']))
            elif r['item'] in want:
                sink[r['item']].append((e, ch, 0))
scan('creature_loot_template', drops)
gdrops = collections.defaultdict(list); scan('gameobject_loot_template', gdrops)
idrops = collections.defaultdict(list); scan('item_loot_template', idrops)

# quests
qgiver = collections.defaultdict(list)
for r in d['creature_questrelation']: qgiver[r['quest']].append(('npc', r['id']))
for r in d['gameobject_questrelation']: qgiver[r['quest']].append(('obj', r['id']))
quests = collections.defaultdict(list)
for q in d['quest_template']:
    for k in [k for k in q if k.startswith('RewItemId') or k.startswith('RewChoiceItemId')]:
        if q[k] in want: quests[q[k]].append(q['entry'])
qinfo = {q['entry']: q for q in d['quest_template']}

def npc(e):
    c = ctpl.get(e, {})
    sp = spawn.get(e, [])
    return {'id': e, 'name': c.get('Name', '?'), 'lvl': [c.get('MinLevel', 0), c.get('MaxLevel', 0)],
            'spawns': len(sp), 'pos': sp[0] if sp else None, 'faction': c.get('Faction', 0)}

out = {}
for e, it in recipes.items():
    rec = {'item': e, 'name': it['name'], 'spell': craft_spell(it), 'skill': it['RequiredSkill'],
           'rank': it['RequiredSkillRank'], 'bind': it['bonding'], 'quality': it['Quality'],
           'price': it['BuyPrice'], 'races': it['AllowableRace'],
           'rep': [it['RequiredReputationFaction'], it['RequiredReputationRank']] if it['RequiredReputationFaction'] else None}
    v = {}
    for ne, mc in vendors.get(e, []): v[ne] = mc
    rec['vendors'] = [dict(npc(ne), limited=mc) for ne, mc in v.items()]
    dr = collections.defaultdict(float); refs = set()
    for ce, ch, rf in drops.get(e, []):
        dr[ce] = max(dr[ce], ch)
        if rf: refs.add(rf)
    rec['dropCount'] = len(dr)
    top = sorted(dr.items(), key=lambda x: -x[1])[:5]
    rec['drops'] = [dict(npc(ce), chance=round(ch, 3)) for ce, ch in top]
    if len(dr) > 25:
        lv = [ctpl[c]['MinLevel'] for c in dr if c in ctpl]
        rec['world'] = [min(lv), max(ctpl[c]['MaxLevel'] for c in dr if c in ctpl)] if lv else True
    rec['objects'] = [{'id': ge, 'name': gtpl.get(ge, {}).get('name', '?'), 'chance': round(ch, 3),
                       'pos': (gspawn.get(ge) or [None])[0]} for ge, ch, _ in gdrops.get(e, [])][:5]
    rec['containers'] = [{'item': ie, 'name': items.get(ie, {}).get('name', '?'), 'chance': round(ch, 3)} for ie, ch, _ in idrops.get(e, [])][:5]
    rec['quests'] = []
    for qe in quests.get(e, []):
        q = qinfo[qe]
        rec['quests'].append({'id': qe, 'title': q['Title'], 'level': q['QuestLevel'], 'races': q['RequiredRaces'],
                              'givers': [(k, i, (npc(i)['name'] if k == 'npc' else gtpl.get(i, {}).get('name', '?')),
                                          (spawn.get(i) or gspawn.get(i) or [None])[0]) for k, i in qgiver.get(qe, [])][:3]})
    out[e] = rec
# every creature that drops one of the recipes: name, levels and first spawn (for drops ForeverDB names)
allnpc = {}
for e, rows in drops.items():
    for ce, ch, rf in rows: allnpc[ce] = 1
npcs = {ce: npc(ce) for ce in allnpc}
json.dump({'recipes': out, 'npcs': npcs, 'loot': {str(k): sorted(set((c, round(ch, 3)) for c, ch, _ in v), key=lambda x: -x[1])[:8] for k, v in drops.items()}}, open(sys.argv[2], 'w'), ensure_ascii=False)
n = lambda k: sum(1 for r in out.values() if r.get(k))
print('recipes', len(out), 'vendor', n('vendors'), 'drop', n('drops'), 'quest', n('quests'), 'objects', n('objects'), 'containers', n('containers'), 'world', n('world') if True else 0)

