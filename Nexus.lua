-- Fieldkit [Forever] - everything that comes from NexusDB, the shared database (20 Dec 2026).
-- Recipes, trainers, vendors, stations and what you saw in the game live there; Fieldkit's other
-- files keep using the tables they always used (ns.RecipeData, ns.TrainerData, ns.VendorData ...).
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data
local DE = GetLocale() == "deDE"

local DB = NexusDB_AW_API
local OLD = not DB or (DB.VERSION or 0) < 2
-- too old: empty answers instead of errors, and a message at login
if OLD then DB = setmetatable({}, { __index = function() return function() return {} end end }) end
ns.DB = DB
ns.NexusOld = OLD -- for the info window

------------------------------------------------------------
-- The data
------------------------------------------------------------
local sellers = {}
for id, n in pairs(DB.Sellers()) do -- own copy: names learned in the game are written into it
    sellers[id] = { n[1], n[2], n[3], n[4], n[5], n[6], n[7] }
end
ns.RecipeData = { build = OLD and "?" or DB.Build("Professions"), profs = {}, npcs = sellers, creatures = DB.Creatures() }

-- npcId = { name, map, x, y, side (A/H/B), seen in Forever, zone (English) }
local trainers = {}
for id, t in pairs(DB.Trainers()) do
    trainers[id] = { DE and t[8] or t[5], t[1], t[2], t[3], t[4], t[6], t[7] }
end
-- per profession: ranks { name, max skill, spell }, trainers { npcId, trains up to skill },
-- recipes { spell, learn at skill, cost, item, yellow, grey, Alliance trainers, Horde trainers, name, estimated (1) }
ns.TrainerData = { build = ns.RecipeData.build, trainers = trainers, profs = {} }
ns.RankTrainers = {}

for _, key in ipairs(D.ORDER) do
    local recipes = DB.Recipes(key)
    if recipes then
        ns.RecipeData.profs[key] = recipes
        local p = { ranks = {}, trainers = DB.ProfessionTrainers(key), recipes = {} }
        for i, r in ipairs(DB.ProfessionRanks(key)) do p.ranks[i] = { r.name, r.max, r.id } end
        for id, e in pairs(recipes) do
            if e[25] then
                p.recipes[#p.recipes + 1] = { id, e[9] or 1, e[25], e[2] or 0, e[6] or e[9] or 1, e[8] or e[9] or 1,
                    DB.Team(e[26]), DB.Team(e[27]), e[1], e[28] and 1 or nil }
            end
        end
        table.sort(p.recipes, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
        ns.TrainerData.profs[key] = p
        ns.RankTrainers[key] = DB.RankTeachers(key)
    end
end

do
    local npcs, stock, names = DB.Vendors()
    ns.VendorData = { npcs = npcs or {}, stock = stock or {}, names = names or {} }
    ns.StationData = { anvil = DB.Stations("anvil"), forge = DB.Stations("forge"), fire = DB.Stations("fire") }
    -- 27 Dec 2026: mailboxes and auctioneers, by side (A, H, N = neutral); empty with an older NexusDB
    for _, kind in ipairs({ "mailbox", "auction" }) do
        for _, side in ipairs({ "A", "H", "N" }) do ns.StationData[kind .. side] = DB.Stations(kind .. side) end
    end
end

-- what trainers showed you: the recipes have it already, the trainer lists follow
local function Follow()
    for key, p in pairs(ns.TrainerData.profs) do
        local recipes = ns.RecipeData.profs[key]
        for _, r in ipairs(p.recipes) do
            r[2] = recipes[r[1]][9] or r[2]
            local s = r[10] and DB.SeenSpell(r[1])
            if s and s.skill then r[10] = nil end
        end
    end
end
Follow()

DB.OnChange(function(what)
    if what == "vendor" then
        if ns.Vendors and ns.Vendors.Dirty then ns.Vendors.Dirty() end
    elseif what ~= "station" then
        Follow()
        if ns.RecipeList and ns.RecipeList.Invalidate then ns.RecipeList.Invalidate() end
        if ns.Teachers and ns.Teachers.Dirty then ns.Teachers.Dirty() end
    end
end)

------------------------------------------------------------
-- What you saw at trainers: spell -> skill, cost, { npcId, ... }
------------------------------------------------------------
local function Side() return UnitFactionGroup("player") == "Horde" and "H" or "A" end

function ns.SeenAtTrainers(spell)
    local ids, mine = {}, Side()
    if not spell then return nil, nil, ids end
    for npc, t in pairs(DB.TrainerVisits()) do
        if t.teach and t.teach[spell] and (not t.side or t.side == mine) then ids[#ids + 1] = npc end
    end
    table.sort(ids)
    local s = DB.SeenSpell(spell)
    return s and s.skill, s and s.cost, ids
end

------------------------------------------------------------
-- A visit at a profession trainer goes into the shared memory
------------------------------------------------------------
-- recipes and ranks by their name in the game's language; only where the game gives no number
local names, items
local function Index()
    if names then return end
    local SpellName = ns.Src.SpellName
    if not SpellName(D.PROFS.alchemy.spell) then return end -- spell names are not there yet
    names, items = {}, {}
    local function Add(to, k, key, id, rank)
        if not k then return end
        to[k] = to[k] or {}
        table.insert(to[k], { id = id, key = key, rank = rank })
    end
    for key, recipes in pairs(ns.RecipeData.profs) do
        for id, e in pairs(recipes) do
            local n = SpellName(id)
            Add(names, n and n:lower(), key, id)
            if e[25] and e[2] and e[2] > 0 then Add(items, e[2], key, id) end
        end
        for _, r in ipairs(ns.TrainerData.profs[key].ranks) do
            local n = SpellName(r[3])
            Add(names, n and n:lower(), key, r[3], true)
        end
    end
end

-- of several with the same name: the profession the trainer asks for, then one that trainers teach
local function Pick(list, key)
    local best, bestN
    for _, c in ipairs(list or {}) do
        if not key or c.key == key then
            local e = not c.rank and ns.RecipeData.profs[c.key][c.id]
            local n = (c.rank or e[25]) and 2 or (e[14] or ""):find("T", 1, true) and 1 or 0
            if not bestN or n > bestN or (n == bestN and c.id < best.id) then best, bestN = c, n end
        end
    end
    return best
end

-- Trainers call ranks and bars differently ("Kürschnergeselle", "Eisenbarren") than the spell is
-- called: the one thing of this profession with exactly this skill and this price
local function ByPrice(key, skill, cost)
    if not (key and skill and cost and skill > 0 and cost > 0) then return end
    local found, n = nil, 0
    for id, e in pairs(ns.RecipeData.profs[key] or {}) do
        if e[25] == cost and e[9] == skill then found, n = { id = id, key = key }, n + 1 end
    end
    for _, r in ipairs(DB.ProfessionRanks(key)) do
        if r.cost == cost and r.skill == skill then found, n = { id = r.id, key = key, rank = true }, n + 1 end
    end
    return n == 1 and found or nil
end

local function ById(id)
    for key, recipes in pairs(ns.RecipeData.profs) do
        if recipes[id] then return { id = id, key = key } end
        for _, r in ipairs(ns.TrainerData.profs[key].ranks) do
            if r[3] == id then return { id = id, key = key, rank = true } end
        end
    end
end

local function Positive(v)
    v = tonumber(v)
    return v and v > 0 and v or nil
end

function ns.RecordTrainer()
    if not (GetNumTrainerServices and GetTrainerServiceInfo) then return end
    local guid = UnitGUID and ns.Open(UnitGUID("npc"))
    local npc = type(guid) == "string" and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if not npc then return end
    Index()
    if not names then return end
    -- Blizzard's trainer window hides recipes you cannot learn yet. Show all of them for
    -- the moment we read the list, then put the filter back.
    local off = {}
    if GetTrainerServiceTypeFilter and SetTrainerServiceTypeFilter then
        for _, kind in ipairs({ "available", "unavailable", "used" }) do
            local ok, on = pcall(GetTrainerServiceTypeFilter, kind)
            if ok and not on then
                off[#off + 1] = kind
                pcall(SetTrainerServiceTypeFilter, kind, 1)
            end
        end
    end
    local function Call(fn, i) -- results of a trainer function that may not exist
        if not fn then return end
        local ok, a, b = pcall(fn, i)
        if ok then return a, b end
    end
    local full = (UnitReaction and UnitReaction("npc", "player") or 4) < 6 -- from Honored on there is a discount
    local v = { npc = npc, name = ns.Open((UnitName("npc"))), side = Side(), time = time(), teach = {}, shown = {}, spells = {} }
    for i = 1, Call(GetNumTrainerServices) or 0 do
        local name, kind, third = GetTrainerServiceInfo(i)
        if name and kind ~= "header" and third ~= "header" then
            local profName, skill = Call(GetTrainerServiceSkillReq, i)
            local key = profName and ns.KeyFor(profName)
            local tip = C_TooltipInfo and Call(C_TooltipInfo.GetTrainerService, i)
            local e
            if tip and tip.id then
                local isItem = Enum and Enum.TooltipDataType and tip.type == Enum.TooltipDataType.Item
                if isItem then
                    local l = items[tip.id]
                    if l and #l == 1 then e = l[1] end
                else
                    e = ById(tip.id)
                end
            end
            e = e or Pick(names[name:lower()], key) or (full and ByPrice(key, tonumber(skill), tonumber((Call(GetTrainerServiceCost, i)))))
            if e then
                v.teach[e.id] = true
                if not e.rank then v.shown[e.key] = true end
                v.spells[e.id] = {
                    skill = not e.rank and Positive(skill) or nil,
                    level = Positive((Call(GetTrainerServiceLevelReq, i))),
                    cost = full and Positive((Call(GetTrainerServiceCost, i))) or nil,
                }
            end
        end
    end
    for _, kind in ipairs(off) do pcall(SetTrainerServiceTypeFilter, kind, 0) end
    if not next(v.teach) then return end -- a class trainer, a weapon master ...
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
    if pos then
        local x, y = pos:GetXY()
        if x and y then v.map, v.x, v.y = map, math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10 end
    end
    DB.SeeTrainer(v)
end

------------------------------------------------------------
-- What Fieldkit kept itself before there was NexusDB moves over once. The old lists stay in
-- FieldkitDB (trainerSeen, learnSeen, colorSeen, vendorNpcs, vendorSeen, stationSeen), nothing reads them any more.
------------------------------------------------------------
local function TakeOver()
    local F = FieldkitDB
    if not F or OLD then return end
    Index()
    if not names then C_Timer.After(5, TakeOver) return end
    local visits, more = {}, { vendors = {}, prices = F.vendorSeen, stations = F.stationSeen, colors = {}, skills = {} }
    for npc, t in pairs(F.trainerSeen or {}) do
        local known = trainers[npc]
        local side = known and known[5] ~= "B" and known[5] or nil
        local v = { npc = npc, name = t.name, side = side, map = t.map, x = t.x, y = t.y, time = t.time, teach = {}, shown = {} }
        for name, s in pairs(t.services or {}) do
            local c = Pick(names[name], s.prof) or ByPrice(s.prof, s.skill, s.cost)
            -- without a profession only ranks: class spells can have the same name as a recipe
            if c and (s.prof or c.rank) then
                v.teach[c.id] = true
                if not c.rank then v.shown[c.key] = true end
            end
        end
        if next(v.teach) then visits[#visits + 1] = v end
    end
    for npc, o in pairs(F.vendorNpcs or {}) do
        if o.map and type(o.name) == "string" then
            more.vendors[#more.vendors + 1] = { npc = npc, name = o.name, side = o.side, map = o.map, x = o.x, y = o.y,
                time = o.t, repair = o.repair, items = o.items, prices = o.prices }
        end
    end
    for _, list in pairs(F.colorSeen or {}) do for id, c in pairs(list) do more.colors[id] = c end end
    for _, list in pairs(F.learnSeen or {}) do for id, skill in pairs(list) do more.skills[id] = skill end end
    DB.TakeOver(ADDON .. " 2", visits, more) -- 2: the first try missed ranks and bars
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    if OLD then
        print("|cff8fbf5aFieldkit|r " .. (DE and "NexusDB fehlt oder ist zu alt, bitte aktualisieren." or "NexusDB is missing or too old, please update it."))
        return
    end
    C_Timer.After(3, TakeOver) -- the spell names are there a moment after login
end)
