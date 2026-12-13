#!/usr/bin/env python3
"""Fieldkit: write Fixes.lua from what the game showed (11 Dec 2026).

Reads Fieldkit's SavedVariables (FieldkitDB.learnSeen and FieldkitDB.colorSeen, filled in game
by trainer visits and by the colours of learned recipes) and merges them with the fixes that
are already in Fixes.lua. Run it before a release:

    python3 tools/build_fixes.py <path to WTF/.../SavedVariables/Fieldkit.lua> <path to Fixes.lua>

Needs the Python package lupa (pip install lupa).
"""
import sys, re
import lupa

def read_saved(path):
    L = lupa.LuaRuntime()
    L.execute(open(path, encoding="utf-8").read())
    out = {}
    get = L.eval("""function()
        local o = {}
        local db = FieldkitDB or {}
        for key, list in pairs(db.learnSeen or {}) do
            for id, sk in pairs(list) do o[#o + 1] = { key, id, "learn", sk } end
        end
        for key, list in pairs(db.colorSeen or {}) do
            for id, c in pairs(list) do
                for _, t in ipairs({ "y", "g", "gr" }) do
                    local lo, hi = c[t .. "Lo"], c[t .. "Hi"]
                    if lo and hi and lo == hi then o[#o + 1] = { key, id, t, lo } end
                end
            end
        end
        return o
    end""")
    for row in get().values():
        key, rid, field, val = row[1], int(row[2]), row[3], int(row[4])
        out.setdefault((key, rid), {})[field] = val
    return out

def read_fixes(path):
    out = {}
    try:
        txt = open(path, encoding="utf-8").read()
    except FileNotFoundError:
        return out
    key = None
    for line in txt.split("\n"):
        m = re.match(r"^    ([a-z]+) = \{$", line)
        if m:
            key = m.group(1); continue
        m = re.match(r"^        \[(\d+)\] = \{(.*)\},", line)
        if m and key:
            d = {}
            for k, v in re.findall(r"(\w+) = (\d+)", m.group(2)):
                d[k] = int(v)
            out[(key, int(m.group(1)))] = d
    return out

def write(path, fixes):
    keys = sorted({k for k, _ in fixes})
    lines = [
        "-- Fieldkit [Forever] - corrections from the game (11 Dec 2026, Andreas)",
        "-- ForeverDB still has Classic values for many trainer recipes. These come from what Forever's",
        "-- trainers and the profession window really showed. Written by tools/build_fixes.py from",
        "-- FieldkitDB.learnSeen and FieldkitDB.colorSeen; a rebuilt RecipeData.lua does not touch it.",
        "-- learn = skill to learn (orange starts there too), y / g / gr = yellow, green, grey from.",
        "-- License: GPL-3.0-or-later",
        "",
        "local ADDON, ns = ...",
        "",
        "ns.Fixes = {",
    ]
    for key in keys:
        lines.append("    %s = {" % key)
        for (k, rid) in sorted(r for r in fixes if r[0] == key):
            d = fixes[(k, rid)]
            parts = ", ".join("%s = %d" % (f, d[f]) for f in ("learn", "y", "g", "gr") if f in d)
            lines.append("        [%d] = { %s }," % (rid, parts))
        lines.append("    },")
    lines.append("}")
    lines.append("")
    lines.append(APPLY)
    open(path, "w", encoding="utf-8").write("\n".join(lines) + "\n")

APPLY = r'''-- applied right away, before Core.lua: recipe data and trainer data
do
    local RD = ns.RecipeData and ns.RecipeData.profs or {}
    local TD = ns.TrainerData and ns.TrainerData.profs or {}
    for key, list in pairs(ns.Fixes) do
        local data = RD[key]
        for id, f in pairs(list) do
            local e = data and data[id]
            if e then
                if f.learn then
                    e[9] = f.learn
                    if not e[5] or e[5] > f.learn then e[5] = f.learn end
                end
                if f.y then e[6] = f.y end
                if f.g then e[7] = f.g end
                if f.gr then e[8] = f.gr end
                if e[5] and e[6] and e[6] < e[5] then e[6] = e[5] end
                if e[6] and e[7] and e[7] < e[6] then e[7] = e[6] end
                if e[7] and e[8] and e[8] < e[7] then e[8] = e[7] end
            end
        end
        for _, r in ipairs(TD[key] and TD[key].recipes or {}) do
            local f = list[r[1]]
            if f and f.learn then r[2] = f.learn; r[10] = nil end
        end
    end
end'''

if __name__ == "__main__":
    saved, fixes_path = sys.argv[1], sys.argv[2]
    fixes = read_fixes(fixes_path)
    for k, d in read_saved(saved).items():
        fixes.setdefault(k, {}).update(d)
    write(fixes_path, fixes)
    print("Fixes.lua: %d recipes" % len(fixes))
