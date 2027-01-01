-- Fieldkit [Forever] - core
-- Author: Andreaswagner-ux, License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local db, char
local nameToKey = {}

------------------------------------------------------------
-- Helpers
------------------------------------------------------------
-- window texts (0.6.0): Locales.lua, English as fallback
local function T(k, d) return (ns.L and ns.L[k]) or d end
local TX = ns.TX

-- Blizzard "Track recipe" (7 Dec 2026): the client wants (recipeID, tracked, isRecraft); without the
-- third value the call failed and nothing was ticked. True when the game took it.
local function TrackRecipe(id, on)
    local T = C_TradeSkillUI
    if not (id and T and T.SetRecipeTracked) then return false end
    local ok = pcall(T.SetRecipeTracked, id, on, false)
    if not ok then ok = pcall(T.SetRecipeTracked, id, on) end
    if not ok then return false end
    if T.IsRecipeTracked then
        local ok2, now = pcall(T.IsRecipeTracked, id, false)
        if ok2 and now ~= nil then return (now and true or false) == on end
    end
    return true
end

local Print = ns.Print

local lastTomTom -- uid of the TomTom waypoint Fieldkit set last

-- Trainer waypoint with Blizzard's own map pin and on-screen arrow (0.4.1).
-- w = { map = uiMapID, x = 0..100, y = 0..100, name = trainer }
local function SetWaypoint(w)
    if not (w and w.map and w.map > 0 and w.x and w.y) then return false end
    local zone = ""
    if C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, w.map)
        if ok and info and info.name then zone = info.name end
    end
    local where = (w.name or "?") .. ", " .. zone .. string.format(" (%.1f, %.1f)", w.x, w.y)
    -- title for TomTom: "Stephen Ryback, Kochkunstlehrer" / "Erste-Hilfe-Lehrer" / "Cooking Trainer"
    local title = w.name or "?"
    local job = w.title
    if not job and w.prof and w.prof ~= "" then
        if GetLocale and GetLocale() == "deDE" then
            job = w.prof:find(" ", 1, true) and (w.prof:gsub(" ", "-") .. "-Lehrer") or (w.prof .. "lehrer")
        else
            job = w.prof .. " Trainer"
        end
    end
    if job then title = title .. ", " .. job end
    -- Fieldkit's own arrow (0.4.1, 6 Dec 2026): replaces Blizzard's pin and TomTom's arrow
    local arrowOn = ns.Arrow and ns.Arrow.IsOn()
    if arrowOn then
        ns.Arrow.Set({ map = w.map, x = w.x, y = w.y, name = w.name, title = job, icon = w.icon })
    end
    local set = false
    local tt0 = _G.TomTom
    local withTomTom = tt0 and tt0.AddWaypoint and not (db and db.settings and db.settings.tomtom == false)
    if withTomTom or arrowOn then
        -- TomTom on: no Blizzard pin, it takes the TomTom arrow away across zones (5 Dec 2026).
        -- Clear an old Blizzard pin of ours as well.
        -- Only when there is one: clearing fires an event that TomTom answers by clearing its arrow,
        -- so the TomTom waypoint is then added a moment later (see below).
        local has = C_Map and C_Map.HasUserWaypoint and select(2, pcall(C_Map.HasUserWaypoint))
        if has then
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, false)
            end
            if C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
            w.ttDelay = 0.5
        end
    elseif C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        local allowed = true
        if C_Map.CanSetUserWaypointOnMap then
            local ok, can = pcall(C_Map.CanSetUserWaypointOnMap, w.map)
            if ok and can == false then allowed = false end
        end
        if allowed then
            local ok, point = pcall(UiMapPoint.CreateFromCoordinates, w.map, w.x / 100, w.y / 100)
            if ok and point then set = pcall(C_Map.SetUserWaypoint, point) end
            if set and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
            end
        end
    end
    -- TomTom arrow (if TomTom is loaded), in addition to Blizzard's pin
    local tt = _G.TomTom
    local useTT = not (db and db.settings and db.settings.tomtom == false)
    if tt and tt.AddWaypoint and useTT then
        local function Add()
            if lastTomTom and lastTomTom ~= true and tt.RemoveWaypoint then pcall(tt.RemoveWaypoint, tt, lastTomTom) end
            local ok, uid = pcall(tt.AddWaypoint, tt, w.map, w.x / 100, w.y / 100,
                { title = title, persistent = false, minimap = true, world = true, crazy = not arrowOn, from = "Fieldkit" })
            lastTomTom = ok and uid or nil
        end
        if w.ttDelay then
            -- remove the old one now, add the new one after TomTom has handled the cleared pin
            if lastTomTom and lastTomTom ~= true and tt.RemoveWaypoint then pcall(tt.RemoveWaypoint, tt, lastTomTom) end
            lastTomTom = true -- placeholder until the delayed add
            C_Timer.After(w.ttDelay, Add)
        else
            Add()
        end
    end
    if set or lastTomTom or arrowOn then
        Print(TX("Waypoint: ", "Wegpunkt: ") .. title .. ", " .. zone .. string.format(" (%.1f, %.1f)", w.x, w.y)
            .. (arrowOn and TX(" (Fieldkit arrow)", " (Fieldkit-Richtungspfeil)") or (lastTomTom and TX(" (TomTom arrow)", " (TomTom-Richtungspfeil)") or ""))
            .. TX(". Right-click the line or the arrow to remove it.", ". Rechtsklick auf die Zeile oder den Richtungspfeil entfernt ihn."))
        -- 25 Dec 2026: no direction across continents, say so instead of an arrow that seems off
        local U = ns.Vendors and ns.Vendors.Util
        if arrowOn and U then
            local c, px, py = U.PlayerWorld()
            local d = c and U.Dist({ map = w.map, x = w.x, y = w.y }, c, px, py)
            if d and d >= 1e6 and d < 1e7 then
                Print(TX("That is on another continent. The arrow shows the way once you are there.",
                    "Das ist auf einem anderen Kontinent. Der Richtungspfeil zeigt den Weg, sobald du dort bist."))
            end
        end
        return true
    end
    if set then
        Print(TX("Waypoint: %s. Right-click the line to remove it.", "Wegpunkt: %s. Rechtsklick auf die Zeile entfernt ihn."):format(where))
    else
        Print(TX("Target: %s (no waypoint possible on this map).", "Ziel: %s (auf dieser Karte ist kein Wegpunkt möglich)."):format(where))
    end
    return set
end

local function ClearWaypoint(silent)
    if ns.Arrow then ns.Arrow.Clear() end
    local tt = _G.TomTom
    if lastTomTom and lastTomTom ~= true and tt and tt.RemoveWaypoint then pcall(tt.RemoveWaypoint, tt, lastTomTom) end
    lastTomTom = nil
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, false)
    end
    if C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
    if not silent then Print(TX("Waypoint removed.", "Wegpunkt entfernt.")) end
end

-- icon of a profession (for the arrow)
local function ProfIcon(key)
    local p = ns.Data and ns.Data.PROFS and ns.Data.PROFS[key]
    if not p then return nil end
    local fn = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
    if not fn then return nil end
    local ok, tex = pcall(fn, p.spell)
    return ok and tex or nil
end

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(id)
        if info then return info.name end
    end
    if GetSpellInfo then return (GetSpellInfo(id)) end
end

local function BuildNameLookup()
    wipe(nameToKey)
    for key, p in pairs(D.PROFS) do
        for _, n in ipairs(p.names) do nameToKey[n:lower()] = key end
        local s = SpellName(p.spell)
        if s then nameToKey[s:lower()] = key end
        -- e.g. Smelting belongs to Mining
        if p.opener and p.opener ~= p.spell then
            local o = SpellName(p.opener)
            if o then nameToKey[o:lower()] = key end
        end
    end
end

local function KeyFor(name)
    if type(name) ~= "string" or name == "" then return end
    local low = name:lower()
    if nameToKey[low] then return nameToKey[low] end
    -- Fallback for names like "Classic Blacksmithing"
    for n, key in pairs(nameToKey) do
        if low:find(n, 1, true) then return key end
    end
end

ns.KeyFor = KeyFor

-- 1 Jan 2027 (Andreas: he switched something off for one character, and it was back later): every character has its own
-- settings. FieldkitDB.base = what was set for all before, a new character starts with it.
local function Copy(t)
    if type(t) ~= "table" then return t end
    local n = {}
    for k, v in pairs(t) do n[k] = Copy(v) end
    return n
end
-- FieldkitDB.shared = what is no setting and counts for all: the changelog was shown, the last scan of the auction house.
local function InitDB()
    FieldkitDB = FieldkitDB or {}
    FieldkitCharDB = FieldkitCharDB or {}
    FieldkitDB.base = FieldkitDB.base or FieldkitDB.settings or {}
    if not FieldkitDB.shared then
        local b = FieldkitDB.base
        FieldkitDB.shared = { infoSeen = b.infoSeen, infoVersion = b.infoVersion, lastReplicate = b.lastReplicate }
        b.infoSeen, b.infoVersion, b.lastReplicate = nil, nil, nil
    end
    FieldkitCharDB.settings = FieldkitCharDB.settings or Copy(FieldkitDB.base)
    FieldkitDB.settings = FieldkitCharDB.settings -- everybody reads it here, Squared Away too
    if FieldkitDB.settings.autoOpen == nil then FieldkitDB.settings.autoOpen = true end
    FieldkitDB.chars = FieldkitDB.chars or {}
    -- Data version 2: recipes are sorted per profession. Older saved lists were mixed, so drop them.
    if (FieldkitDB.dataVersion or 1) < 2 then
        for _, c in pairs(FieldkitDB.chars) do c.recipes = {} end
        FieldkitDB.dataVersion = 2
    end
    local k =(UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
    FieldkitDB.chars[k] = FieldkitDB.chars[k] or { profs = {}, recipes = {} }
    db = FieldkitDB
    char = FieldkitDB.chars[k]
    -- settings (0.4.0): defaults for everything in the settings window
    local DEFAULTS = {
        autoOpen = true, showFK = true, minimap = true,
        gatherShow = true, gatherCombat = false, bank = true, resolve = true, stack = 10,
        trainerNote = true, matTip = true, soon = 25, tomtom = true, arrow = true, arrowSound = true,
        profitBox = true, priceSource = "auto", autoScan = false,
    }
    for key, v in pairs(DEFAULTS) do
        if db.settings[key] == nil then db.settings[key] = v end
    end
    -- left over from the old window (removed 23 Dec 2026)
    db.settings.pos, db.settings.filter, db.settings.welcomed = nil, nil, nil
    db.settings.suggest, db.settings.legend = nil, nil -- the suggestions and the legend of the gathering list are gone
    char.foldProf = nil
    -- gathering list per character: pinned recipes, amounts, switched off and collapsed professions
    char.gather = char.gather or {}
    for _, t in ipairs({ "pins", "amount", "off", "collapsed" }) do
        char.gather[t] = char.gather[t] or {}
    end
    -- 8 Dec 2026: "count as gather" is gone (gathered materials always count as gathered)
    char.gather.noGather = nil
end

------------------------------------------------------------
-- Scanning
------------------------------------------------------------
local function ScanSkills()
    local profs = {}
    if GetNumSkillLines and GetSkillLineInfo then
        -- Classic skill list (Character window, Skills tab)
        for i = 1, GetNumSkillLines() do
            local name, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(i)
            if name and not isHeader then
                local key = KeyFor(name)
                if key then
                    profs[key] = { name = name, rank = rank or 0, max = maxRank or 0 }
                end
            end
        end
    elseif GetProfessions and GetProfessionInfo then
        -- Newer client: profession indices
        for _, idx in pairs({ GetProfessions() }) do
            if idx then
                local name, _, rank, maxRank = GetProfessionInfo(idx)
                local key = KeyFor(name)
                if key then
                    profs[key] = { name = name, rank = rank or 0, max = maxRank or 0 }
                end
            end
        end
    else
        return
    end
    -- one chat line when a profession just hit its skill cap (0.4.0, can be switched off)
    local old = char.profs or {}
    if db.settings.trainerNote then
        for key, pr in pairs(profs) do
            local o = old[key]
            if o and o.rank < o.max and pr.max > 0 and pr.rank >= pr.max and pr.max < 300 then
                local L = ns.L or {}
                Print((L.CAP_REACHED or "%s: skill cap %d reached, visit your trainer."):format(pr.name, pr.max))
            end
        end
    end
    -- 10 Dec 2026 (Andreas): a gathering profession just learned switches its arrow on,
    -- once (Mining: ore arrow, Herbalism: herb arrow). Only when it is new for this
    -- character, so an arrow switched off on purpose stays off.
    if char.profs then
        local L = ns.L or {}
        for key, setting in pairs({ mining = "oreArrow", herbalism = "herbArrow" }) do
            if profs[key] and not old[key] then
                if ns.Arrow and ns.Arrow.GatherMateOn and ns.Arrow.GatherMateOn() then
                    ns.Arrow.HerbMode(true, setting)
                    Print((L.AUTO_ARROW_ON or "%s learned: the arrow to the nearest spot is on (settings or /fk %s)."):format(
                        profs[key].name, key == "mining" and "erz" or "kraut"))
                else
                    Print((L.AUTO_ARROW_NOGM or "%s learned: for the arrow to the nearest spot, install GatherMate2."):format(profs[key].name))
                end
            end
        end
    end
    char.profs = profs
end

-- Merge so that a filtered or collapsed list never loses known recipes
-- Recipes the client shows in every profession window but that belong to Cooking only
local function IsCookingOnly(r)
    if r.recipeID and D.COOKING_ONLY.ids[r.recipeID] then return true end
    local low = (r.name or ""):lower()
    for _, pat in ipairs(D.COOKING_ONLY.patterns) do
        if low:find(pat, 1, true) then return true end
    end
    return false
end

local function BelongsTo(key, r)
    return key == "cooking" or not IsCookingOnly(r)
end

-- Remove misplaced recipes from data saved by older versions, and recipes saved twice:
-- after a switch of the client language the same recipe came back under its new name.
-- Every character's list gets the names of the current client language.
local function CleanStoredRecipes()
    for _, c in pairs(FieldkitDB.chars or {}) do
        for key, rec in pairs(c.recipes or {}) do
            if rec.list then
                local clean, byId, byName = {}, {}, {}
                for _, r in ipairs(rec.list) do
                    if r.recipeID then r.name = SpellName(r.recipeID) or r.name end
                    local same = (r.recipeID and byId[r.recipeID]) or byName[r.name or ""]
                    if same then
                        if (r.avail or 0) > (same.avail or 0) then same.avail = r.avail end
                    elseif BelongsTo(key, r) then
                        clean[#clean + 1] = r
                        if r.recipeID then byId[r.recipeID] = r end
                        if r.name then byName[r.name] = r end
                    end
                end
                rec.list = clean
            end
        end
    end
end

local function StoreRecipes(key, list)
    local old = char.recipes[key] and char.recipes[key].list or {}
    local result, seen, seenId = {}, {}, {}
    for _, r in ipairs(list) do
        if BelongsTo(key, r) then
            result[#result + 1] = r
            seen[r.name] = true
            if r.recipeID then seenId[r.recipeID] = true end
        end
    end
    for _, r in ipairs(old) do
        -- by ID first: the name changes with the client language
        if not seen[r.name] and not (r.recipeID and seenId[r.recipeID]) and BelongsTo(key, r) then
            r.avail = 0
            result[#result + 1] = r
        end
    end
    char.recipes[key] = { list = result, scanned = time() }
end

-- Recipes from Fieldkit's own data (0.6.0): every recipe the character knows is listed
-- without opening the profession window, and the skill colour follows the current skill.
local RD = ns.RecipeData
local function KindFor(e, rank)
    local y, g, gr = e[6], e[7], e[8]
    if not (y and g and gr) then return nil end
    if rank < y then return "optimal" elseif rank < g then return "medium"
    elseif rank < gr then return "easy" end
    return "trivial"
end
local function DataReagents(e)
    local list, r = {}, e[11] or {}
    for i = 1, #r, 2 do list[#list + 1] = { ids = { r[i] }, need = r[i + 1] } end
    return list
end
local function KnowsSpell(id)
    if IsPlayerSpell then
        local ok, k = pcall(IsPlayerSpell, id)
        if ok and k then return true end
    end
    return false
end
function ns.FillFromData()
    if not (RD and char and char.profs) then return end
    char.recipes = char.recipes or {}
    for key, pr in pairs(char.profs) do
        local data = RD.profs[key]
        if data then
            local rec = char.recipes[key]
            if not rec then rec = { list = {}, scanned = 0 }; char.recipes[key] = rec end
            local have = {}
            for _, r in ipairs(rec.list) do
                if r.recipeID then have[r.recipeID] = r end
                -- the colour follows the skill, also between two visits to the profession window
                local e = r.recipeID and data[r.recipeID]
                if e then r.kind = KindFor(e, pr.rank or 0) or r.kind end
            end
            for id, e in pairs(data) do
                if not have[id] and KnowsSpell(id) then
                    local r = {
                        name = SpellName(id) or e[1], kind = KindFor(e, pr.rank or 0) or "easy", avail = 0,
                        link = (e[2] and e[2] > 0) and ("item:" .. e[2]) or nil, recipeID = id,
                        reagents = DataReagents(e),
                    }
                    if BelongsTo(key, r) then rec.list[#rec.list + 1] = r end
                end
            end
        end
    end
end

-- Newer profession interface (C_TradeSkillUI)
local MODERN_DIFF = { [0] = "optimal", [1] = "medium", [2] = "easy", [3] = "trivial" }

local function ModernProfName()
    local T = C_TradeSkillUI
    if T.GetBaseProfessionInfo then
        local i = T.GetBaseProfessionInfo()
        if i and i.professionName and i.professionName ~= "" then return i.professionName end
    end
    if T.GetChildProfessionInfo then
        local i = T.GetChildProfessionInfo()
        if i then return i.parentProfessionName or i.professionName end
    end
    if T.GetTradeSkillLine then
        local _, name = T.GetTradeSkillLine()
        if type(name) == "string" then return name end
    end
end

-- Which profession does a recipe belong to? Asks the game per recipe,
-- because GetAllRecipeIDs on Forever returns the recipes of all professions.
local RecipeProfKey
do -- in a block: a Lua file may have 200 local variables, this one is close to it
local function AskProfKey(id)
    local T = C_TradeSkillUI
    if T.GetProfessionInfoByRecipeID then
        local ok, i = pcall(T.GetProfessionInfoByRecipeID, id)
        if ok and i then
            local key = KeyFor(i.parentProfessionName) or KeyFor(i.professionName)
            if key then return key end
        end
    end
    if T.GetTradeSkillLineForRecipe then
        local ok, tsID, lineName, parentID = pcall(T.GetTradeSkillLineForRecipe, id)
        if ok then
            local key = KeyFor(lineName)
            if not key and T.GetTradeSkillDisplayName then
                if parentID then key = KeyFor(T.GetTradeSkillDisplayName(parentID)) end
                if not key and tsID then key = KeyFor(T.GetTradeSkillDisplayName(tsID)) end
            end
            if key then return key end
        end
    end
end

local profOf = {} -- recipe ID -> profession: never changes, so the game is asked only once
function RecipeProfKey(id)
    if not profOf[id] then profOf[id] = AskProfKey(id) end
    return profOf[id]
end
end

local function LinkID(link)
    return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

-- Reagents of a recipe in the newer interface: { {id, need, name}, ... }
local function ReadReagents(id)
    local T = C_TradeSkillUI
    local list = {}
    if T.GetRecipeSchematic then
        local ok, s = pcall(T.GetRecipeSchematic, id, false)
        if ok and s and s.reagentSlotSchematics then
            for _, slot in ipairs(s.reagentSlotSchematics) do
                -- Only required reagents (skip optional / finishing ones)
                local required = slot.required
                if required == nil then required = (slot.reagentType == nil or slot.reagentType == 1) end
                if required and slot.reagents and slot.quantityRequired then
                    local ids = {}
                    for _, r in ipairs(slot.reagents) do
                        if r.itemID then ids[#ids + 1] = r.itemID end
                    end
                    if #ids > 0 then
                        list[#list + 1] = { ids = ids, need = slot.quantityRequired }
                    end
                end
            end
            if #list > 0 then return list end
        end
    end
    if T.GetRecipeNumReagents and T.GetRecipeReagentInfo then
        local ok, n = pcall(T.GetRecipeNumReagents, id)
        if ok and n then
            for j = 1, n do
                local name, _, need = T.GetRecipeReagentInfo(id, j)
                local link = T.GetRecipeReagentItemLink and T.GetRecipeReagentItemLink(id, j)
                local rid = LinkID(link)
                if rid and need then list[#list + 1] = { ids = { rid }, need = need, name = name } end
            end
        end
    end
    return list
end
-- They never change, but every item you craft reads all recipes again (30 Dec 2026): ask once
local ModernReagents
do
    local known = {}
    function ModernReagents(id)
        local list = known[id]
        if not list then
            list = ReadReagents(id)
            if #list > 0 then known[id] = list end
        end
        return list
    end
end

-- Reagents in the old Classic interface
local function ClassicReagents(i, numFn, infoFn, linkFn)
    local list = {}
    if not (numFn and infoFn and linkFn) then return list end
    for j = 1, numFn(i) or 0 do
        local name, _, need = infoFn(i, j)
        local rid = LinkID(linkFn(i, j))
        if rid and need then list[#list + 1] = { ids = { rid }, need = need, name = name } end
    end
    return list
end

local warnedUnmapped = false

-- Yellow, green and grey from the game (11 Dec 2026, Andreas): the profession window shows the
-- real colour of every learned recipe at your skill. Each sighting narrows where the colour
-- changes; NexusDB keeps that for all characters and puts it into the recipes.
local COLOR_STEP = { optimal = 0, medium = 1, easy = 2, trivial = 3 }
local function LearnColors(key, list)
    local pr = char and char.profs and char.profs[key]
    local rank = pr and pr.rank
    if not rank or rank <= 0 then return end
    local seen = {}
    for _, r in ipairs(list) do
        if r.recipeID then seen[r.recipeID] = COLOR_STEP[r.kind] end
    end
    if next(seen) then ns.DB.SeeColors(rank, seen) end
    if ns.RecipeList and ns.RecipeList.Invalidate then ns.RecipeList.Invalidate() end
end

local function ScanModern()
    local T = C_TradeSkillUI
    local ids = T.GetAllRecipeIDs() or {}
    local buckets, mapped, unmapped = {}, 0, 0
    for _, id in ipairs(ids) do
        local info = T.GetRecipeInfo and T.GetRecipeInfo(id)
        if info and info.learned and not info.isDummyRecipe and info.name then
            local key = RecipeProfKey(id)
            if key then
                mapped = mapped + 1
                local d = info.relativeDifficulty or info.difficulty
                local kind = MODERN_DIFF[d] or (type(d) == "string" and d) or "easy"
                local link = T.GetRecipeItemLink and T.GetRecipeItemLink(id)
                if not link and T.GetRecipeOutputItemData then
                    local okO, o = pcall(T.GetRecipeOutputItemData, id)
                    if okO and o then
                        link = o.hyperlink or (o.itemID and ("item:" .. o.itemID))
                    end
                end
                if not link and T.GetRecipeSchematic then
                    local okS, s = pcall(T.GetRecipeSchematic, id, false)
                    if okS and s and s.outputItemID then link = "item:" .. s.outputItemID end
                end
                buckets[key] = buckets[key] or {}
                local list = buckets[key]
                list[#list + 1] = {
                    name = info.name, kind = kind, avail = info.numAvailable or 0,
                    link = link, recipeID = id, reagents = ModernReagents(id),
                }
            else
                unmapped = unmapped + 1
            end
        end
    end
    for key, list in pairs(buckets) do
        StoreRecipes(key, list)
        pcall(LearnColors, key, list)
    end
    if mapped == 0 and unmapped > 0 and not warnedUnmapped then
        warnedUnmapped = true
        Print("Cannot tell which profession the recipes belong to. Please send the output of /fk api.")
    end
end

-- One recipe read straight from the game by its ID (for recipes tracked with the
-- Blizzard "track recipe" box before Fieldkit saw them in a scan)
local function RecipeFromID(id)
    local T = C_TradeSkillUI
    if not (T and T.GetRecipeInfo) then return end
    local ok, info = pcall(T.GetRecipeInfo, id)
    if not ok or not info or not info.name then return end
    local key = RecipeProfKey(id)
    if not key then return end
    local d = info.relativeDifficulty or info.difficulty
    local link = T.GetRecipeItemLink and T.GetRecipeItemLink(id)
    if not link and T.GetRecipeOutputItemData then
        local okO, o = pcall(T.GetRecipeOutputItemData, id)
        if okO and o then link = o.hyperlink or (o.itemID and ("item:" .. o.itemID)) end
    end
    if not link and T.GetRecipeSchematic then
        local okS, s = pcall(T.GetRecipeSchematic, id, false)
        if okS and s and s.outputItemID then link = "item:" .. s.outputItemID end
    end
    return key, {
        name = info.name, kind = MODERN_DIFF[d] or (type(d) == "string" and d) or "easy", avail = 0,
        link = link, recipeID = id, reagents = ModernReagents(id),
    }
end

local function ScanTrade()
    if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs then
        local ok, err = pcall(ScanModern)
        if not ok then DEFAULT_CHAT_FRAME:AddMessage("|cff8fbf5aFieldkit:|r recipe scan failed: " .. tostring(err)) end
        return
    end
    if not (GetTradeSkillLine and GetNumTradeSkills) then return end
    local key = KeyFor((GetTradeSkillLine()))
    if not key then return end
    local list = {}
    for i = 1, GetNumTradeSkills() do
        local name, kind, avail = GetTradeSkillInfo(i)
        if name and kind ~= "header" then
            list[#list + 1] = {
                name = name, kind = kind, avail = avail or 0,
                link = GetTradeSkillItemLink and GetTradeSkillItemLink(i),
                reagents = ClassicReagents(i, GetTradeSkillNumReagents, GetTradeSkillReagentInfo,
                    GetTradeSkillReagentItemLink),
            }
        end
    end
    if #list > 0 then StoreRecipes(key, list) end
end

local function ScanCraft()
    if not (GetCraftDisplaySkillLine and GetNumCrafts) then return end
    local key = KeyFor((GetCraftDisplaySkillLine()))
    if not key then return end
    local list = {}
    for i = 1, GetNumCrafts() do
        local name, _, kind, avail = GetCraftInfo(i)
        if name and kind ~= "header" then
            list[#list + 1] = {
                name = name, kind = kind, avail = avail or 0,
                link = GetCraftItemLink and GetCraftItemLink(i),
                reagents = ClassicReagents(i, GetCraftNumReagents, GetCraftReagentInfo,
                    GetCraftReagentItemLink),
            }
        end
    end
    if #list > 0 then StoreRecipes(key, list) end
end

-- Which profession is open in the Blizzard window right now?
local function OpenProfKey()
    if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs then
        local ok, name = pcall(ModernProfName)
        if ok then return KeyFor(name) end
    end
    if GetTradeSkillLine then
        local key = KeyFor((GetTradeSkillLine()))
        if key then return key end
    end
    if GetCraftDisplaySkillLine then return KeyFor((GetCraftDisplaySkillLine())) end
end

-- Select a recipe in the Blizzard profession window
local function OpenRecipeInBlizzard(e)
    local T = C_TradeSkillUI
    local id = e.recipeID
    if id then
        -- Profession window already open (modern UI): select the recipe in its list (6 Dec 2026)
        local PF = _G.ProfessionsFrame
        local page = PF and PF:IsShown() and PF.CraftingPage
        local list = page and page.RecipeList
        if list and T and T.GetRecipeInfo then
            local okI, info = pcall(T.GetRecipeInfo, id)
            if okI and info then
                -- a text in the search box can hide the recipe: clear it first
                local sb = list.SearchBox
                if sb and sb.GetText and sb:GetText() ~= "" and sb.SetText then pcall(sb.SetText, sb, "") end
                -- 23 Dec 2026: the list answers nothing (and no error) when the recipe is not in it, e.g.
                -- filtered out or the list of a new profession not filled yet: then ask the page itself
                if list.SelectRecipe then
                    local okS, found = pcall(list.SelectRecipe, list, info, true)
                    if okS and found then return true end
                end
                if page.SelectRecipe and pcall(page.SelectRecipe, page, info) then return true end
            end
        end
        -- Newer profession window
        if T and T.OpenRecipe then
            if pcall(T.OpenRecipe, id) then return true end
        end
        if _G.TradeSkillFrame and TradeSkillFrame.SelectRecipe then
            if pcall(TradeSkillFrame.SelectRecipe, TradeSkillFrame, id) then return true end
        end
    end
    -- Old Classic window: find the recipe by name
    if GetNumTradeSkills and TradeSkillFrame_SetSelection and _G.TradeSkillFrame and TradeSkillFrame:IsShown() then
        for i = 1, GetNumTradeSkills() do
            if GetTradeSkillInfo(i) == e.name then
                TradeSkillFrame_SetSelection(i)
                if TradeSkillFrame_Update then TradeSkillFrame_Update() end
                return true
            end
        end
    end
    if GetNumCrafts and CraftFrame_SetSelection and _G.CraftFrame and CraftFrame:IsShown() then
        for i = 1, GetNumCrafts() do
            if GetCraftInfo(i) == e.name then
                CraftFrame_SetSelection(i)
                if CraftFrame_Update then CraftFrame_Update() end
                return true
            end
        end
    end
    return false
end

local GREY, GOLD = "|cff999999", "|cffffd100"

local function BagCount(id)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
    return GetItemCount and GetItemCount(id) or 0
end

local function ItemName(id)
    local name
    if C_Item and C_Item.GetItemInfo then name = C_Item.GetItemInfo(id) else name = GetItemInfo(id) end
    return name
end

-- How many can be made right now from the bags
local function Craftable(r)
    if not r.reagents or #r.reagents == 0 then return r.avail or 0 end
    local count = math.huge
    for _, rg in ipairs(r.reagents) do
        local have = 0
        for _, id in ipairs(rg.ids) do have = have + BagCount(id) end
        count = math.min(count, math.floor(have / rg.need))
        if count == 0 then return 0 end
    end
    return count
end


local RankConsumables
do
local BETTER = { food = TX("You can make better food", "Du kannst besseres Essen herstellen"),
    potion = TX("You can make a better potion", "Du kannst einen besseren Trank herstellen"),
    bandage = TX("You can make a better bandage", "Du kannst einen besseren Verband herstellen") }
local BEST = { food = TX("Best food you can make.", "Bestes Essen, das du herstellen kannst."),
    potion = TX("Best potion you can make.", "Bester Trank, den du herstellen kannst."),
    bandage = TX("Best bandage you can make.", "Bester Verband, den du herstellen kannst.") }

-- Among usable consumables of the same kind, only the best stays green
function RankConsumables(list)
    local best = {}
    for _, x in ipairs(list) do
        if x.rate.state == "up" and x.r.link then
            local c = ns.ConsumableInfo(x.r.link)
            if c then
                x.cons = c
                local b = best[c.group]
                if not b or c.score > b.cons.score then best[c.group] = x end
            end
        end
    end
    for _, x in ipairs(list) do
        local c = x.cons
        if c then
            local b = best[c.group]
            local lines = x.rate.lines
            lines[#lines + 1] = { TX("Effect: ", "Wirkung: ") .. ns.DescribeConsumable(c), 0.7, 0.7, 0.7 }
            if c.score < b.cons.score then
                x.rate.state = "weaker"
                lines[#lines + 1] = { BETTER[c.group] .. ": " .. b.r.name
                    .. " (" .. ns.DescribeConsumable(b.cons) .. ").", 1, 0.82, 0 }
            else
                lines[#lines + 1] = { BEST[c.group], 0.25, 1, 0.25 }
            end
        end
    end
end
end

-- All known recipes of a profession with rating and craftable count, consumables ranked against
-- each other (for the recipe list)
local function RatedList(key)
    local rec = char.recipes[key]
    if not rec or #rec.list == 0 then return nil end
    local list = {}
    for _, r in ipairs(rec.list) do
        list[#list + 1] = { r = r, rate = ns.Rate(r.link), count = Craftable(r) }
    end
    RankConsumables(list)
    return list
end

-- Recipes ticked with the Blizzard "track recipe" box (0.4.1): recipe ID -> true
local function TrackedSet()
    local set = {}
    local T = C_TradeSkillUI
    if T and T.GetRecipesTracked then
        for _, recraft in ipairs({ false, true }) do
            local ok, list = pcall(T.GetRecipesTracked, recraft)
            if ok and type(list) == "table" then
                for _, id in ipairs(list) do set[id] = true end
            end
        end
    end
    return set
end

local function IsPinned(key, name)
    local p = char.gather.pins[key]
    return p and p[name] and true or false
end

-- items made by my own recipes: itemID -> { key, r } (material navigation, plan item 12)
local function MyProducts()
    local map = {}
    for key, rec in pairs(char.recipes or {}) do
        for _, r in ipairs(rec.list or {}) do
            local id = LinkID(r.link)
            if id and not map[id] then map[id] = { key = key, r = r } end
        end
    end
    return map
end

local CalcProfit -- set below

------------------------------------------------------------
-- Learn next: trainer recipes and ranks (data and your own trainer visits: NexusDB, see Nexus.lua)
------------------------------------------------------------
local TD = ns.TrainerData
-- how many skill points ahead "Soon" looks (settings window, 0.4.0)
local function Soon() return (db and db.settings.soon) or 25 end

-- Rank requirements: { skill needed, level for crafting, level for gathering }
local RANK_REQ = {
    Journeyman = { 50, 10, 0 },
    Expert     = { 125, 20, 10 },
    Artisan    = { 200, 35, 25 },
}
-- In Forever, Expert Cooking and First Aid come from a book, Artisan from a quest
local RANK_SPECIAL = { cooking = true, firstaid = true }

local function Faction()
    local f = UnitFactionGroup and UnitFactionGroup("player")
    return f == "Horde" and "H" or "A"
end

local function ZoneName(mapID, english)
    if C_Map and C_Map.GetMapInfo and mapID and mapID > 0 then
        local ok, info = pcall(C_Map.GetMapInfo, mapID)
        if ok and info and info.name and info.name ~= "" then return info.name end
    end
    return english or "?"
end

local function Money(c)
    c = c or 0
    if c <= 0 then return T("FREE", "free") end
    if GetCoinTextureString then
        local ok, s = pcall(GetCoinTextureString, c)
        if ok and s then return s end
    end
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local t = {}
    if g > 0 then t[#t + 1] = g .. "g" end
    if s > 0 then t[#t + 1] = s .. "s" end
    if k > 0 then t[#t + 1] = k .. "c" end
    return table.concat(t, " ")
end

local function PlayerMap()
    if C_Map and C_Map.GetBestMapForUnit then
        local ok, m = pcall(C_Map.GetBestMapForUnit, "player")
        if ok then return m end
    end
end

-- Trainers to show for a list of npc ids: confirmed first, your zone first, then
-- the capital cities. Returns up to max entries { id, text, seen }.
local CAPITALS = { [1453] = true, [1455] = true, [1457] = true, [1454] = true, [1456] = true, [1458] = true }
-- Continent and world coordinates of a map point (to compare distances across zones)
local function WorldPos(map, x, y)
    if not (map and C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not ok or not cont or not pos then return end
    local px, py = pos.x, pos.y
    if pos.GetXY then px, py = pos:GetXY() end
    if type(px) ~= "number" then return end
    return cont, px, py
end

local function PlayerWorld()
    local map = PlayerMap()
    if not (map and C_Map and C_Map.GetPlayerMapPosition) then return end
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not ok or not pos or not pos.GetXY then return end
    local x, y = pos:GetXY()
    if type(x) ~= "number" then return end
    return WorldPos(map, x * 100, y * 100)
end

-- How far a trainer teaches. The data has no limit (0) for some, like Charles Worth in the Alterac
-- Mountains: then it follows from the highest recipe he teaches (28 Dec 2026, Andreas: sent to him at
-- tailoring 123, because only Georgio Bolero counted as a high trainer).
ns.trainerCaps = {}
function ns.TrainerCap(key, npc)
    local c = ns.trainerCaps[key]
    if not c then
        c = { data = {}, top = {} }
        for _, t in ipairs(ns.DB.ProfessionTrainers(key)) do c.data[t[1]] = t[2] end
        for _, r in ipairs(ns.DB.TrainerRecipes(key)) do
            for _, t in ipairs(ns.DB.Teachers(r.id)) do c.top[t[1]] = math.max(c.top[t[1]] or 0, r.skill or 0) end
        end
        ns.trainerCaps[key] = c
    end
    local cap = c.data[npc] or 0
    if cap > 0 then return cap end
    local top = c.top[npc] or 0
    return top > 225 and 300 or top > 150 and 225 or top
end

-- Some trainers send beginners away (24 Dec 2026, Andreas: Georgio Bolero, who teaches up to 225,
-- "You need more training" at skill 61; Sellandus, up to 150, taught the same recipes). Seen only
-- for the crafting main professions; mining, herbalism, skinning, cooking teach everybody.
-- Returns the skill from which this trainer probably takes you, 0 = everybody.
function ns.TrainerNeeds(key, id)
    local p = ns.Data.PROFS[key]
    if not p or p.gather or p.secondary then return 0 end
    local v = ns.DB.TrainerVisits()[id]
    if v and v.teach and next(v.teach) then return 0 end -- showed you the list
    local cap = ns.TrainerCap(key, id)
    return cap > 225 and 200 or cap > 150 and 125 or 0
end

-- Of the trainers the data names for a recipe, those who really teach it (25 Dec 2026, Andreas: sent to
-- Tel'Athir for Fire Oil at 130, but he ends at 50; Lilyssia beside him taught it). Out goes who
--   * showed you his list without this recipe,
--   * in a crafting main profession teaches no rank that reaches the skill of the recipe. True for all
--     twelve of these trainers Andreas visited; cooks teach recipes above their rank, so not for them.
-- If nobody is left, the list stays as it was.
function ns.WhoTeaches(key, spell, ids, learnAt)
    local p, visits, out = ns.Data.PROFS[key], ns.DB.TrainerVisits(), {}
    local craft = p and not p.gather and not p.secondary
    for _, sid in ipairs(ids) do
        local id = math.abs(sid)
        local v = visits[id]
        local ok = true
        if v and v.teach and v.teach[spell] then ok = true
        elseif v and v.teach and v.shown and v.shown[key] then ok = false
        elseif craft then
            local top = 0 -- the highest rank he teaches, 0 = not known
            for _, r in ipairs(ns.DB.ProfessionRanks(key)) do
                for _, t in ipairs(ns.RankTrainers[key] and ns.RankTrainers[key][r.name] or {}) do
                    if t == id then top = math.max(top, r.max or 0) end
                end
            end
            ok = top == 0 or (learnAt or 0) <= top
        end
        if ok then out[#out + 1] = sid end
    end
    return #out > 0 and out or ids
end

-- with key and skill: trainers who would send you away come last, with a note
-- with spell (28 Dec 2026, Andreas: sent to Georgio Bolero for the Azure Silk Hood, who had nothing for him):
-- a trainer who showed you this recipe beats one who did not, unless that one is 1000 yards nearer
-- (crafting main professions only, the others teach everybody)
local function PickTrainers(ids, max, key, skill, spell)
    local here = PlayerMap()
    -- nearest on your continent first (5 Dec 2026: a trainer you had visited in
    -- Darnassus beat the ones in Stormwind, and no arrow works across continents)
    local pc, px, py = PlayerWorld()
    local seenAt = ns.DB.TrainerVisits()
    local list, done = {}, {}
    for _, sid in ipairs(ids) do
        local id = math.abs(sid)
        local t = TD.trainers[id]
        local mine = seenAt[id]
        if (t or mine) and not done[id] then
            done[id] = true
            local mapID = (mine and mine.map) or (t and t[2]) or 0
            local seen = sid > 0 or mine ~= nil
            local x, y = (mine and mine.x) or (t and t[3]) or 0, (mine and mine.y) or (t and t[4]) or 0
            local score
            local tc, tx, ty = WorldPos(mapID, x, y)
            if pc and tc then
                if tc == pc then
                    score = math.sqrt((tx - px) ^ 2 + (ty - py) ^ 2) + (seen and 0 or 300)
                else
                    score = 1e6 + (seen and 0 or 1000) + (CAPITALS[mapID] and 0 or 100)
                end
            else
                -- no world coordinates: the old order (your zone, capitals, confirmed)
                score = 1e5 + (seen and 0 or 100) + (mapID == here and 0 or (CAPITALS[mapID] and 10 or 20))
            end
            local need = key and ns.TrainerNeeds(key, id) or 0
            local no = need > (skill or 0) and need > 0
            if no then score = score + 2e6 end
            local craft = spell and key and ns.Data.PROFS[key]
            if craft and not craft.gather and not craft.secondary and not (mine and mine.teach and mine.teach[spell]) then
                score = score + 1000
            end
            list[#list + 1] = { id = id, score = score, seen = seen,
                way = { map = mapID, x = x, y = y, name = (mine and mine.name) or (t and t[1]) or ("NPC " .. id) },
                text = ((mine and mine.name) or (t and t[1]) or ("NPC " .. id)) .. ", "
                    .. ZoneName(mapID, t and t[7]) .. string.format(" (%.0f, %.0f)", x, y)
                    .. (no and (" |cffff8040" .. T("TRAINER_FROM", "(only from skill %d)"):format(need) .. "|r") or "")
                    .. (seen and "" or (" |cff999999" .. T("NOT_CONFIRMED_SHORT", "(not confirmed)") .. "|r")) }
        end
    end
    table.sort(list, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        return a.text < b.text
    end)
    local out = {}
    for i = 1, math.min(max, #list) do out[i] = list[i] end
    return out, #list
end

local function Known(key, spell)
    if IsPlayerSpell then
        local ok, k = pcall(IsPlayerSpell, spell)
        if ok and k then return true end
    end
    local rec = char.recipes[key]
    if rec then
        for _, r in ipairs(rec.list) do if r.recipeID == spell then return true end end
    end
    return false
end

local function RecipeName(r)
    local n = SpellName(r[1])
    return (n and n ~= "") and n or r[9]
end

------------------------------------------------------------
-- 0.6.0: skill bar, source chips, faction icon (data: NexusDB)
------------------------------------------------------------
local RDP = ns.RecipeData and ns.RecipeData.profs or {}
local RDN = ns.RecipeData and ns.RecipeData.npcs or {}

-- items a recipe I can still learn makes: itemID -> { key, spell } (built once, data is fixed)
local learnMap
-- numbers for the overview: recipes known, possible now from the bags, trainer recipes to learn now
local function OvStats(key, pr)
    local st = { known = 0, make = 0, learn = 0 }
    local rec = char.recipes[key]
    for _, r in ipairs(rec and rec.list or {}) do
        st.known = st.known + 1
        if r.kind ~= "trivial" and Craftable(r) > 0 then st.make = st.make + 1 end
    end
    local data = TD and TD.profs[key]
    local fac = Faction()
    for _, r in ipairs(data and data.recipes or {}) do
        if r[2] <= (pr.rank or 0) and #(fac == "H" and r[8] or r[7]) > 0 and not Known(key, r[1]) then
            st.learn = st.learn + 1
        end
    end
    return st
end

function ns.LearnableFor(id)
    if not learnMap then
        learnMap = {}
        for key, list in pairs(RDP) do
            for spell, e in pairs(list) do
                local pid = e[2]
                if pid and pid > 0 then
                    learnMap[pid] = learnMap[pid] or {}
                    learnMap[pid][#learnMap[pid] + 1] = { key = key, spell = spell }
                end
            end
        end
    end
    for _, c in ipairs(learnMap[id] or {}) do
        if char.profs[c.key] and not Known(c.key, c.spell) then return c end
    end
end

local RDC = ns.RecipeData and ns.RecipeData.creatures or {}
local CONT_MAP = { [0] = 1415, [1] = 1414 } -- Eastern Kingdoms, Kalimdor

local function DataFor(key, spell)
    local p = RDP[key]
    return p and p[spell]
end

-- skill bar for an entry: { orange, yellow, green, grey, current skill }
local function BarFor(e, rank)
    if e and e[5] and e[6] and e[7] and e[8] then return { e[5], e[6], e[7], e[8], rank or 0 } end
end

-- waypoint of a vendor (zone coordinates) or a creature (world coordinates, Classic positions)
local function VendorWay(id)
    local n = RDN[id]
    if not n or not n[2] or n[2] == 0 then return nil end
    return { map = n[2], x = n[3], y = n[4], name = n[1] }
end
local function CreatureWay(id)
    local c = RDC[id]
    if not c or c[2] < 0 or not (C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
    local ok, map, pos = pcall(C_Map.GetMapPosFromWorldPos, c[2], CreateVector2D(c[3], c[4]))
    if not ok or not map or not pos then
        ok, map, pos = pcall(C_Map.GetMapPosFromWorldPos, c[2], CreateVector2D(c[3], c[4]), CONT_MAP[c[2]])
    end
    if not ok or not map or not pos then return nil end
    local x, y = pos.x, pos.y
    if pos.GetXY then x, y = pos:GetXY() end
    if type(x) ~= "number" then return nil end
    return { map = map, x = x * 100, y = y * 100, name = c[1] }
end
-- distance score of a waypoint from the player (same continent first)
local function WayScore(w)
    if not w then return 1e9 end
    local pc, px, py = PlayerWorld()
    local tc, tx, ty = WorldPos(w.map, w.x, w.y)
    if pc and tc then
        if tc == pc then return math.sqrt((tx - px) ^ 2 + (ty - py) ^ 2) end
        return 1e6
    end
    return 1e7
end

local function Chance(v)
    if not v or v < 0 then return T("SRC_CHANCE_UNKNOWN", "chance unknown") end
    local t = v >= 1 and string.format("%.0f", v) or (v >= 0.1 and string.format("%.1f", v) or string.format("%.2f", v))
    return t .. "%"
end

-- Chips for a recipe from the data: vendor, drop (creatures, world drop, chests), quest.
-- Returns chips, sides (set of factions that can get it) and whether my faction can get it.
local function DataChips(e, fac, icon, pname)
    local chips, sides, mine = {}, {}, false
    -- vendors
    local v = e[15]
    if v then
        local lines, best, bestScore = { { T("SRC_VENDORS", "Sold by:"), 1, 0.82, 0 } }, nil, nil
        for i = 1, #v, 4 do
            local n = RDN[v[i]]
            local side = n and n[5] or "B"
            sides[side] = true
            if side == fac or side == "B" then
                mine = true
                local w = VendorWay(v[i])
                local txt = "  " .. (n and n[1] or ("NPC " .. v[i])) .. ", " .. ZoneName(n and n[2], n and n[7])
                    .. (n and string.format(" (%.0f, %.0f)", n[3], n[4]) or "") .. "  " .. Money(v[i + 1])
                if v[i + 2] > 0 then txt = txt .. "  |cffff8040" .. T("SRC_LIMITED", "limited stock") .. "|r" end
                if v[i + 3] == 0 then txt = txt .. "  |cff999999" .. T("SRC_UNCONF", "not seen in Forever yet") .. "|r" end
                lines[#lines + 1] = { txt, 0.85, 0.85, 0.85 }
                local sc = WayScore(w) + (v[i + 3] == 0 and 300 or 0)
                if w and (not bestScore or sc < bestScore) then best, bestScore = w, sc end
            end
        end
        if #lines > 1 then
            if best then best.prof = pname; best.icon = icon; best.title = T("CHIP_VENDOR", "Vendor") end
            chips[#chips + 1] = { kind = "V", label = T("CHIP_VENDOR", "Vendor") .. (best and (": " .. ZoneName(best.map)) or ""), lines = lines, way = best }
        end
    end
    -- drops: creatures, world drop, chests
    local d, world, objs = e[16], e[17], e[18]
    if d or world then
        sides.B = true; mine = true
        local lines, best, bestScore = { { T("SRC_DROPS", "Dropped by:"), 1, 0.82, 0 } }, nil, nil
        if d then
            for i = 1, #d, 2 do
                local c = RDC[d[i]]
                local w = CreatureWay(d[i])
                local lv = c and c[5] and c[5] > 0 and (c[5] == c[6] and tostring(c[5]) or (c[5] .. "-" .. c[6])) or nil
                lines[#lines + 1] = { "  " .. (c and c[1] or ("NPC " .. d[i])) .. (lv and ("  " .. T("SRC_LEVEL", "level %s"):format(lv)) or "")
                    .. "  " .. Chance(d[i + 1]) .. (w and ("  " .. ZoneName(w.map)) or ("  |cff999999" .. T("SRC_NOPOS", "no position known") .. "|r")),
                    0.85, 0.85, 0.85 }
                local sc = w and (WayScore(w) - (d[i + 1] or 0) * 50) or nil
                if w and (not bestScore or sc < bestScore) then best, bestScore = w, sc end
            end
        end
        if world then
            lines[#lines + 1] = { "  " .. T("SRC_WORLD", "World drop: creatures of level %d to %d"):format(world[1], world[2]), 0.85, 0.85, 0.85 }
        end
        if best then best.prof = pname; best.icon = icon; best.title = T("CHIP_DROP", "Drop") end
        chips[#chips + 1] = { kind = "D", label = T("CHIP_DROP", "Drop") .. (best and (": " .. ZoneName(best.map)) or (world and (" " .. world[1] .. "-" .. world[2]) or "")), lines = lines, way = best }
    end
    if objs then
        sides.B = true; mine = true
        local lines = { { T("SRC_OBJECTS", "Found in:"), 1, 0.82, 0 } }
        for _, o in ipairs(objs) do lines[#lines + 1] = { "  " .. o, 0.85, 0.85, 0.85 } end
        chips[#chips + 1] = { kind = "O", label = T("CHIP_OBJECT", "Chest"), lines = lines }
    end
    -- quests
    local q = e[19]
    if q then
        local lines = { { T("SRC_QUESTS", "Quest reward:"), 1, 0.82, 0 } }
        for i = 1, #q, 3 do
            sides[q[i + 2]] = true
            if q[i + 2] == fac or q[i + 2] == "B" then
                mine = true
                lines[#lines + 1] = { "  " .. q[i + 1], 0.85, 0.85, 0.85 }
            end
        end
        if #lines > 1 then chips[#chips + 1] = { kind = "Q", label = T("CHIP_QUEST", "Quest"), lines = lines } end
    end
    return chips, sides, mine
end

-- name of a reputation (Forever only has the newer call; before, "#529" was shown)
function ns.FactionName(id)
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local ok, d = pcall(C_Reputation.GetFactionDataByID, id)
        if ok and d and d.name and d.name ~= "" then return d.name end
    end
    if GetFactionInfoByID then
        local ok, n = pcall(GetFactionInfoByID, id)
        if ok and type(n) == "string" then return n end
    end
end

-- lines about the recipe item: binding, reputation, new in Forever
local function DataNotes(e, lines)
    if e[13] == 1 then lines[#lines + 1] = { T("SRC_BIND_BOP", "Recipe binds when picked up."), 1, 0.5, 0.25, true }
    elseif e[13] == 2 or e[13] == 0 then lines[#lines + 1] = { T("SRC_BIND_BOE", "Recipe is tradeable: also at the auction house."), 0.5, 0.75, 1, true } end
    if e[20] then
        local fname = ns.FactionName(e[20])
        local rr = e[21] and ns.L and ns.L.REP_RANK and ns.L.REP_RANK[e[21]]
        lines[#lines + 1] = { T("SRC_REP", "Needs reputation: %s"):format((fname or ("#" .. e[20])) .. (rr and (" " .. rr) or "")), 1, 0.5, 0.25, true }
    end
    -- quest to finish before you can buy the recipe (19 Dec 2026)
    if e[24] then
        lines[#lines + 1] = { T("SRC_NEEDQUEST", "Needs the completed quest: %s"):format(ns.QuestTitle(e[24][1], e[24][2])), 1, 0.5, 0.25, true }
    end
    if e[22] then lines[#lines + 1] = { T("NEW_IN_FOREVER", "new in Forever"), 0.56, 0.75, 0.35 } end
end

-- one faction only: icon at the end of the chips
local function OnlySide(sides)
    if sides.B then return nil end
    if sides.A and not sides.H then return "A" end
    if sides.H and not sides.A then return "H" end
end

-- why it is good for you (+), from Rate.lua
local function RateLines(link, lines)
    local state = "unknown"
    if link and ns.Rate then
        local ok, rate = pcall(ns.Rate, link)
        if ok and rate then
                state = rate.state or state
            if rate.lines and #rate.lines > 0 then
                lines[#lines + 1] = { " ", 1, 1, 1 }
                for _, l in ipairs(rate.lines) do lines[#lines + 1] = l end
            end
        end
    end
    return state
end

local function SkillupLine(e)
    if not (e and e[5] and e[6] and e[7] and e[8]) then return nil end -- not every recipe has all four
    return { left = T("SKILLUP", "Skill-up"), right = string.format("|cffff8040%d|r  |cffffff00%d|r  |cff40ff40%d|r  |cff999999%d|r", e[5], e[6], e[7], e[8]) }
end

local function RecipeEntry(key, r, pname, rank, max, fac)
    local name = RecipeName(r)
    local skill, cost, seenIds = ns.SeenAtTrainers(r[1])
    local learnAt = skill or r[2]
    local ids = {}
    for _, id in ipairs(seenIds) do ids[#ids + 1] = id end
    for _, id in ipairs(fac == "H" and r[8] or r[7]) do ids[#ids + 1] = id end
    local data = DataFor(key, r[1])
    local lines = {}
    local est = not skill and r[10] == 1
    lines[#lines + 1] = { left = T("LEARN_AT", "Learn at skill"),
        right = est and T("LEARN_ABOUT", "about %d"):format(learnAt) or (skill and T("LEARN_SEEN", "%d (seen at a trainer)"):format(learnAt) or tostring(learnAt)) }
    lines[#lines + 1] = { left = T("LEARN_COST", "Cost"), right = Money(cost or r[3]) }
    local su = SkillupLine(data)
    if not su and r[5] and r[6] then su = { left = T("SKILLUP", "Skill-up"), right = string.format("|cffffff00%d|r  |cff999999%d|r", r[5], r[6]) } end
    if su then lines[#lines + 1] = su end
    if est then lines[#lines + 1] = { T("LEARN_EST", "Estimated."), 0.6, 0.6, 0.6, true } end
    if learnAt > max then lines[#lines + 1] = { T("LEARN_NEXTRANK", "Needs the next rank first (your cap is %d)."):format(max), 1, 0.5, 0.25 } end
    local icon = ProfIcon(key)
    -- trainer chip
    local chips = {}
    local pick, total = PickTrainers(ns.WhoTeaches(key, r[1], ids, learnAt), 4, key, math.max(rank, learnAt), r[1])
    if #pick > 0 then
        local tl = { { T("TRAINERS", "Trainers:"), 1, 0.82, 0 } }
        for _, p in ipairs(pick) do tl[#tl + 1] = { "  " .. p.text, 0.85, 0.85, 0.85 } end
        if total > #pick then tl[#tl + 1] = { "  " .. T("MORE", "and %d more"):format(total - #pick), 0.6, 0.6, 0.6 } end
        pick[1].way.prof = pname; pick[1].way.icon = icon
        chips[1] = { kind = "T", label = T("CHIP_TRAINER", "Trainer") .. ": " .. ZoneName(pick[1].way.map), lines = tl, way = pick[1].way,
            who = T("CHIP_TRAINER", "Trainer") .. ": " .. (pick[1].way.name or "?") .. ", " .. ZoneName(pick[1].way.map) }
    end
    local sides = { [fac] = true }
    local mine = #pick > 0
    if data then
        local more, s2, m2 = DataChips(data, fac, icon, pname)
        for _, c in ipairs(more) do chips[#chips + 1] = c end
        for k in pairs(s2) do sides[k] = true end
        mine = mine or m2
        DataNotes(data, lines)
    end
    if #chips == 0 then lines[#lines + 1] = { T("NO_TRAINER", "No trainer known for your faction."), 1, 0.3, 0.3 } end
    for _, c in ipairs(chips) do c.key, c.spell = key, r[1] end
    local link = r[4] > 0 and ("item:" .. r[4]) or nil
    local state = RateLines(link, lines)
    local color = learnAt <= rank and "40ff40" or (learnAt <= max and "ffd100" or "ff8040")
    local mark = state == "up" and " |cff40ff40+|r" or ""
    return {
        text = "   " .. name .. mark,
        name = name, link = link, count = (est and "~" or "") .. learnAt, sortSkill = learnAt, countColor = color,
        rate = { lines = lines }, learn = true, profName = pname,
        way = chips[1] and chips[1].way or nil,
        bar = BarFor(data, rank), chips = chips, side = OnlySide(sides),
    }, mine or (fac == "H" and #r[8] or #r[7]) > 0 or #seenIds > 0
end

-- recipes from vendors, drops and quests (not taught by trainers)
local function DataEntry(key, spell, e, pname, rank, max, fac)
    local name = SpellName(spell) or e[1]
    local learnAt = e[9] or 1
    local icon = ProfIcon(key)
    local chips, sides, mine = DataChips(e, fac, icon, pname)
    -- taught by a trainer, but not in the trainer data (Forever's camping recipes of
    -- gathering professions, 8 Dec 2026): a trainer chip with this profession's trainers
    if (e[14] or ""):find("T", 1, true) and TD and TD.profs[key] then
        local ids = {}
        for _, t in ipairs(TD.profs[key].trainers or {}) do
            local info = TD.trainers[t[1]]
            if info and (info[5] == fac or info[5] == "B") then ids[#ids + 1] = info[6] and t[1] or -t[1] end
        end
        local pick, total = PickTrainers(ns.WhoTeaches(key, spell, ids, learnAt), 4, key, math.max(rank or 0, learnAt), spell)
        if #pick > 0 then
            local tl = { { T("TRAINERS", "Trainers:"), 1, 0.82, 0 } }
            for _, p in ipairs(pick) do tl[#tl + 1] = { "  " .. p.text, 0.85, 0.85, 0.85 } end
            if total > #pick then tl[#tl + 1] = { "  " .. T("MORE", "and %d more"):format(total - #pick), 0.6, 0.6, 0.6 } end
            pick[1].way.prof = pname; pick[1].way.icon = icon
            table.insert(chips, 1, { kind = "T", label = T("CHIP_TRAINER", "Trainer") .. ": " .. ZoneName(pick[1].way.map), lines = tl, way = pick[1].way })
            mine = true
        end
    end
    if not mine or #chips == 0 then return nil end
    local lines = {
        { left = T("LEARN_AT", "Learn at skill"), right = tostring(learnAt) },
    }
    local su = SkillupLine(e)
    if su then lines[#lines + 1] = su end
    if learnAt > max then lines[#lines + 1] = { T("LEARN_NEXTRANK", "Needs the next rank first (your cap is %d)."):format(max), 1, 0.5, 0.25 } end
    DataNotes(e, lines)
    local link = (e[2] and e[2] > 0) and ("item:" .. e[2]) or nil
    local state = RateLines(link, lines)
    local color = learnAt <= rank and "40ff40" or (learnAt <= max and "ffd100" or "ff8040")
    local mark = state == "up" and " |cff40ff40+|r" or ""
    local firstWay
    for _, c in ipairs(chips) do
        c.key, c.spell = key, spell
        if c.way and not firstWay then firstWay = c.way end
    end
    return {
        text = "   " .. name .. mark,
        name = name, link = link, count = learnAt, sortSkill = learnAt, countColor = color,
        rate = { lines = lines }, learn = true, profName = pname, way = firstWay,
        bar = BarFor(e, rank), chips = chips, side = OnlySide(sides),
    }
end

local function RankLines(lines, key, pr)
    local data = TD.profs[key]
    if not data then return end
    local nextRank
    for _, rk in ipairs(data.ranks) do
        if rk[2] > (pr.max or 0) then nextRank = rk; break end
    end
    if not nextRank or nextRank[1] == "Apprentice" then return end
    local req = RANK_REQ[nextRank[1]]
    if not req then return end
    local gather = D.PROFS[key] and D.PROFS[key].gather
    local needLevel = gather and req[3] or req[2]
    local level = UnitLevel("player") or 1
    local okSkill, okLevel = pr.rank >= req[1], level >= needLevel
    local head = T("RANK_NEXT", "Next rank: %s (cap %d)"):format((ns.L and ns.L.RANKS and ns.L.RANKS[nextRank[1]]) or nextRank[1], nextRank[2])
    lines[#lines + 1] = (okSkill and okLevel) and ("|cff40ff40" .. head .. T("RANK_READY", ", ready to train") .. "|r") or (GOLD .. head .. "|r")
    local okT = " |cff40ff40" .. T("OK", "ok") .. "|r"
    lines[#lines + 1] = "   " .. T("RANK_NEEDS", "Needs skill %d"):format(req[1]) .. (okSkill and okT or (" " .. T("RANK_YOU", "(you: %d)"):format(pr.rank)))
        .. (needLevel > 0 and (", " .. T("RANK_LEVEL", "level %d"):format(needLevel) .. (okLevel and okT or (" " .. T("RANK_YOU", "(you: %d)"):format(level)))) or "")
    if RANK_SPECIAL[key] and nextRank[1] ~= "Journeyman" then
        lines[#lines + 1] = "   " .. GREY .. (nextRank[1] == "Expert" and T("RANK_BOOK", "Expert comes from a book, not a trainer.")
            or T("RANK_QUEST", "Artisan comes from a quest, not a trainer.")) .. "|r"
        return
    end
    -- trainers who teach this rank (Classic bands: up to 75 / 150 / 225 skill)
    local band = nextRank[2] - 75
    local fac = Faction()
    -- 14 Dec 2026 (Andreas): trainers whose highest recipe is unknown (0, often new Forever
    -- trainers that only teach Apprentice) come only when no known trainer teaches the rank
    local ids, unknown = {}, {}
    for _, t in ipairs(data.trainers) do
        local info = TD.trainers[t[1]]
        if info and (info[5] == fac or info[5] == "B") then
            local id = info[6] and t[1] or -t[1]
            if t[2] and t[2] >= band and t[2] > 0 then ids[#ids + 1] = id
            elseif not t[2] or t[2] == 0 then unknown[#unknown + 1] = id end
        end
    end
    if #ids == 0 then ids = unknown end
    -- 14 Dec 2026 (Andreas): better, the trainers ForeverDB lists for this rank (RankData.lua):
    -- Tel'Athir teaches recipes up to 140 but only Apprentice, Lilyssia Nightbreeze teaches Journeyman
    local rt = ns.RankTrainers and ns.RankTrainers[key] and ns.RankTrainers[key][nextRank[1]]
    if rt and #rt > 0 then
        local mine = {}
        for _, id in ipairs(rt) do
            local info = TD.trainers[id]
            if info and (info[5] == fac or info[5] == "B") then mine[#mine + 1] = info[6] and id or -id end
        end
        if #mine > 0 then ids = mine end
    end
    local pick = PickTrainers(ids, 3, key, pr.rank or 0)
    for _, p in ipairs(pick) do
        p.way.prof = pr.name or key
        p.way.icon = ProfIcon(key)
        -- clickable: arrow to this trainer (0.4.1)
        lines[#lines + 1] = {
            text = "   " .. GREY .. p.text .. "|r", count = "", name = p.way.name, way = p.way,
            rate = { lines = { { T("CLICK_ARROW_TRAINER", "Click: arrow to this trainer. Right-click: remove it."), 0.5, 0.75, 1 } } },
        }
    end
end

-- can my faction get this recipe at all (vendor of my side or neutral, a drop, a quest of my side)?
local function MineCheap(e, fac)
    if e[16] or e[17] or e[18] then return true end
    local v = e[15]
    if v then
        for i = 1, #v, 4 do
            local n = RDN[v[i]]
            local side = n and n[5] or "B"
            if side == fac or side == "B" then return true end
        end
    end
    local q = e[19]
    if q then
        for i = 1, #q, 3 do if q[i + 2] == fac or q[i + 2] == "B" then return true end end
    end
    return false
end

-- What this character can learn next in one profession (the overview's second page), by skill:
-- list = trainer recipes, count = how many more come from vendors, drops and quests, more = those
-- (only with withMore, because there are many)
local function LearnFor(key, withMore)
    local pr, data = char and char.profs[key], TD and TD.profs[key]
    if not pr then return {}, 0 end
    local fac, pname, rank, max = Faction(), pr.name or key, pr.rank or 0, pr.max or 0
    local function BySkill(list)
        table.sort(list, function(a, b)
            if a.sortSkill ~= b.sortSkill then return a.sortSkill < b.sortSkill end
            return a.name < b.name
        end)
        return list
    end
    local list, fromTrainer = {}, {}
    for _, r in ipairs(data and data.recipes or {}) do
        fromTrainer[r[1]] = true
        if r[2] <= rank + Soon() and not Known(key, r[1]) then
            local e, forMe = RecipeEntry(key, r, pname, rank, max, fac)
            if forMe then list[#list + 1] = e end
        end
    end
    -- only what still gives skill points well (yellow or better): otherwise every old drop recipe
    -- below your skill would be listed. Trainer recipes come from the trainer data; only where it
    -- has none (gathering professions with Forever's own recipes) they are listed here.
    local count, more = 0, {}
    local noTrainerList = not (data and data.recipes and #data.recipes > 0)
    for spell, e in pairs(RDP[key] or {}) do
        if not fromTrainer[spell] and (e[9] or 1) <= rank + Soon() and (noTrainerList or not e[6] or e[6] > rank)
            and not e[14]:find("A", 1, true) and (noTrainerList or not e[14]:find("T", 1, true))
            and MineCheap(e, fac) and not Known(key, spell) then
            count = count + 1
            if withMore then more[#more + 1] = DataEntry(key, spell, e, pname, rank, max, fac) end
        end
    end
    return BySkill(list), count, withMore and BySkill(more) or nil
end

------------------------------------------------------------
-- Gold: which recipe earns the most at the auction house (6 Dec 2026, Andreas).
-- Prices from Fieldkit's own scan or Auctionator (Prices.lua).
-- Profit = AH price of the product (minus the 5 % AH cut) minus what you have to buy:
-- materials you gather yourself cost nothing, vendor materials cost the vendor price,
-- everything else its AH price. For comparison also the profit if every material
-- were bought at the AH (is crafting worth more than selling the raw materials?).
------------------------------------------------------------
local AH_CUT = 0.95
local OLD_DAYS = 3

-- 0.6.0: prices from Fieldkit's own scan or Auctionator (Prices.lua, setting "price source")
local function AuctionPrice(id)
    if not (ns.Prices and id) then return nil end
    local p = ns.Prices.Get(id)
    return p
end

local function AuctionAge(id)
    if not (ns.Prices and id) then return nil end
    local _, age = ns.Prices.Get(id)
    return age
end
-- "Price: 4 days old, from 05/12/26 14:05" (11 Dec 2026, Andreas: always with the time stamp)
local function PriceAge(id, age)
    local w = id and ns.Prices and ns.Prices.When and ns.Prices.When(id)
    if w then return T("PRICE_HEAD", "Price:") .. " " .. w end
    return (((ns.L and ns.L.GOLD_AGE) or "Price: %d days old"):format(age or 0))
end
local function PricesAvailable() return ns.Prices and ns.Prices.Available() end

local function VendorPrice(id)
    local seen = ns.DB.VendorPrices()[id]
    if seen and seen > 0 then return seen end
    -- 14 Dec 2026: vendor prices from ForeverDB (Vendors.lua)
    local vd = ns.Vendors and ns.Vendors.Price and ns.Vendors.Price(id)
    if vd and vd > 0 then return vd end
    local A = Auctionator and Auctionator.API and Auctionator.API.v1
    if A and A.GetVendorPriceByItemID then
        local ok, p = pcall(A.GetVendorPriceByItemID, "Fieldkit", id)
        if ok and type(p) == "number" and p > 0 then return p end
    end
end

local function Yield(r)
    local T = C_TradeSkillUI
    if r.recipeID and T and T.GetRecipeSchematic then
        local ok, sch = pcall(T.GetRecipeSchematic, r.recipeID, false)
        if ok and sch and type(sch.quantityMin) == "number" and sch.quantityMin > 0 then
            return (sch.quantityMin + (sch.quantityMax or sch.quantityMin)) / 2
        end
    end
    return 1
end

local function GoldMoney(c)
    local neg = c < 0
    c = math.floor(math.abs(c) + 0.5)
    local g, sv, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local t
    if g > 0 then t = g .. "g " .. sv .. "s"
    elseif sv > 0 then t = sv .. "s " .. k .. "c"
    else t = k .. "c" end
    return (neg and "-" or "+") .. t
end

-- Stack size of an item (7 Dec 2026: leather, cloth, herbs, ore are sold in stacks of 20)
local function StackSize(id)
    local n
    if C_Item and C_Item.GetItemMaxStackSizeByID then
        local ok, v = pcall(C_Item.GetItemMaxStackSizeByID, id); if ok then n = v end
    end
    if not n and GetItemInfo then n = select(8, GetItemInfo(id)) end
    return n or 20
end
-- Profit of one recipe at the auction house (shared by the Gold tab and the box at the
-- profession window, 7 Dec 2026). r = { link, reagents = { { ids, need, name } }, recipeID }
-- texts: also the lines for the tooltip of the box (tip); the workbench does not need them
function CalcProfit(r, texts)
    local L = ns.L or {}
    local Source = ns.Gather and ns.Gather.Source
    local pid = LinkID(r.link)
    local sell = pid and AuctionPrice(pid)
    if not (sell and r.reagents and #r.reagents > 0) then return nil end
    local yield = Yield(r)
    local income = sell * yield * AH_CUT
    local cost, costAH, unknown = 0, 0, false
    local tip = texts and {}
    for _, rg in ipairs(r.reagents) do
        local id = rg.ids and rg.ids[1]
        local ah = id and AuctionPrice(id)
        local vend = id and VendorPrice(id)
        local kind = (Source and id) and Source(id) or "ah"
        local each, label
        if kind == "gather" then
            each, label = 0, L.GOLD_OWN or "own"
        elseif kind == "vendor" and vend then
            each, label = vend, L.GOLD_VENDOR or "vendor"
        else
            each, label = ah or vend, ah and "AH" or (L.GOLD_VENDOR or "vendor")
        end
        if not each then unknown = true; each = 0 end
        local market = math.min(ah or math.huge, vend or math.huge)
        if market == math.huge then market = each end
        cost = cost + each * rg.need
        costAH = costAH + market * rg.need
        if texts then
            local name = (id and ItemName(id)) or rg.name or "?"
            tip[#tip + 1] = { string.format("  %dx %s: %s (%s)%s", rg.need, name,
                each > 0 and GoldMoney(each * rg.need):sub(2) or (L.GOLD_FREE or "free"), label,
                kind == "gather" and ah and ("  |cff999999AH " .. GoldMoney(ah * rg.need):sub(2) .. "|r") or ""), 1, 1, 1 }
        end
    end
    return { r = r, pid = pid, sell = sell, yield = yield, income = income,
        profit = income - cost, profitAH = income - costAH, cost = cost, unknown = unknown,
        tip = tip or nil, age = AuctionAge(pid) }
end

-- Chance for a skill point from one craft at this skill (Classic rule): orange always,
-- yellow to grey falls off evenly, grey never. Without data the colour of the scan decides.
local KIND_CHANCE = { optimal = 1, medium = 0.75, easy = 0.25, trivial = 0 }
local function SkillChance(d, rank, kind)
    if d and d[6] and d[8] then
        local y, g = d[6], d[8]
        if rank < y then return 1 end
        if rank >= g then return 0 end
        return (g - rank) / math.max(1, g - y)
    end
    return KIND_CHANCE[kind] or 0
end

-- helpers for Sources.lua (10 Dec 2026: list windows behind the source chips).
-- One table, no new locals: the main chunk is close to Lua's 200-local limit.
ns.Src = {
    PickTrainers = PickTrainers, ZoneName = ZoneName, Money = Money, SetWaypoint = SetWaypoint,
    ClearWaypoint = ClearWaypoint, Known = Known, RecipeName = RecipeName,
    ProfIcon = ProfIcon, Faction = Faction, VendorWay = VendorWay, CreatureWay = CreatureWay,
    WayScore = WayScore, Chance = Chance, SpellName = SpellName, Print = Print,
    Char = function() return char end,
    -- skill a trainer really showed for this recipe, if any
    SeenSkill = function(spell) return (ns.SeenAtTrainers(spell)) end,
    -- 11 Dec 2026: what the old "Useful" tab had, for the new list
    TrackRecipe = TrackRecipe,
    TrackedSet = TrackedSet,
    IsPinned = function(key, name) return char and IsPinned(key, name) or false end,
    RatedList = function(key) return char and RatedList(key) end,
    MyProducts = function() return char and MyProducts() or {} end,
    LinkID = LinkID,
}

-- What the materials still missing for one craft cost, at vendor or AH price (what is in the bags is
-- free), and whether a price is unknown
local function SkillBuy(r)
    local cost, unknown = 0, false
    for _, rg in ipairs(r.reagents or {}) do
        local id = rg.ids and rg.ids[1]
        if id then
            local have = BagCount(id)
            local missing = math.max(0, rg.need - have)
            local vend = VendorPrice(id)
            local ah = AuctionPrice(id)
            local each
            if ns.VENDOR and ns.VENDOR[id] and vend then each = vend else each = ah or vend end
            if missing > 0 then
                if each then cost = cost + each * missing else unknown = true end
            end
        end
    end
    return cost, unknown
end

local box
local function Coins(c)
    c = math.floor(math.abs(c or 0) + 0.5)
    if GetCoinTextureString then
        local ok, t = pcall(GetCoinTextureString, c)
        if ok and t then return t end
    end
    return GoldMoney(c):sub(2)
end

-- Fieldkit block on the recipe page (11 Dec 2026, Andreas): replaces the drawer under the
-- window. It sits inside Blizzard's recipe page, between the materials (at most four rows of
-- two) and the bottom area ("Track recipe", amount, Create), which stays untouched.
-- Profit, sells for, materials, stack, cost bar, the recipe's skill bar and the skill row.
local BOX_H = 132
local SKILL_COLORS = { { 1, 0.5, 0.25 }, { 1, 1, 0 }, { 0.25, 0.75, 0.25 }, { 0.5, 0.5, 0.5 } }
local function MakeBox()
    if box then return box end
    local PF = _G.ProfessionsFrame
    local form = PF and PF.CraftingPage and PF.CraftingPage.SchematicForm
    if not form then return nil end
    box = CreateFrame("Frame", "FieldkitProfitBox", form)
    box:SetHeight(BOX_H)
    box:SetPoint("LEFT", form, "LEFT", 22, 0)
    box:SetPoint("RIGHT", form, "RIGHT", -22, 0)
    -- a few pixels above "Track recipe" (Blizzard's checkbox), so the block gets all the room
    -- above it (11 Dec 2026, Andreas). The checkbox is found by name, else among the
    -- check buttons of the page by its label, else a fixed distance from the bottom.
    local track = form.TrackRecipeCheckbox or form.TrackRecipeCheckBox or form.TrackRecipeButton
    if not track and form.GetChildren then
        local want = { (TRACK_RECIPE or ""):lower(), "rezept listen", "track recipe" }
        for _, c in ipairs({ form:GetChildren() }) do
            if c.GetObjectType and c:GetObjectType() == "CheckButton" then
                local fs = c.Text or c.text or (c.GetFontString and c:GetFontString())
                local t = fs and fs.GetText and fs:GetText()
                t = type(t) == "string" and t:lower() or ""
                for _, w in ipairs(want) do
                    if w ~= "" and t:find(w, 1, true) then track = c; break end
                end
                if track then break end
            end
        end
    end
    if track then
        box:SetPoint("BOTTOM", track, "TOP", 0, 2)
    else
        box:SetPoint("BOTTOM", form, "BOTTOM", 0, 40)
    end
    box:SetFrameLevel(form:GetFrameLevel() + 10)
    -- quiet panel that belongs to the page: dark, thin gold line on top
    local bg = box:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.38)
    local line = box:CreateTexture(nil, "BORDER")
    line:SetPoint("TOPLEFT"); line:SetPoint("TOPRIGHT"); line:SetHeight(1)
    line:SetColorTexture(1, 0.82, 0, 0.45)
    -- row 1: "Fieldkit" left, profit big on the right
    box.head = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    box.head:SetPoint("TOPLEFT", 10, -8)
    box.head:SetText("|cff8fbf5aFieldkit|r")
    box.profit = box:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    box.profit:SetPoint("TOPRIGHT", -10, -8)
    box.profitLabel = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    box.profitLabel:SetPoint("RIGHT", box.profit, "LEFT", -8, 0)
    -- row 2: sells, materials, stack
    box.info = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.info:SetPoint("TOPLEFT", 10, -32)
    box.info:SetPoint("RIGHT", box, "RIGHT", -10, 0)
    box.info:SetJustifyH("LEFT")
    box.info:SetWordWrap(false)
    -- cost bar: full width = what you get back (green), red part = what the materials cost
    box.bar = box:CreateTexture(nil, "ARTWORK")
    box.bar:SetPoint("TOPLEFT", 10, -50)
    box.bar:SetPoint("RIGHT", box, "RIGHT", -10, 0)
    box.bar:SetHeight(6)
    box.barCost = box:CreateTexture(nil, "OVERLAY")
    box.barCost:SetPoint("BOTTOMLEFT", box.bar, "BOTTOMLEFT", 0, 0)
    box.barCost:SetHeight(6)
    -- the recipe's skill bar: orange, yellow, green, grey; white line = your skill
    box.skLabel = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    box.skLabel:SetPoint("TOPLEFT", 10, -66)
    box.sk = CreateFrame("Frame", nil, box)
    box.sk:SetPoint("TOPLEFT", 10, -82)
    box.sk:SetPoint("RIGHT", box, "RIGHT", -10, 0)
    box.sk:SetHeight(8)
    local skBg = box.sk:CreateTexture(nil, "BACKGROUND")
    skBg:SetPoint("TOPLEFT", -1, 1); skBg:SetPoint("BOTTOMRIGHT", 1, -1)
    skBg:SetColorTexture(0, 0, 0, 0.8)
    box.sk.seg, box.sk.num = {}, {}
    for i = 1, 4 do
        local t = box.sk:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(SKILL_COLORS[i][1], SKILL_COLORS[i][2], SKILL_COLORS[i][3], 0.9)
        t:SetHeight(8)
        box.sk.seg[i] = t
        local n = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        n:SetTextColor(SKILL_COLORS[i][1], SKILL_COLORS[i][2], SKILL_COLORS[i][3])
        box.sk.num[i] = n
    end
    box.sk.mark = box.sk:CreateTexture(nil, "OVERLAY")
    box.sk.mark:SetColorTexture(1, 1, 1, 1)
    box.sk.mark:SetSize(2, 14)
    -- row 4: skill chance, cost per point, free crafts from the bags
    box.info2 = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.info2:SetPoint("TOPLEFT", 10, -110)
    box.info2:SetPoint("RIGHT", box, "RIGHT", -10, 0)
    box.info2:SetJustifyH("LEFT")
    box.info2:SetWordWrap(false)

    -- sizes follow the real width (it is not known at the first opening)
    box.SizeCost = function()
        if not box.frac then return end
        local w = box.bar:GetWidth() or 0
        if w <= 0 then return end
        box.barCost:SetWidth(math.max(1, math.min(w, w * box.frac)))
    end
    box.SizeSkill = function()
        local v = box.skv
        local w = box.sk:GetWidth() or 0
        if not v or w <= 0 then return end
        -- from the first orange point to a little past grey, so grey shows too
        -- starts at your skill when that is lower, so the white line is not stuck at the edge
        local lo = math.min(v[1], v[5])
        local hi = v[4] + math.max(10, math.floor((v[4] - lo) * 0.15))
        local span = math.max(1, hi - lo)
        local function X(s) return (math.max(lo, math.min(hi, s)) - lo) / span * w end
        local edges = { v[1], v[2], v[3], v[4], hi }
        for i = 1, 4 do
            local t = box.sk.seg[i]
            local x1, x2 = X(edges[i]), X(edges[i + 1])
            t:ClearAllPoints()
            t:SetPoint("LEFT", box.sk, "LEFT", x1, 0)
            t:SetWidth(math.max(0.01, x2 - x1))
            t:SetShown(x2 - x1 > 0.5)
            local n = box.sk.num[i]
            n:ClearAllPoints()
            n:SetPoint("TOP", box.sk, "BOTTOMLEFT", x1, -2)
            n:SetText(edges[i])
            n:SetShown(i == 1 or edges[i] ~= edges[i - 1])
        end
        box.sk.mark:ClearAllPoints()
        box.sk.mark:SetPoint("CENTER", box.sk, "LEFT", X(v[5]), 0)
    end
    box:SetScript("OnSizeChanged", function() box.SizeCost(); box.SizeSkill() end)
    -- fades in when another recipe is picked
    local ag = box:CreateAnimationGroup()
    local al = ag:CreateAnimation("Alpha")
    al:SetFromAlpha(0); al:SetToAlpha(1); al:SetDuration(0.15)
    box.anim = ag
    box:EnableMouse(true)
    box:SetScript("OnEnter", function(self)
        local x = self.x
        if not x then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddDoubleLine(T("TT_SELLS", "Sells for"), Coins(x.sell) .. (x.yield ~= 1 and (" x" .. x.yield) or ""), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine(T("TT_AFTERCUT", "after 5 % AH cut"), Coins(x.income), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(T("TT_MATS", "Materials"), 1, 0.82, 0)
        for _, l in ipairs(x.tip) do GameTooltip:AddLine(l[1], l[2], l[3], l[4]) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(T("TT_PROFIT", "Profit"), (x.profit < 0 and "-" or "") .. Coins(x.profit), 1, 0.82, 0, x.profit > 0 and 0.25 or 1, x.profit > 0 and 1 or 0.25, 0.25)
        GameTooltip:AddDoubleLine(T("TT_PROFIT_AH", "With AH prices for all materials"), (x.profitAH < 0 and "-" or "") .. Coins(x.profitAH), 1, 0.82, 0, 0.8, 0.8, 0.8)
        if x.unknown then GameTooltip:AddLine((ns.L and ns.L.GOLD_UNKNOWN) or "Some materials have no price.", 1, 0.5, 0.2, true) end
        if x.age then GameTooltip:AddLine(PriceAge(x.pid, x.age), 0.6, 0.6, 0.6) end
        GameTooltip:Show()
    end)
    box:SetScript("OnLeave", GameTooltip_Hide)
    box:Hide()
    -- Vendor and Trainer buttons left of "Track recipe" (11 Dec 2026, Andreas): a click lists
    -- where the recipe comes from, nearest first; a click on a line sets the Arrow
    local function SrcButton(kind)
        local b = CreateFrame("Button", nil, form, "UIPanelButtonTemplate")
        b:SetSize(70, 22) -- 11 Dec 2026: shorter, room for the amount
        b:SetText(kind == "V" and T("BOX_BTN_V", "Vendor") or T("BOX_BTN_T", "Trainer"))
        b:SetFrameLevel(form:GetFrameLevel() + 10)
        b:SetMotionScriptsWhileDisabled(true)
        b:SetScript("OnClick", function(self)
            if self.key and self.spell and ns.Sources then
                ns.Sources.OpenNear(self.key, self.spell, kind, PF)
            end
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
            if self:IsEnabled() then
                GameTooltip:AddLine(T("BOX_BTN_TIP_" .. kind, ""), 1, 1, 1, true)
            else
                GameTooltip:AddLine(T("BOX_BTN_NONE_" .. kind, ""), 0.6, 0.6, 0.6, true)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        b:Hide()
        return b
    end
    box.btnT = SrcButton("T")
    box.btnV = SrcButton("V")
    -- how many to make for the gathering list (11 Dec 2026, Andreas): between the buttons and
    -- "Track recipe", - and + or the mouse wheel (shift: 5 at a time)
    local amt = CreateFrame("Frame", nil, form)
    amt:SetSize(78, 22)
    amt:SetFrameLevel(form:GetFrameLevel() + 10)
    amt:EnableMouseWheel(true)
    local abg = amt:CreateTexture(nil, "BACKGROUND")
    abg:SetPoint("TOPLEFT", 18, -2); abg:SetPoint("BOTTOMRIGHT", -18, 2)
    abg:SetColorTexture(0, 0, 0, 0.6)
    amt.text = amt:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    amt.text:SetPoint("CENTER")
    local function Change(delta)
        local G, r, key = ns.Gather, amt.r, amt.key
        if not (G and G.SetAmount and r and key) then return end
        local step = IsShiftKeyDown() and 5 or 1
        G.SetAmount(key, r, (G.GetAmount(key, r) or 1) + delta * step)
        amt.Update()
    end
    local function Step(label, delta, point)
        local b = CreateFrame("Button", nil, amt, "UIPanelButtonTemplate")
        b:SetSize(18, 20)
        b:SetText(label)
        b:SetPoint(point)
        b:SetScript("OnClick", function() Change(delta) end)
        return b
    end
    amt.minus = Step("-", -1, "LEFT")
    amt.plus = Step("+", 1, "RIGHT")
    amt:SetScript("OnMouseWheel", function(_, d) Change(d) end)
    amt:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(T("AMT_TIP", "How many to make: the gathering list plans the materials for this many."), 1, 1, 1, true)
        GameTooltip:AddLine(T("AMT_TIP2", "- and + or the mouse wheel. Shift: 5 at a time."), 0.5, 0.75, 1, true)
        GameTooltip:Show()
    end)
    amt:SetScript("OnLeave", GameTooltip_Hide)
    function amt.Update()
        local G = ns.Gather
        if not (G and G.GetAmount and amt.r and amt.key) then amt:Hide(); return end
        amt.text:SetText("|cffffd100" .. G.GetAmount(amt.key, amt.r) .. "x|r")
        amt:Show()
    end
    amt:Hide()
    box.amt = amt
    if track then
        amt:SetPoint("RIGHT", track, "LEFT", -8, 0)
    else
        amt:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", -150, -6)
    end
    box.btnT:SetPoint("RIGHT", amt, "LEFT", -6, 0)
    box.btnV:SetPoint("RIGHT", box.btnT, "LEFT", -4, 0)
    -- 11 Dec 2026 (Andreas): the Fieldkit block starts where the Vendor button starts
    box:SetPoint("LEFT", box.btnV, "LEFT", 0, 0)
    return box
end

-- the two buttons follow the selected recipe, also when the Fieldkit block is switched off
local function UpdateSrcButtons(id, key)
    if not MakeBox() then return end
    local src = id and key and ns.Sources and ns.Sources.Collect
        and ns.Sources.Collect(key, id, SpellName(id) or "")
    box.tipId = id -- the recipe whose icons get Fieldkit lines in their tooltips
    for kind, b in pairs({ T = box.btnT, V = box.btnV }) do
        b.key, b.spell = key, id
        b:SetEnabled(src and src[kind] and #src[kind] > 0 or false)
        b:SetShown(id ~= nil)
    end
end

-- the recipe Fieldkit knows (learned) or builds from its data (not learned yet)
local function RecipeForBox(id)
    local key = RecipeProfKey(id)
    for k, rec in pairs(char and char.recipes or {}) do
        for _, r in ipairs(rec.list or {}) do
            if r.recipeID == id and r.reagents and #r.reagents > 0 then return r, key or k end
        end
    end
    for k, p in pairs(ns.RecipeData and ns.RecipeData.profs or {}) do
        local e = p[id]
        if e then
            return { name = SpellName(id) or e[1], link = (e[2] and e[2] > 0) and ("item:" .. e[2]) or nil,
                reagents = DataReagents(e), recipeID = id }, key or k
        end
    end
end

local function ShowBox(id)
    if not (db and db.settings.profitBox ~= false) then if box then box:Hide() end return end
    -- 11 Dec 2026: shown without prices too (the skill bar needs none)
    if not MakeBox() then return end
    local r = id and RecipeForBox(id)
    if not r then box:Hide(); return end
    local x = CalcProfit(r, true)
    local changed = box.id ~= id or not box:IsShown()
    box.id, box.x = id, x
    box.profitLabel:SetText(T("TT_PROFIT", "Profit"))
    box.frac = nil
    if not x then
        box.profit:SetText("|cff999999" .. ((ns.L and ns.L.GOLD_NO_AH) or "no AH price") .. "|r")
        box.info:SetText("|cff999999" .. T("BOX_NOPRICE", "No auction house price for this yet.") .. "|r")
        box.bar:Hide(); box.barCost:Hide()
    else
        local old = x.age and x.age > OLD_DAYS
        local col = old and "|cff808080" or (x.profit > 0 and "|cff40ff40" or "|cffff4040")
        box.profit:SetText(col .. (x.profit < 0 and "-" or "+") .. "|r " .. Coins(x.profit))
        local parts = { T("BOX_SELL", "Sells") .. " " .. Coins(x.income), T("BOX_MATS", "Materials") .. " " .. Coins(x.cost) }
        local st = x.pid and StackSize(x.pid) or 1
        if st > 1 then parts[#parts + 1] = T("TT_STACK", "Stack of %d"):format(st) .. " " .. Coins(x.sell * AH_CUT * st) end
        box.info:SetText("|cffb0b0b0" .. table.concat(parts, "   ") .. "|r")
        -- bar: full width = what you get back, red part = what the materials cost
        local frac = x.income > 0 and math.min(1, x.cost / x.income) or 1
        box.bar:SetColorTexture(0.25, 0.75, 0.25, old and 0.4 or 0.9)
        box.barCost:SetColorTexture(0.85, 0.25, 0.2, old and 0.4 or 0.95)
        box.frac = frac
        box.SizeCost()
        C_Timer.After(0, box.SizeCost)
        box.bar:Show(); box.barCost:Show()
    end
    -- skill row, the same numbers as the "Skill up" tab (8 Dec 2026)
    local key, d
    if r.recipeID then
        for k, list in pairs(RDP) do if list[r.recipeID] then key, d = k, list[r.recipeID]; break end end
    end
    local pr = key and char.profs[key]
    -- the recipe's skill bar (11 Dec 2026)
    if d and d[5] and d[6] and d[7] and d[8] then
        -- 11 Dec 2026: ForeverDB's values are not always Forever's (Gray Leather Boots: data 100,
        -- the trainer taught it at 75). What a trainer really showed wins; a learned recipe
        -- cannot start above your skill.
        local rank = pr and pr.rank or 0
        local o = d[5]
        local seen = ns.SeenAtTrainers(r.recipeID)
        if seen and seen < o then o = seen end
        if r.kind and r.recipeID and Known(key, r.recipeID) and rank < o then o = rank end
        box.skv = { o, math.max(o, d[6]), math.max(o, d[7]), math.max(o, d[8]), rank }
        box.skLabel:SetText(T("BOX_SKILLBAR", "Skill") .. "  |cffffffff" .. (pr and pr.rank or 0) .. "|r")
        box.sk:Show(); box.skLabel:Show()
        box.SizeSkill()
        C_Timer.After(0, box.SizeSkill)
    else
        box.skv = nil
        box.sk:Hide(); box.skLabel:Hide()
        for i = 1, 4 do box.sk.num[i]:Hide() end
    end
    if pr and r.reagents and #r.reagents > 0 then
        local chance = SkillChance(d, pr.rank or 0, r.kind)
        local make = Craftable(r)
        local parts = {}
        if chance <= 0 then
            parts[1] = "|cff808080" .. T("BOX_NOSKILL", "No more skill points") .. "|r"
        else
            local cost, unknown = SkillBuy(r)
            local color = D.DIFF_COLOR[r.kind] or "ffffff"
            parts[#parts + 1] = T("BOX_SKILL", "Skill point") .. " |cff" .. color .. math.floor(chance * 100 + 0.5) .. " %|r"
            local per = (cost == 0 and not unknown) and ("|cff40ff40" .. T("SK_FREE", "free") .. "|r")
                or (Coins(cost / chance) .. (unknown and "|cffff8040+|r" or ""))
            parts[#parts + 1] = T("BOX_PERPOINT", "Per point") .. " " .. per
        end
        parts[#parts + 1] = T("BOX_FROMBAGS", "From bags") .. " " .. (make > 0 and "|cff40ff40" or "|cff999999") .. make .. "x|r"
        box.info2:SetText("|cffb0b0b0" .. table.concat(parts, "   ") .. "|r")
        box.info2:Show()
    else
        box.info2:SetText("")
    end
    box:Show()
    if changed and box.anim then box.anim:Stop(); box.anim:Play() end
end

-- Fieldkit lines in Blizzard's own tooltips on the recipe page (11 Dec 2026, Andreas): the
-- product icon gets sells / materials / profit, every material icon its price, what it costs
-- for this recipe and how many you carry. Only while the pointer is on the recipe page.
local function OnPage(owner, form)
    local fr, n = owner, 0
    while fr and n < 15 do
        if fr == form then return true end
        fr = fr.GetParent and fr:GetParent()
        n = n + 1
    end
end
local function RecipeItemTooltip(tooltip)
    if tooltip ~= GameTooltip or tooltip.fieldkitRecipe or not tooltip.GetItem then return end
    local PF = _G.ProfessionsFrame
    local form = PF and PF:IsShown() and PF.CraftingPage and PF.CraftingPage.SchematicForm
    if not (form and form:IsVisible() and box and box.tipId) then return end
    if not OnPage(tooltip:GetOwner(), form) then return end
    local _, link = tooltip:GetItem()
    local iid = LinkID(link)
    if not iid then return end
    local r = RecipeForBox(box.tipId)
    if not r then return end
    local pid = LinkID(r.link)
    local gold, white = { 1, 0.82, 0 }, { 1, 1, 1 }
    local function Pair(l, rt, rr, rg, rb)
        tooltip:AddDoubleLine(l, rt, gold[1], gold[2], gold[3], rr or white[1], rg or white[2], rb or white[3])
    end
    if iid == pid then
        tooltip.fieldkitRecipe = true
        tooltip:AddLine(" ")
        tooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        local x = CalcProfit(r)
        if not x then
            tooltip:AddLine(T("RT_NOAH", "No auction price yet."), 0.6, 0.6, 0.6)
            local gl = ns.Chars and ns.Chars.GearLines(pid)
            for _, l in ipairs(gl or {}) do if l.left then tooltip:AddDoubleLine(l.left, l.right, l[1], l[2], l[3], l[1], l[2], l[3]) else tooltip:AddLine(l[1], l[2], l[3], l[4], l[5]) end end
            return
        end
        Pair(T("RT_SELL", "Sells (after 5 % AH cut)"), Coins(x.income))
        Pair(T("RT_MATS", "Materials"), Coins(x.cost) .. (x.unknown and "|cffff8040+|r" or ""))
        local pos = x.profit > 0
        Pair(T("RT_PROFIT", "Profit"), (pos and "+" or "-") .. " " .. Coins(x.profit), pos and 0.25 or 1, pos and 1 or 0.25, 0.25)
        tooltip:AddLine(PriceAge(pid, x.age), 0.6, 0.6, 0.6)
        local gl = ns.Chars and ns.Chars.GearLines(pid)
        for _, l in ipairs(gl or {}) do if l.left then tooltip:AddDoubleLine(l.left, l.right, l[1], l[2], l[3], l[1], l[2], l[3]) else tooltip:AddLine(l[1], l[2], l[3], l[4], l[5]) end end
        return
    end
    local need
    for _, rg in ipairs(r.reagents or {}) do
        local id = rg.ids and rg.ids[1]
        if id == iid then need = rg.need; break end
    end
    if not need then return end
    tooltip.fieldkitRecipe = true
    tooltip:AddLine(" ")
    tooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
    local Source = ns.Gather and ns.Gather.Source
    local kind = Source and Source(iid) or "ah"
    local ah, vend = AuctionPrice(iid), VendorPrice(iid)
    local each, label
    if kind == "vendor" and vend then each, label = vend, T("RT_VENDOR", "vendor")
    elseif ah then each, label = ah, "AH"
    elseif vend then each, label = vend, T("RT_VENDOR", "vendor") end
    -- the general auction line (Prices.lua) may already stand above: no second price line then
    if each and not (label == "AH" and tooltip.fieldkitPrice) then
        Pair(T("RT_EACH", "Price each") .. " (" .. label .. ")", Coins(each))
    end
    if each then Pair(T("RT_RECIPE", "For this recipe (%dx)"):format(need), Coins(each * need)) end
    if not each then tooltip:AddLine(T("RT_NOPRICE", "No price yet."), 0.6, 0.6, 0.6) end
    if kind == "gather" then tooltip:AddLine(T("RT_OWN", "You gather it yourself: counts as free."), 0.25, 1, 0.25, true) end
    local have = BagCount(iid)
    Pair(T("RT_BAGS", "In your bags"), have .. "/" .. need, have >= need and 0.25 or 1, have >= need and 1 or 0.4, have >= need and 0.25 or 0.4)
    if label == "AH" and not tooltip.fieldkitPrice then tooltip:AddLine(PriceAge(iid), 0.6, 0.6, 0.6) end
end
do
    if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt) pcall(RecipeItemTooltip, tt) end)
    elseif GameTooltip then
        GameTooltip:HookScript("OnTooltipSetItem", function(tt) pcall(RecipeItemTooltip, tt) end)
    end
    if GameTooltip then GameTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitRecipe = nil end) end
end

local boxHooked = false
local function HookProfitBox()
    if boxHooked then return end
    local PF = _G.ProfessionsFrame
    local form = PF and PF.CraftingPage and PF.CraftingPage.SchematicForm
    if not (form and form.Init and hooksecurefunc) then return end
    boxHooked = true
    hooksecurefunc(form, "Init", function(_, info)
        local id = info and info.recipeID
        local ok = pcall(ShowBox, id)
        if not ok and box then box:Hide() end
        pcall(function()
            local rr, key = RecipeForBox(id)
            key = key or RecipeProfKey(id)
            UpdateSrcButtons(id, key)
            -- amount for the gathering list: only for recipes you know
            local known = rr and key and Known(key, id)
            box.amt.r = known and rr or nil
            box.amt.key = known and key or nil
            box.amt.Update()
        end)
    end)
end

-- Trainers and vendors the data knows only as "NPC 253004" (13 Dec 2026, Andreas): names from
-- Data.lua (D.NPC_NAMES) and the ones Fieldkit learned in the game (FieldkitDB.npcNames) go into
-- the data at login; pointing at or targeting such an NPC learns its name for every character.
do
    local function Unnamed(t) return t and type(t[1]) == "string" and t[1]:find("^NPC %d+$") end
    local function SetName(id, name)
        local t = TD and TD.trainers and TD.trainers[id]
        if Unnamed(t) then t[1] = name end
        local n = RDN and RDN[id]
        if Unnamed(n) then n[1] = name end
    end
    local function Learn(unit)
        if not (UnitExists and UnitExists(unit)) or (UnitIsPlayer and UnitIsPlayer(unit)) then return end
        local guid = UnitGUID and ns.Open(UnitGUID(unit))
        local id = type(guid) == "string" and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if not id then return end
        local t = TD and TD.trainers and TD.trainers[id]
        local n = RDN and RDN[id]
        if not (Unnamed(t) or Unnamed(n)) then return end
        local name = ns.Open((UnitName(unit)))
        if not name or name == "" or name == UNKNOWNOBJECT then return end
        FieldkitDB.npcNames = FieldkitDB.npcNames or {}
        FieldkitDB.npcNames[id] = name
        SetName(id, name)
    end
    local nev = CreateFrame("Frame")
    nev:RegisterEvent("PLAYER_LOGIN")
    nev:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    nev:RegisterEvent("PLAYER_TARGET_CHANGED")
    nev:RegisterEvent("GOSSIP_SHOW")
    nev:RegisterEvent("TRAINER_SHOW")
    nev:RegisterEvent("MERCHANT_SHOW")
    nev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then
            for id, name in pairs(D.NPC_NAMES or {}) do SetName(id, name) end
            for id, name in pairs(FieldkitDB and FieldkitDB.npcNames or {}) do SetName(id, name) end
        elseif event == "UPDATE_MOUSEOVER_UNIT" then
            pcall(Learn, "mouseover")
        elseif event == "PLAYER_TARGET_CHANGED" then
            pcall(Learn, "target")
        else
            pcall(Learn, "npc")
        end
    end)
end

------------------------------------------------------------
-- Docking to the profession window
------------------------------------------------------------
local HOSTS = { "TradeSkillFrame", "CraftFrame", "ProfessionsFrame" }

local function GetHost()
    for _, n in ipairs(HOSTS) do
        local h = _G[n]
        if h and h:IsShown() then return h end
    end
end


-- The professions tab of the spell book (8 Dec 2026, Andreas): Fieldkit opens beside it
-- with the overview. Names differ between clients, so every known one is tried.
local BOOK_HOSTS = { "ProfessionsBookFrame", "SpellBookProfessionFrame" }
local function GetBook()
    for _, n in ipairs(BOOK_HOSTS) do
        local h = _G[n]
        if h and h:IsVisible() then
            -- the spell book's professions page sits inside the spell book: dock to the book
            if n == "SpellBookProfessionFrame" and _G.SpellBookFrame then return _G.SpellBookFrame end
            return h
        end
    end
end

-- 11 Dec 2026: the green dot in Blizzard's recipe list is gone; Fieldkit's own list lies over it
-- and marks the gathering list with the star (RecipeList.lua).

local Dock -- forward

-- How far do visible parts (e.g. tabs on the right side) stick out
-- beyond the right edge of the profession window? Checks two levels of children.
local function OverhangRight(host)
    local hostRight = host:GetRight()
    if not hostRight then return 0 end
    local hostScale = host:GetEffectiveScale()
    local maxOver = 0
    local function check(frame, depth)
        for _, child in ipairs({ frame:GetChildren() }) do
            if child:IsShown() and child ~= host.FieldkitToggle then
                local r = child:GetRight()
                if r then
                    local over = r * child:GetEffectiveScale() / hostScale - hostRight
                    -- Ignore anything absurd (detached frames far away)
                    if over > maxOver and over < 120 then maxOver = over end
                end
                if depth < 2 then check(child, depth + 1) end
            end
        end
    end
    pcall(check, host, 1)
    return math.ceil(maxOver)
end

local function DockOffsetX(host)
    return OverhangRight(host) + (db.settings.dockX or 0)
end

local function EnsureToggleButton(host)
    if host.FieldkitToggle then return end
    local b = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
    b:SetSize(72, 20)
    b:SetText("FieldKit")
    -- above the top right corner of the profession window, like a small tab,
    -- so the title bar cannot cover it; one level higher than the window
    b:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", -30, 0)
    b:SetFrameLevel(host:GetFrameLevel() + 10)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            if ns.ToggleSettings then ns.ToggleSettings() end
            return
        end
        if InCombatLockdown() then return end
        ns.Overview.Toggle()
    end)
    b:SetScript("OnEnter", function(self)
        local L = ns.L or {}
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Fieldkit")
        GameTooltip:AddLine(L.FK_LEFT or "Left-click: show or hide the Fieldkit window", 1, 1, 1)
        GameTooltip:AddLine(L.FK_RIGHT or "Right-click: settings", 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    host.FieldkitToggle = b
    -- 11 Dec 2026 (Andreas): in the title bar, left of the recipe book button (RecipeList.lua)
    if host.FieldkitPlaceToggle then host.FieldkitPlaceToggle() end
end

-- FK button on or off (settings window)
local function UpdateToggleButton()
    for _, n in ipairs(HOSTS) do
        local h = _G[n]
        if h and h.FieldkitToggle then h.FieldkitToggle:SetShown(db.settings.showFK and true or false) end
    end
end

-- The FieldKit button appears whenever a profession window opens, even when the
-- Fieldkit window itself stays closed (Andreas, 4 Dec 2026). The Blizzard windows
-- load on demand, so this runs again after every addon load.
local hookedHosts = {}
local function HookHosts()
    for _, n in ipairs(HOSTS) do
        local h = _G[n]
        if h and not hookedHosts[n] and h.HookScript then
            hookedHosts[n] = true
            h:HookScript("OnShow", function(self)
                if not db then return end
                EnsureToggleButton(self)
                UpdateToggleButton()
            end)
            if h:IsShown() and db then
                EnsureToggleButton(h)
                UpdateToggleButton()
            end
        end
    end
end

-- the overview beside the profession window, or beside the spell book's professions tab
local docked = false
Dock = function(force)
    if InCombatLockdown() then return end
    local host = GetHost()
    if host then
        EnsureToggleButton(host)
        UpdateToggleButton()
    else
        host = GetBook()
        if not host then return end
    end
    if not force and not db.settings.autoOpen then return end
    docked = true
    ns.Overview.ShowDocked(host)
end

local function Undock()
    if InCombatLockdown() or not docked then return end
    -- the spell book's professions tab is still open: go back beside it
    if GetBook() and not GetHost() and db.settings.autoOpen then Dock(true); return end
    docked = false
    ns.Overview.HideDocked()
end

------------------------------------------------------------
-- Events
------------------------------------------------------------
local ev = CreateFrame("Frame")
local missingEvents = {}

-- Register safely: the Forever client does not know every Classic event
local function SafeRegister(name)
    local ok = pcall(ev.RegisterEvent, ev, name)
    if not ok then missingEvents[#missingEvents + 1] = name end
end

for _, name in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE",
    "TRADE_SKILL_UPDATE",                -- old Classic
    "TRADE_SKILL_LIST_UPDATE",           -- newer client
    "TRADE_SKILL_DATA_SOURCE_CHANGED",   -- newer client
    "CRAFT_SHOW", "CRAFT_UPDATE", "CRAFT_CLOSE", -- old Classic Enchanting window
    "TRAINER_SHOW", "TRAINER_UPDATE",
    "LEARNED_SPELL_IN_TAB", "NEW_RECIPE_LEARNED", -- a recipe learned from a trainer or a recipe item
}) do
    SafeRegister(name)
end

-- Fieldkit's windows that close with the profession window. The collect list (closed on its own, Andreas), the arrows
-- and the loot text stay: they are used while out in the world.
local CLOSE_WITH_PROF = { "FieldkitWorkbench", "FieldkitUpgrades", "FieldkitTraining", "FieldkitHunt", "FieldkitOverview", "FieldkitRecipeList",
    "FieldkitBook", "FieldkitChars", "FieldkitTeachers", "FieldkitVendors", "FieldkitSend",
    "FieldkitSourceWindow", "FieldkitHelp", "FieldkitSettings", "FieldkitInfo" }
function ns.CloseWindows()
    for _, n in ipairs(CLOSE_WITH_PROF) do
        local w = _G[n]
        -- the spell book's professions tab still open: Fieldkit stays docked beside it
        local beside = GetBook() and n == "FieldkitOverview"
        if w and w:IsShown() and not beside and not (InCombatLockdown() and w:IsProtected()) then w:Hide() end
    end
end

-- 22 Dec 2026 (Andreas): the close button of the Overview closes the profession window too
-- (which then closes Fieldkit's other windows, see CloseWindows).
function ns.CloseProfWindow()
    if InCombatLockdown() or not GetHost() then return end
    if C_TradeSkillUI and C_TradeSkillUI.CloseTradeSkill then pcall(C_TradeSkillUI.CloseTradeSkill) end
    if CloseCraft then pcall(CloseCraft) end
    for _, n in ipairs(HOSTS) do
        local h = _G[n]
        if h and h:IsShown() then if HideUIPanel then HideUIPanel(h) else h:Hide() end end
    end
end

-- open right with the profession window and follow every profession switch
-- (8 Dec 2026, Andreas: before, Fieldkit sometimes came only after a second click)
local hookedOpen = {}
local function HookOpen()
    for _, n in ipairs(HOSTS) do
        local h = _G[n]
        if h and h.HookScript and not hookedOpen[n] then
            hookedOpen[n] = true
            h:HookScript("OnShow", function()
                if not db then return end
                C_Timer.After(0, function() Dock(false) end)
            end)
            h:HookScript("OnHide", function()
                C_Timer.After(0, function() if db and not GetHost() then Undock() end end)
                -- 22 Dec 2026 (Andreas): closing the profession window closes Fieldkit's windows too.
                -- A short wait, so a switch to another profession does not count as closing.
                C_Timer.After(0.3, function() if db and not GetHost() then ns.CloseWindows() end end)
            end)
        end
    end
    for _, n in ipairs(BOOK_HOSTS) do
        local h = _G[n]
        if h and h.HookScript and not hookedOpen[n] then
            hookedOpen[n] = true
            h:HookScript("OnShow", function()
                if db and not GetHost() then C_Timer.After(0, function() Dock(false) end) end
            end)
            h:HookScript("OnHide", function()
                C_Timer.After(0, function() if db and docked and not GetHost() and not GetBook() then Undock() end end)
            end)
        end
    end
end

local function AfterShow(scanFn)
    HookHosts()
    HookOpen()
    scanFn()
    C_Timer.After(0, function() Dock(false) end)
end

-- 23 Dec 2026: crafting sends several events for every single item. Reading all recipes once
-- after the burst is enough (the other windows refresh a little later still).
local scanWaits = false
local function ScanSoon()
    if scanWaits then return end
    scanWaits = true
    C_Timer.After(0.15, function()
        scanWaits = false
        if not char then return end
        ScanTrade()
        if ns.Chars and ns.Chars.Dirty then ns.Chars.Dirty() end
    end)
end

ev:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then InitDB() end
        if db then HookHosts(); HookOpen(); HookProfitBox() end
    elseif event == "PLAYER_LOGIN" then
        HookHosts()
        HookOpen()
        HookProfitBox()
        BuildNameLookup()
        ScanSkills()
        CleanStoredRecipes()
        -- the spell book is complete a moment after login
        C_Timer.After(3, ns.FillFromData)
    elseif event == "SKILL_LINES_CHANGED" then
        if not char then return end
        ScanSkills()
        ns.FillFromData()
    elseif event == "TRADE_SKILL_SHOW" then
        AfterShow(ScanTrade)
    elseif event == "CRAFT_SHOW" then
        AfterShow(ScanCraft)
    elseif event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE"
        or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
        ScanSoon()
    elseif event == "CRAFT_UPDATE" then
        ScanCraft()
    elseif event == "LEARNED_SPELL_IN_TAB" or event == "NEW_RECIPE_LEARNED" then
        if not char then return end
        C_Timer.After(0.5, ns.FillFromData)
    elseif event == "BAG_UPDATE_DELAYED" then
        -- Bags changed: update the counts while a profession window is open
        if GetHost() then ScanSoon() end
    elseif event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
        -- remember what this trainer teaches (used by "Learn next")
        local ok, err = pcall(ns.RecordTrainer)
        if not ok then Print("trainer scan failed: " .. tostring(err)) end
    elseif event == "TRADE_SKILL_CLOSE" or event == "CRAFT_CLOSE" then
        Undock()
    end
end)

------------------------------------------------------------
-- Slash commands
------------------------------------------------------------
SLASH_FIELDKIT1 = "/fieldkit"
SLASH_FIELDKIT2 = "/fk"
SlashCmdList.FIELDKIT = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    local word, rest = msg:match("^(%S*)%s*(.-)$")
    if ns.Cmd[word] then ns.Cmd[word](rest) return end
    if msg == "config" or msg == "settings" or msg == "setup" then
        if ns.ToggleSettings then ns.ToggleSettings() end
    elseif msg == "list" or msg == "liste" then
        if ns.Gather then ns.Gather.Toggle() end
    elseif msg == "kraut" or msg == "herbs" or msg == "herb" then
        local on = not (char.herbArrow == true)
        if ns.Arrow then ns.Arrow.HerbMode(on) else char.herbArrow = on end
        Print(on and TX("Herb arrow on.", "Kräuter-Richtungspfeil an.") or TX("Herb arrow off.", "Kräuter-Richtungspfeil aus."))
    elseif msg == "erz" or msg == "ore" then
        local on = not (char.oreArrow == true)
        if ns.Arrow then ns.Arrow.HerbMode(on, "oreArrow") else char.oreArrow = on end
        Print(on and TX("Ore arrow on.", "Erz-Richtungspfeil an.") or TX("Ore arrow off.", "Erz-Richtungspfeil aus."))
    elseif msg == "book" or msg == "buch" then
        if ns.Book then ns.Book.Toggle() end
    elseif msg == "vendors" or msg == "haendler" or msg == "händler" then
        if ns.Vendors then ns.Vendors.Toggle() end
    elseif msg:match("^vendors%s") or msg:match("^haendler%s") or msg:match("^händler%s") then
        -- 14 Dec 2026: /fk haendler grober faden = the vendor window with that search
        if ns.Vendors then ns.Vendors.Search(msg:match("^%S+%s+(.+)$")) end
    elseif msg == "forge" or msg == "schmiede" then
        if ns.Vendors then ns.Vendors.ArrowStation("forge") end
    elseif msg == "anvil" or msg == "amboss" then
        if ns.Vendors then ns.Vendors.ArrowStation("anvil") end
    elseif msg == "fire" or msg == "feuer" or msg == "kochfeuer" then
        if ns.Vendors then ns.Vendors.ArrowStation("fire") end
    elseif msg == "mail" or msg == "mailbox" or msg == "post" or msg == "briefkasten" then
        if ns.Vendors then ns.Vendors.ArrowStation("mailbox") end
    elseif msg == "ah" or msg == "auktionshaus" then
        if ns.Vendors then ns.Vendors.ArrowStation("auction") end
    elseif msg == "loot" or msg == "beute" then
        -- 14 Dec 2026: a test line of the loot text
        if ns.LootText then ns.LootText.Test() end
    elseif msg == "repair" or msg == "reparatur" then
        if ns.Vendors then ns.Vendors.ArrowRepair() end
    elseif msg == "lehrer" or msg == "trainer" or msg == "trainers" then
        -- 15 Dec 2026: the window with every trainer around you
        if ns.Teachers then ns.Teachers.Toggle() end
    elseif msg:match("^lehrer") or msg:match("^trainer") then
        -- 11 Dec 2026: /fk lehrer alchemie = Arrow to the nearest trainer of a profession
        if ns.Sources and ns.Sources.TrainerCommand then ns.Sources.TrainerCommand(msg:match("^%S+%s+(.+)$")) end
    elseif msg == "ley" then
        if ns.Ley then ns.Ley.Debug() end
    elseif msg == "ley reset" then
        if ns.Ley then ns.Ley.Reset() end
    elseif msg == "tabs" then
        -- which parts of the professions window are visible (to find the "Berufe" tab)
        local pf = _G.ProfessionsFrame
        if not (pf and pf:IsShown()) then Print("ProfessionsFrame is not open."); return end
        for k, v in pairs(pf) do
            if type(v) == "table" and type(v.IsShown) == "function" and type(k) == "string" then
                local ok, shown = pcall(v.IsShown, v)
                if ok and shown then Print("shown: " .. k) end
            end
        end
        for _, n in ipairs({ "ProfessionsBookFrame", "SpellBookFrame", "SpellBookProfessionFrame" }) do
            if _G[n] and _G[n]:IsShown() then Print("shown: " .. n) end
        end
    elseif msg == "auto" then
        db.settings.autoOpen = not db.settings.autoOpen
        Print(TX("Open with the profession window: ", "Mit dem Berufefenster öffnen: ") .. (db.settings.autoOpen and TX("on", "an") or TX("off", "aus")))
    elseif msg == "reset" then
        -- 23 Dec 2026: the same as "Reset windows" in the setup (before: only the old window)
        ns.ResetWindows()
        Print(TX("All Fieldkit windows are back in the middle.", "Alle Fieldkit-Fenster sind wieder in der Mitte."))
    elseif msg:match("^x%s+%-?%d+$") then
        db.settings.dockX = tonumber(msg:match("(%-?%d+)"))
        Print(TX("Extra distance to the profession window: %d pixels.", "Zusätzlicher Abstand zum Berufefenster: %d Pixel."):format(db.settings.dockX))
        if docked and ns.Overview.IsShown() then Dock(true) end
    elseif msg == "food" or msg == "foodraw" then
        -- Test: how Fieldkit reads food, potions and bandages of the selected profession
        local ok, open = pcall(OpenProfKey)
        local key = ok and open or "cooking"
        local rec = char.recipes[key]
        if not rec then Print("No recipes saved for " .. key .. ".") return end
        local n = 0
        for _, r in ipairs(rec.list) do
            local c = r.link and ns.ConsumableInfo(r.link)
            if c then
                n = n + 1
                Print(r.name .. ": score " .. c.score .. " (" .. ns.DescribeConsumable(c) .. ")")
                if msg == "foodraw" then
                    Print("   |cff999999" .. (ns.DebugTooltipText(r.link) or "?") .. "|r")
                end
            end
        end
        if n == 0 then Print("No food, potions or bandages found (or item data still loading).") end
    elseif msg == "api" then
        -- Diagnostic for the first in-game test
        local function has(x) return x and "|cff40ff40yes|r" or "|cffff4040no|r" end
        Print("GetTradeSkillLine: " .. has(GetTradeSkillLine))
        Print("GetCraftDisplaySkillLine: " .. has(GetCraftDisplaySkillLine))
        Print("C_TradeSkillUI: " .. has(C_TradeSkillUI))
        Print("GetProfessions: " .. has(GetProfessions))
        Print("GetSkillLineInfo: " .. has(GetSkillLineInfo))
        Print("C_TradeSkillUI.GetAllRecipeIDs: " .. has(C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs))
        Print("C_TradeSkillUI.GetBaseProfessionInfo: " .. has(C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo))
        Print("C_TradeSkillUI.GetProfessionInfoByRecipeID: " .. has(C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoByRecipeID))
        Print("C_TradeSkillUI.GetTradeSkillLineForRecipe: " .. has(C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillLineForRecipe))
        Print("TradeSkillFrame: " .. has(_G.TradeSkillFrame) .. ", CraftFrame: " .. has(_G.CraftFrame)
            .. ", ProfessionsFrame: " .. has(_G.ProfessionsFrame))
        Print("C_TradeSkillUI.GetRecipesTracked: " .. has(C_TradeSkillUI and C_TradeSkillUI.GetRecipesTracked)
            .. ", SetRecipeTracked: " .. has(C_TradeSkillUI and C_TradeSkillUI.SetRecipeTracked))
        Print("Unknown events: " .. (#missingEvents > 0 and table.concat(missingEvents, ", ") or "none"))
        local host = GetHost()
        Print("Open profession window: " .. (host and host:GetName() or "none"))
        if host then Print("Tabs stick out on the right by: " .. OverhangRight(host) .. " pixels") end
    elseif msg == "help" or msg == "hilfe" or msg == "info" or msg == "?" then
        ns.Info.Toggle() -- 29 Dec 2026: the short window; "Details" there has the full list
    else
        ns.Overview.Toggle()
    end
end

------------------------------------------------------------
-- Shared with Gather.lua and Settings.lua (0.4.0)
------------------------------------------------------------
ns.Core = {
    Char = function() return char end,
    DB = function() return db end,
    Print = Print,
    BagCount = BagCount,
    ItemName = ItemName,
    LinkID = LinkID,
    RatedList = RatedList,
    RecipeFromID = RecipeFromID,
    Craftable = Craftable,
    IsPinned = IsPinned,
    SetWaypoint = SetWaypoint,
    ClearWaypoint = ClearWaypoint,
    -- prices or the look-ahead changed: the open windows show it right away
    RefreshMain = function()
        for _, m in ipairs({ ns.Overview, ns.Workbench, ns.RecipeList }) do m.Refresh() end
    end,
    UpdateToggleButton = UpdateToggleButton,
    ToggleMain = function() SlashCmdList.FIELDKIT("") end,
}

------------------------------------------------------------
-- At a vendor: repair and sell the grey junk by themselves (Andreas, 8 Dec 2026, the same
-- as in SquaredAway; each addon works on its own). Switches in the settings under General.
-- If both addons are on, the first one at the vendor marks it, so nothing runs twice.
-- Squared Away has junk selling, repair and the leyline arrow too (10 Dec 2026, Andreas):
-- while one of them is on there, Fieldkit leaves it off. Squared Away tells through
-- its global SquaredAway_On(key); without Squared Away this is always false.
function ns.SAOn(key)
    local f = _G.SquaredAway_On
    if type(f) ~= "function" then return false end
    local ok, on = pcall(f, key)
    return ok and on == true
end

------------------------------------------------------------
do
    local open = false
    local function Money(c)
        if GetCoinTextureString then return GetCoinTextureString(c) end
        return tostring(c) .. "c"
    end
    local function AutoVendor()
        if not db then return end
        local S = db.settings
        -- 10 Dec 2026: while Squared Away has the switch on, only Squared Away does the job;
        -- the stamps stay as a second guard
        local now = GetTime()
        local doRepair = S.autoRepair ~= false and not ns.SAOn("repair") and not (AutoRepairStamp and now - AutoRepairStamp < 2)
        local doJunk = S.autoJunk ~= false and not ns.SAOn("junk") and not (AutoJunkStamp and now - AutoJunkStamp < 2)
        if doRepair then AutoRepairStamp = now end
        if doJunk then AutoJunkStamp = now end
        if doRepair and CanMerchantRepair and CanMerchantRepair() and GetRepairAllCost then
            local cost, can = GetRepairAllCost()
            if can and cost and cost > 0 then
                if GetMoney() >= cost then
                    RepairAllItems(false)
                    Print(T("VEND_REPAIRED", "Gear repaired for %s."):format(Money(cost)))
                else
                    Print(T("VEND_NOGOLD", "Not enough gold to repair (%s)."):format(Money(cost)))
                end
            end
        end
        if not doJunk then return end
        local C = C_Container
        if not (C and C.GetContainerNumSlots) then return end
        local list, total = {}, 0
        for bag = 0, ns.LAST_BAG do
            for slot = 1, C.GetContainerNumSlots(bag) or 0 do
                local info = C.GetContainerItemInfo(bag, slot)
                if info and info.quality == 0 and not info.hasNoValue and not info.isLocked then
                    local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
                    local price = GII and select(11, GII(info.itemID)) or 0
                    if price > 0 then
                        list[#list + 1] = { bag, slot }
                        total = total + price * (info.stackCount or 1)
                    end
                end
            end
        end
        if #list == 0 then return end
        -- a few at a time, so the server takes every one
        local i = 0
        local function Next()
            if not open then return end
            for _ = 1, 6 do
                i = i + 1
                local e = list[i]
                if not e then
                    Print(T("VEND_SOLD", "Junk sold for %s."):format(Money(total)))
                    return
                end
                C.UseContainerItem(e[1], e[2])
            end
            C_Timer.After(0.2, Next)
        end
        Next()
    end
    local vev = CreateFrame("Frame")
    vev:RegisterEvent("MERCHANT_SHOW")
    vev:RegisterEvent("MERCHANT_CLOSED")
    vev:SetScript("OnEvent", function(_, event)
        if event == "MERCHANT_SHOW" then
            open = true
            AutoVendor()
        else
            open = false
        end
    end)
end

------------------------------------------------------------
-- Helpers for the recipe book (Book.lua, 9 Dec 2026): every recipe of every profession,
-- also for characters without the profession (a bank character shopping for others).
------------------------------------------------------------
ns.FK = {
    SetWaypoint = SetWaypoint,
    SpellName = SpellName,
    ItemName = ItemName,
    BagCount = BagCount,
    Coins = Coins,
    ProfIcon = ProfIcon,
    Recipes = function() return RDP end,
    T = T,
    Print = Print,
    -- price of one piece: vendor (if a vendor sells it and we know the price), else auction
    Price = function(id)
        local vend, ah = VendorPrice(id), AuctionPrice(id)
        if ns.VENDOR and ns.VENDOR[id] and vend then return vend, "vendor" end
        if ah then return ah, "ah" end
        if vend then return vend, "vendor" end
    end,
    -- where the recipe is learned: the same chips as in the Learn tab, trainer included
    Chips = function(key, spell, e)
        local fac = Faction()
        local icon = ProfIcon(key)
        local pname = (D.PROFS[key] and D.PROFS[key].spell and SpellName(D.PROFS[key].spell)) or key
        local chips = DataChips(e, fac, icon, pname)
        local trainer = (e[14] or ""):find("T", 1, true)
        if not trainer and TD and TD.profs[key] then
            for _, r in ipairs(TD.profs[key].recipes or {}) do
                if r[1] == spell then trainer = true; break end
            end
        end
        if trainer and TD and TD.profs[key] then
            local ids = {}
            for _, t in ipairs(TD.profs[key].trainers or {}) do
                local info = TD.trainers[t[1]]
                if info and (info[5] == fac or info[5] == "B") then ids[#ids + 1] = info[6] and t[1] or -t[1] end
            end
            local mine = char and char.profs[key]
            local pick, total = PickTrainers(ns.WhoTeaches(key, spell, ids, e[9]), 4, key, math.max(mine and mine.rank or 0, e[9] or 0), spell)
            if #pick > 0 then
                local tl = { { T("TRAINERS", "Trainers:"), 1, 0.82, 0 } }
                for _, p in ipairs(pick) do tl[#tl + 1] = { "  " .. p.text, 0.85, 0.85, 0.85 } end
                if total > #pick then tl[#tl + 1] = { "  " .. T("MORE", "and %d more"):format(total - #pick), 0.6, 0.6, 0.6 } end
                pick[1].way.prof = pname; pick[1].way.icon = icon
                table.insert(chips, 1, { kind = "T", label = T("CHIP_TRAINER", "Trainer") .. ": " .. ZoneName(pick[1].way.map), lines = tl, way = pick[1].way })
            end
        end
        return chips
    end,
    Known = function(key, spell) return Known(key, spell) end,
    -- for the recipe list over the profession window (RecipeList.lua, 11 Dec 2026)
    OpenProfKey = function() local ok, k = pcall(OpenProfKey); return ok and k or nil end,
    OpenRecipe = function(id, name) return OpenRecipeInBlizzard({ recipeID = id, name = name }) end,
    KindFor = KindFor,
    Faction = Faction,
    ZoneName = ZoneName,
    Rank = function(key) local p = char and char.profs and char.profs[key]; return p and p.rank or 0 end,
    KnownList = function(key) local r = char and char.recipes and char.recipes[key]; return r and r.list or {} end,
    Char = function() return char end,
    -- skill a trainer really showed for this recipe, if any
    SeenSkill = function(spell) return (ns.SeenAtTrainers(spell)) end,
    -- 11 Dec 2026: what the old "Useful" tab had, for the new list
    TrackRecipe = TrackRecipe,
    TrackedSet = TrackedSet,
    IsPinned = function(key, name) return char and IsPinned(key, name) or false end,
    RatedList = function(key) return char and RatedList(key) end,
    MyProducts = function() return char and MyProducts() or {} end,
    LinkID = LinkID,
    -- 13 Dec 2026: for the workbench (Workbench.lua)
    SkillChance = function(d, rank, kind) return SkillChance(d, rank, kind) end,
    CalcProfit = function(r) return CalcProfit(r) end,
    AuctionPrice = AuctionPrice,
    VendorPrice = VendorPrice,
    PriceAge = function(id) return PriceAge(id, AuctionAge(id)) end,
    PricesAvailable = PricesAvailable,
    Money = function(c) return GoldMoney(c):sub(2) end,
    Craftable = Craftable,
    -- same place as the docked Fieldkit window: right of the profession window, past its side tabs
    DockX = function(host) return DockOffsetX(host) end,
    -- 13 Dec 2026: for the overview window (Overview.lua)
    OvStats = function(key)
        local pr = char and char.profs[key]
        return pr and OvStats(key, pr) or {}
    end,
    -- what can be learned next: trainer recipes, number of others, the others (withMore)
    LearnFor = function(key, withMore) return LearnFor(key, withMore) end,
    -- next rank of a profession: the lines of the old Learn tab (text, then trainers with a way)
    RankInfo = function(key)
        local pr = char and char.profs[key]
        local out = {}
        if pr and TD then pcall(RankLines, out, key, pr) end
        return out
    end,
    Soon = function() return Soon() end,
    ClearWaypoint = ClearWaypoint,
}
