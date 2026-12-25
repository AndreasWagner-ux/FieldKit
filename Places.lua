-- Fieldkit [Forever] - where do I find what? (25 Dec 2026, Andreas)
-- The overview page of a gathering profession was mostly empty: there is little to learn. Now it says
-- for every leather, herb, ore and fish in which zones it is, what your skill allows, and the best place.
-- The zones are common knowledge from Classic, checked against guides for Forever. Better places come
--   * from NexusDB: where the animals, herbs and ore stand in Classic (Hunt.lua),
--   * from your own finds: whatever you skin, pick, mine or fish is remembered with its place
--     (FieldkitDB.found, for all your characters),
--   * for herbs and ore from GatherMate2_Data, if you have it: read in the game, nothing of it is in here.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local PL = {}
ns.Places = PL

local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end
local function FK() return ns.FK end

------------------------------------------------------------
-- data
------------------------------------------------------------
-- level of the zones (the new ones of Forever are not in it: not known for sure)
local LV = {
    [1429] = { 1, 10 }, [1426] = { 1, 10 }, [1438] = { 1, 10 }, [1411] = { 1, 10 }, [1412] = { 1, 10 }, [1420] = { 1, 10 },
    [1439] = { 10, 20 }, [1432] = { 10, 20 }, [1436] = { 10, 20 }, [1421] = { 10, 20 }, [1413] = { 10, 25 },
    [1433] = { 15, 25 }, [1442] = { 15, 27 }, [1440] = { 18, 30 }, [1431] = { 18, 30 }, [1424] = { 20, 30 },
    [1437] = { 20, 30 }, [1441] = { 25, 35 }, [1416] = { 30, 40 }, [1417] = { 30, 40 }, [1443] = { 30, 40 },
    [1434] = { 30, 45 }, [1445] = { 35, 45 }, [1418] = { 35, 45 }, [1435] = { 35, 45 }, [1444] = { 40, 50 },
    [1425] = { 40, 50 }, [1446] = { 40, 50 }, [1427] = { 45, 50 }, [1447] = { 45, 55 }, [1419] = { 45, 55 },
    [1449] = { 48, 55 }, [1448] = { 48, 55 }, [1428] = { 50, 58 }, [1422] = { 51, 58 }, [1423] = { 53, 60 },
    [1452] = { 53, 60 }, [1451] = { 55, 60 },
}
local SIDE = { [1429] = "A", [1426] = "A", [1438] = "A", [1439] = "A", [1432] = "A", [1436] = "A", [1433] = "A", [1431] = "A",
    [1411] = "H", [1412] = "H", [1420] = "H", [1421] = "H", [1413] = "H" }

-- leather: zones = { map, lowest, highest level of the animals there }; best = the best place first, then
-- easier ones: { map, lowest level, English, German }
local SKIN = {
    { items = { 2318, 783 }, zones = { { 1429, 1, 10 }, { 1426, 1, 10 }, { 1439, 5, 19 }, { 1436, 10, 17 }, { 1433, 16, 18 },
            { 1411, 5, 11 }, { 1412, 5, 10 }, { 1413, 11, 16 }, { 1421, 10, 16 } },
        best = {
            { 1439, 11, "bears, moonstalkers and striders south of Auberdine", "Bären, Mondpirscher und Schreiter südlich von Auberdine" },
            { 1413, 11, "zhevras, plainstriders and raptors around the Crossroads", "Zhevras, Ebenenschreiter und Raptoren um das Wegekreuz" },
            { 1426, 5, "boars, bears and snow leopards", "Eber, Bären und Schneeleoparden" },
            { 1412, 5, "wolves and prairie stalkers", "Wölfe und Präriepirscher" } } },
    { items = { 2319, 4232 }, rare = true, zones = { { 1432, 16, 20 }, { 1413, 16, 23 }, { 1440, 18, 27 }, { 1437, 21, 29 }, { 1424, 21, 31 },
            { 1431, 23, 31 }, { 1441, 26, 35 } },
        best = {
            { 1431, 26, "worgen in and around Roland's Doom", "Worgen in und um Rolands Verdammnis", "A" },
            { 1441, 26, "hyenas, cougars and wyverns in the canyons", "Hyänen, Pumas und Flügeldrachen in den Schluchten", "H" },
            { 1437, 22, "raptors east of Menethil Harbor", "Raptoren östlich vom Hafen von Menethil" },
            { 1440, 18, "bears and stags around Astranaar", "Bären und Hirsche um Astranaar" },
            { 1432, 16, "boars and bears around the lake", "Eber und Bären rund um den See" },
            { 1413, 16, "raptors, plainstriders and thunder lizards in the south", "Raptoren, Schreiter und Donnerechsen im Süden" } } },
    { items = { 4234, 4235 }, zones = { { 1417, 30, 37 }, { 1443, 30, 38 }, { 1434, 30, 41 }, { 1435, 36, 41 }, { 1445, 35, 41 }, { 2548 } },
        best = {
            { 1434, 35, "panthers, tigers and raptors in the middle of the zone", "Panther, Tiger und Raptoren in der Mitte des Gebiets" },
            { 1434, 30, "young tigers, panthers and crocolisks in the north", "junge Tiger, Panther und Krokilisken im Norden" },
            { 1417, 30, "striders and raptors", "Schreiter und Raptoren" } } },
    { items = { 4304, 8169 }, zones = { { 1444, 40, 50 }, { 1425, 40, 50 }, { 1446, 43, 50 }, { 1449, 48, 55 }, { 1447, 50, 54 } },
        best = {
            { 1449, 48, "ravasaurs, and the gorillas in their cave", "Ravasaurier und die Gorillas in ihrer Höhle" },
            { 1444, 40, "yetis in their caves, wolves and bears", "Yetis in ihren Höhlen, Wölfe und Bären" },
            { 1425, 40, "wolves everywhere, turtles on the east coast", "Wölfe überall, Schildkröten an der Ostküste" } } },
    { items = { 8170, 8171 }, zones = { { 1449, 48, 55 }, { 1447, 50, 54 }, { 1423, 53, 58 }, { 1452, 55, 60 }, { 1422, 51, 60 }, { 2482 } },
        best = {
            { 1452, 55, "yetis south of Everlook, inside and outside the cave", "Yetis südlich der Ewigen Warte, in und vor der Höhle" },
            { 1423, 53, "plaguehounds and plaguebats", "Seuchenhunde und Seuchenfledermäuse" },
            { 1449, 48, "gorillas in their cave, diemetradons and ravasaurs", "Gorillas in ihrer Höhle, Diemetradons und Ravasaurier" } } },
}

-- herbs and ore: item, node IDs of GatherMate2, zones (best known first)
local HERB = {
    { 2447, { 401 }, { 1429, 1438, 1426, 1412, 1420, 1411, 2521 } },
    { 765, { 402 }, { 1429, 1438, 1426, 1412, 1420, 1411, 2521 } },
    { 2449, { 403 }, { 1433, 1429, 1438, 1426, 1412, 1420, 1413, 2521 } },
    { 785, { 404 }, { 1439, 1436, 1432, 1433, 1413, 1421, 1437, 1440 } },
    { 2450, { 405 }, { 1433, 1436, 1439, 1413, 1421, 1440, 1431, 1437 } },
    { 3820, { 407 }, { 1436, 1439, 1437, 1440, 1434, 1443 }, TX("in the water", "im Wasser") },
    { 2453, { 408 }, { 1433, 1440, 1437, 1413, 1442, 1424, 1431 } },
    { 3355, { 409 }, { 1442, 1417, 1434, 1437, 1441, 1424, 2548 } },
    { 3369, { 410 }, { 1431, 1443 }, TX("on graveyards", "auf Friedhöfen") },
    { 3356, { 411 }, { 1440, 1437, 1424, 1442, 1417, 1434, 2548 } },
    { 3357, { 412 }, { 1437, 1445, 1434, 1435, 1440, 2548 }, TX("at the water", "am Wasser") },
    { 3818, { 413 }, { 1417, 1416, 1445, 1434, 1435 } },
    { 3821, { 414 }, { 1417, 1416, 1434, 1445, 1444, 2548 } },
    { 3358, { 415 }, { 1417, 1434, 1445, 1435, 1444, 2548 } },
    { 3819, { 416 }, { 1416 }, TX("in the snow", "im Schnee") },
    { 4625, { 417 }, { 1446, 1427, 1419, 1418 } },
    { 8831, { 418 }, { 1444, 1425, 1446, 1447, 1434 }, TX("at ruins", "bei Ruinen") },
    { 8836, { 420 }, { 1422, 1423, 1448 } },
    { 8838, { 421 }, { 1444, 1425, 1447, 1449, 1423, 1422 } },
    { 8839, { 422 }, { 1435, 1449 } },
    { 8845, { 423 }, { 1425, 1443 }, TX("in caves", "in Höhlen") },
    { 8846, { 424 }, { 1448, 1419, 1443, 1440 } },
    { 13464, { 425 }, { 1447, 1449, 1423, 1448, 1428 } },
    { 13463, { 426 }, { 1447, 1449, 1423, 1448, 1422, 2482 } },
    { 13465, { 427 }, { 1452, 1423, 1447, 1449, 1428, 2482 } },
    { 13466, { 428 }, { 1423, 1422, 1448 } },
    { 13467, { 429 }, { 1452 } },
    { 13468, { 431 }, { 1423, 1428, 1451, 1452 }, TX("very rare", "sehr selten") },
}
local ORE = {
    { 2770, { 201 }, { 1426, 1429, 1432, 1433, 1436, 1439, 1411, 1412, 1420, 1413, 2521 } },
    { 2771, { 202 }, { 1433, 1432, 1437, 1424, 1440, 1431, 1413, 1442, 1421 } },
    { 2775, { 204 }, { 1433, 1437, 1431, 1424, 1440, 1441, 1413 }, TX("rare, in place of tin", "selten, statt Zinn") },
    { 2772, { 203 }, { 1417, 1443, 1441, 1434, 1416, 1418, 2548 } },
    { 2776, { 205 }, { 1417, 1434, 1443, 1418, 1444 }, TX("rare, in place of iron", "selten, statt Eisen") },
    { 3858, { 206 }, { 1425, 1446, 1418, 1443, 1444, 1427, 1447 } },
    { 7911, { 208 }, { 1425, 1446, 1418, 1444, 1427, 1447 }, TX("rare, in place of mithril", "selten, statt Mithril") },
    { 11370, {}, { 1427, 1428 } },
    { 10620, { 214, 215, 213 }, { 1449, 1423, 1452, 1428, 1447, 1419, 2482 } },
}
-- fish: item, zones (best known first). FISHING: skill to cast there at all, and to lose none
local FISH = {
    { 6291, { 1429, 1426, 1438, 1432, 1420, 1411 } },
    { 6303, { 1438, 1439, 1436, 1421 }, TX("at the coast", "an der Küste") },
    { 6317, { 1432 } },
    { 6289, { 1440, 1432, 1436, 1433, 1431, 1437, 1424 } },
    { 6361, { 1437, 1436, 1439, 1424, 1421 }, TX("at the coast", "an der Küste") },
    { 6308, { 1440, 1432, 1436, 1433, 1431, 1424 } },
    { 21071, { 1440, 1432, 1424, 1421 }, TX("in schools", "in Schwärmen") },
    { 6358, { 1439, 1436, 1437, 1424, 1417, 1434 }, TX("coast, in schools", "Küste, in Schwärmen") },
    { 6359, { 1434, 1437, 1424, 1417, 1435 }, TX("coast, in schools", "Küste, in Schwärmen") },
    { 8365, { 1434, 1416, 1417, 1435 } },
    { 6362, { 1434, 1417, 1435 }, TX("at the coast", "an der Küste") },
    { 4603, { 1434, 1417, 1435, 1425 }, TX("at the coast", "an der Küste") },
    { 21153, { 1434, 1416 }, TX("in schools", "in Schwärmen") },
    { 13422, { 1434, 1425, 1447, 1446 }, TX("coast, in schools", "Küste, in Schwärmen") },
    { 13754, { 1447, 1425 }, TX("at the coast", "an der Küste") },
    { 13756, { 1447, 1425 }, TX("coast, in summer", "Küste, im Sommer") },
    { 13755, { 1447, 1425 }, TX("coast, in winter", "Küste, im Winter") },
    { 13758, { 1448, 1425, 1423 } },
    { 13759, { 1444, 1425, 1423 }, TX("at night", "nachts") },
    { 13760, { 1425, 1423 }, TX("by day", "am Tag") },
    { 13889, { 1423 } },
    { 13890, { 1423 } },
}
local FISHING = {}
for _, t in ipairs({ { 1, 25, 1429, 1426, 1438, 1411, 1412, 1420, 1432 }, { 1, 75, 1436, 1439, 1421, 1413 },
    { 55, 150, 1433, 1431, 1437, 1440, 1424, 1442 }, { 130, 225, 1416, 1417, 1434, 1435, 1443, 1445, 1441 },
    { 205, 300, 1447, 1425, 1444, 1446, 1448, 1449, 1422 }, { 330, 425, 1423, 1452, 1428 } }) do
    for i = 3, #t do FISHING[t[i]] = t end
end
-- others need the bars, not the ore
local BAR = { [2770] = 2840, [2771] = 3576, [2775] = 2842, [2772] = 3575, [2776] = 3577, [3858] = 3860, [7911] = 6037, [10620] = 12359 }

local PAGES = { skinning = SKIN, herbalism = HERB, mining = ORE, fishing = FISH }
local GMDATA = { herbalism = "GatherMateData2HerbDB", mining = "GatherMateData2MineDB" }
function PL.Has(key) return PAGES[key] ~= nil end

------------------------------------------------------------
-- what you find yourself: item -> map -> { how often, x, y, places } (0 to 1, the last place; places = the
-- same text as in NexusDB, three digits x and three digits y each, so the hunting map fills by itself).
-- FieldkitDB.hunt[npcId] = { how many you skinned, { [item] = how often it was in } }
------------------------------------------------------------
local WATCH = {}
for _, r in ipairs(SKIN) do for _, id in ipairs(r.items) do WATCH[id] = true end end
for _, t in ipairs({ HERB, ORE, FISH }) do for _, r in ipairs(t) do WATCH[r[1]] = true end end
local function Found(id, map)
    local t = FieldkitDB and FieldkitDB.found and FieldkitDB.found[id]
    return t and t[map]
end
local lastSeen = {}
local arrowSpots, arrowOwn = {}, {} -- see PL.ArrowSpots
local function Note()
    if not (FieldkitDB and GetNumLootItems and GetLootSlotLink) or (IsInInstance and IsInInstance()) then return end
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    if not pos then return end
    local x, y = pos:GetXY()
    for i = 1, GetNumLootItems() do
        local link = GetLootSlotLink(i)
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if id and (WATCH[id] or (ns.Hunt and ns.Hunt.IsDrop(id))) and GetTime() - (lastSeen[id] or -9) > 1.5 then
            lastSeen[id] = GetTime()
            FieldkitDB.found = FieldkitDB.found or {}
            local t = FieldkitDB.found[id] or {}
            FieldkitDB.found[id] = t
            local a, b = math.floor(x * 1000 + 0.5), math.floor(y * 1000 + 0.5)
            local all, near = t[map] and t[map][4] or "", false
            for p, q in all:gmatch("(%d%d%d)(%d%d%d)") do
                if math.abs(p - a) <= 8 and math.abs(q - b) <= 8 then near = true break end
            end
            if not near and a < 1000 and b < 1000 then
                all = all .. ("%03d%03d"):format(a, b)
                if #all > 720 then all = all:sub(-720) end -- the last 120
            end
            t[map] = { (t[map] and t[map][1] or 0) + 1, a / 1000, b / 1000, all }
            arrowSpots, arrowOwn = {}, {}
        end
    end
end
-- which animal gave what (your own numbers replace the Classic ones, see Hunt.lua)
local HIDE, lastAnimal = { [2934] = true }, {}
for _, r in ipairs(SKIN) do for _, id in ipairs(r.items) do HIDE[id] = true end end
local function NoteAnimal()
    if not (FieldkitDB and GetLootSourceInfo) or (IsInInstance and IsInInstance()) then return end
    local from, items = nil, {}
    for i = 1, GetNumLootItems() do
        local link = GetLootSlotLink(i)
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if id and HIDE[id] then
            from = from or GetLootSourceInfo(i)
            items[id] = true
        end
    end
    if type(from) ~= "string" or (issecretvalue and issecretvalue(from)) or lastAnimal[1] == from then return end
    local npc = tonumber(from:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
    if not npc then return end
    lastAnimal[1] = from
    FieldkitDB.hunt = FieldkitDB.hunt or {}
    local h = FieldkitDB.hunt[npc] or { 0, {} }
    FieldkitDB.hunt[npc] = h
    h[1] = h[1] + 1
    for id in pairs(items) do h[2][id] = (h[2][id] or 0) + 1 end
end
local ev = CreateFrame("Frame")
for _, e in ipairs({ "LOOT_READY", "LOOT_OPENED" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function() pcall(Note); pcall(NoteAnimal) end) -- (values can be locked, then nothing is noted)

------------------------------------------------------------
-- GatherMate2_Data, if installed: how many spots a zone has, and where they are closest together
------------------------------------------------------------
local tried, spots = false, {}
local function Spots(key, nodes, map)
    local name = GMDATA[key]
    if not name then return 0 end
    if not _G[name] and not tried and not InCombatLockdown() then
        tried = true
        local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
        if load then pcall(load, "GatherMate2_Data") end
    end
    local zone = _G[name] and _G[name][map]
    if not zone then return 0 end
    local k = map .. ":" .. (nodes[1] or 0)
    if spots[k] then return #spots[k], spots[k] end
    local t = {}
    for coord, id in pairs(zone) do
        for _, n in ipairs(nodes) do
            if id == n then t[#t + 1] = { math.floor(coord / 1000000) / 10000, math.floor((coord % 1000000) / 100) / 10000 } end
        end
    end
    spots[k] = t
    return #t, t
end
local function Densest(t)
    if t.best then return t.best end
    local top, best = 0, nil
    for _, a in ipairs(t) do
        local n, sx, sy = 0, 0, 0
        for _, b in ipairs(t) do
            if math.abs(a[1] - b[1]) < 0.06 and math.abs(a[2] - b[2]) < 0.06 then n, sx, sy = n + 1, sx + b[1], sy + b[2] end
        end
        if n > top then top, best = n, { sx / n, sy / n } end
    end
    t.best = best
    return best
end

------------------------------------------------------------
-- rows of a page: { item, also, skill, note, zones = { { map, text, state, tip } }, best = { map, text, x, y } }
-- state 1 = everything there, 2 = with limits, 3 = not yet
------------------------------------------------------------
-- skill to skin an animal of this level
local function Hide(level) return level <= 10 and 1 or level <= 20 and (level - 10) * 10 or level * 5 end
local function Mine(map) local s = SIDE[map]; return not s or s == FK().Faction() end
local function Zone(map) return FK().ZoneName(map) or "?" end

-- a point to go to: your own last find, else where GatherMate2 knows most
local function Point(items, map, dense)
    for _, id in ipairs(items) do
        local w = Found(id, map)
        if w then return w[2], w[3], true end
    end
    if dense then return dense[1], dense[2] end
end

-- who needs it: { "Thalandor 34", ... }
local function Needs(items, raw)
    local out, me = {}, FK().Char()
    for ck, c in pairs(FieldkitDB and FieldkitDB.chars or {}) do
        local sh = not c.hidden and c.gather and c.gather.share
        local n = 0
        for _, id in ipairs(items) do
            n = math.max(n, sh and sh.mats and (sh.mats[id] or (BAR[id] and sh.mats[BAR[id]])) or 0)
        end
        if n > 0 and raw then out[#out + 1] = { ck:match("^([^%-]+)") or ck, n, c == me }
        elseif n > 0 then out[#out + 1] = (c == me and TX("you", "du") or ck:match("^([^%-]+)") or ck) .. " " .. n end
    end
    if raw then table.sort(out, function(a, b) return a[2] > b[2] end) else table.sort(out) end
    return out
end

local function Rows(key, skill, level)
    local out = {}
    for _, r in ipairs(PAGES[key]) do
        local items = r.items or { r[1] }
        local g = ns.GATHER and ns.GATHER[items[1]]
        local row = { items = items, zones = {}, note = r.rare and TX("hide is rare", "Balg ist selten") or (key ~= "skinning" and r[#r]) or nil }
        if type(row.note) ~= "string" then row.note = nil end
        local used = {}
        if key == "skinning" then
            for _, z in ipairs(r.zones) do
                if Mine(z[1]) then
                    used[z[1]] = true
                    local lo, hi = z[2] and Hide(z[2]), z[3] and Hide(z[3])
                    row.skill = lo and math.min(row.skill or lo, lo) or row.skill
                    row.zones[#row.zones + 1] = { map = z[1], lv = z[2] and (z[2] .. "-" .. z[3]) or nil,
                        state = not lo and (skill >= (row.skill or 1) and 2 or 3) or lo and skill >= hi and 1 or skill >= lo and 2 or 3,
                        tip = lo and (TX("Animals of level %s: Skinning %d to %d", "Tiere der Stufe %s: Kürschnerei %d bis %d")):format(z[2] .. "-" .. z[3], lo, hi)
                            or TX("New in Forever: the level of the animals is not known yet.", "Neu in Forever: Die Stufe der Tiere ist noch nicht bekannt.") }
                end
            end
            local pick
            for _, b in ipairs(r.best) do
                if Mine(b[1]) and (not b[5] or b[5] == FK().Faction()) then
                    pick = pick and pick.ok and pick or { b = b, ok = skill >= Hide(b[2]) and level + 3 >= b[2] }
                end
            end
            if pick then
                local b = pick.b
                local x, y = Point(items, b[1])
                row.best = { map = b[1], text = TX(b[3], b[4]), x = x, y = y, later = not pick.ok and (skill < Hide(b[2]) and Hide(b[2]) or nil) }
            end
        else
            local zones, nodes = r[key == "fishing" and 2 or 3], key ~= "fishing" and r[2] or nil
            local need = g and g[2] or 1
            if key ~= "fishing" then row.skill = need end
            local top, low
            for order, map in ipairs(zones) do
                if Mine(map) then
                    used[map] = true
                    local lv, fz = LV[map], key == "fishing" and FISHING[map]
                    local n, t = 0, nil
                    if nodes then n, t = Spots(key, nodes, map) end
                    local want = fz and fz[1] or need
                    if fz then row.skill = math.min(row.skill or fz[1], fz[1]) end
                    local high = lv and lv[1] > level + 2
                    local z = { map = map, lv = lv and (lv[1] .. "-" .. lv[2]) or nil, spots = t,
                        state = skill < want and 3 or (high or (fz and skill < fz[2])) and 2 or 1 }
                    z.tip = fz and TX("Fishing from %d, from %d no fish gets away", "Angeln ab %d, ab %d entkommt kein Fisch"):format(fz[1], fz[2])
                        or (n > 0 and TX("%d known spots (GatherMate2)", "%d bekannte Fundstellen (GatherMate2)"):format(n)) or nil
                    z.high = high
                    row.zones[#row.zones + 1] = z
                    -- the best one: most spots among the zones of your level, else the order above
                    if lv then
                        local score = (n > 0 and n or 0) - order / 100
                        if not high and skill >= want and (not top or score > top.score) then top = z; z.score = score end
                        if not low or lv[1] < LV[low.map][1] then low = z end
                    end
                end
            end
            local z = top or low
            if z then
                local dense = z.spots and #z.spots > 0 and Densest(z.spots)
                local x, y, own = Point(items, z.map, dense)
                row.best = { map = z.map, x = x, y = y, later = not top and skill < (row.skill or 1) and row.skill or nil,
                    text = own and TX("where you found it last", "wo du es zuletzt gefunden hast")
                        or dense and TX("most spots around %d, %d", "die meisten Fundstellen um %d, %d"):format(x * 100, y * 100) or row.note or "" }
            end
        end
        -- zones you found it in that are not in the list
        for _, id in ipairs(items) do
            for map, w in pairs(FieldkitDB and FieldkitDB.found and FieldkitDB.found[id] or {}) do
                if not used[map] and w[1] >= 2 then
                    used[map] = true
                    row.zones[#row.zones + 1] = { map = map, state = 1, own = true }
                end
            end
        end
        for _, z in ipairs(row.zones) do
            for _, id in ipairs(items) do local w = Found(id, z.map); if w then z.found = (z.found or 0) + w[1] end end
            z.x, z.y = Point(items, z.map, z.spots and #z.spots > 0 and Densest(z.spots) or nil)
        end
        -- where you can go now comes first
        for i, z in ipairs(row.zones) do z.i = i end
        table.sort(row.zones, function(a, b) if a.state ~= b.state then return a.state < b.state end return a.i < b.i end)
        row.needs = Needs(items)
        out[#out + 1] = row
    end
    return out
end
PL.Rows = Rows

------------------------------------------------------------
-- shared with Hunt.lua (the page and the hunting map) and Farm.lua (the window on the way)
------------------------------------------------------------
local function ItemName(id)
    local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    return GII(id) or (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or "..."
end
-- arrow to a known point, else the map of the zone
local function Go(map, x, y, name, key)
    if x and y then
        FK().SetWaypoint({ map = map, x = x * 100, y = y * 100, name = name, icon = key and FK().ProfIcon(key) })
        FK().Print(TX("Arrow to %s.", "Richtungspfeil zu %s."):format(name .. ", " .. Zone(map)))
    elseif InCombatLockdown() then
        FK().Print(TX("The map opens after the fight.", "Die Karte geht erst nach dem Kampf auf."))
    elseif OpenWorldMap then OpenWorldMap(map)
    elseif WorldMapFrame then
        if not WorldMapFrame:IsShown() and ToggleWorldMap then ToggleWorldMap() end
        if WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(map) end
    end
end
PL.ItemName, PL.Go, PL.Zone, PL.Mine, PL.Hide, PL.Needs, PL.Found = ItemName, Go, Zone, Mine, Hide, Needs, Found
PL.SKIN, PL.LV, PL.BAR, PL.WATCH = SKIN, LV, BAR, WATCH
-- which profession gathers it, and what comes from the same vein
PL.KEYOF, PL.VEIN = {}, { [2835] = 2770, [2836] = 2771, [2838] = 2772, [7912] = 3858, [12365] = 10620 }
for key, t in pairs(PAGES) do for _, r in ipairs(t) do for _, id in ipairs(r.items or { r[1] }) do PL.KEYOF[id] = key end end end
-- for the herb and ore arrow without GatherMate2 (Arrow.lua): { { x, y, item, skill }, ... } of one map; own = only
-- what you found yourself
function PL.ArrowSpots(key, map, own)
    local cache = own and arrowOwn or arrowSpots
    local k = key .. map
    if cache[k] then return cache[k] end
    local t = {}
    for _, r in ipairs(PAGES[key]) do
        local id = r[1]
        local g = ns.GATHER and ns.GATHER[id]
        local w = Found(id, map)
        local text = (w and w[4] or "") .. (not own and ns.DB and rawget(ns.DB, "NodeSpots") and ns.DB.NodeSpots(id)[map] or "")
        for a, b in text:gmatch("(%d%d%d)(%d%d%d)") do t[#t + 1] = { a / 1000, b / 1000, id, g and g[2] or 1 } end
    end
    cache[k] = t
    return t
end
function PL.ArrowZones() return LV end
-- spots of GatherMate2 for a herb or an ore: { { x, y }, ... }
local NODES = {}
for _, t in ipairs({ HERB, ORE }) do for _, r in ipairs(t) do NODES[r[1]] = r[2] end end
function PL.GatherMate(key, item, map)
    local n, t = Spots(key, NODES[item] or {}, map)
    return n > 0 and t or {}
end
