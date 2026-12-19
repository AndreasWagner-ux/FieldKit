-- Fieldkit [Forever] - core
-- Author: Andreaswagner-ux, License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local db, char
local nameToKey = {}
-- green check in front of recipes on the gathering list (defined early: the row tooltip uses it too)
local LIST_MARK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t"

------------------------------------------------------------
-- Helpers
------------------------------------------------------------
-- window texts (0.6.0): Locales.lua, English as fallback
local function T(k, d) return (ns.L and ns.L[k]) or d end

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

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff8fbf5aFieldkit:|r " .. tostring(msg))
end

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
        Print("Waypoint: " .. title .. ", " .. zone .. string.format(" (%.1f, %.1f)", w.x, w.y)
            .. (arrowOn and " (Fieldkit arrow)" or (lastTomTom and " (TomTom arrow)" or ""))
            .. ". Right-click the line or the arrow to remove it.")
        return true
    end
    if set then
        Print("Waypoint: " .. where .. ". Right-click the line to remove it.")
    else
        Print("Trainer: " .. where .. " (this client cannot set a map waypoint here).")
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
    if not silent then Print("Waypoint removed.") end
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

local function InitDB()
    FieldkitDB = FieldkitDB or {}
    FieldkitDB.settings = FieldkitDB.settings or {}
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
        gatherShow = true, gatherCombat = false, bank = true, resolve = true, stack = 10, suggest = true,
        trainerNote = true, matTip = true, soon = 25, tomtom = true, arrow = true, arrowSound = true,
        profitBox = true, priceSource = "auto", autoScan = false, legend = true,
    }
    for key, v in pairs(DEFAULTS) do
        if db.settings[key] == nil then db.settings[key] = v end
    end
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

-- Remove misplaced recipes from data saved by older versions
local function CleanStoredRecipes()
    for key, rec in pairs(char.recipes) do
        if rec.list then
            local clean = {}
            for _, r in ipairs(rec.list) do
                if BelongsTo(key, r) then clean[#clean + 1] = r end
            end
            rec.list = clean
        end
    end
end

local function StoreRecipes(key, list)
    local old = char.recipes[key] and char.recipes[key].list or {}
    local result, seen = {}, {}
    for _, r in ipairs(list) do
        if BelongsTo(key, r) then
            result[#result + 1] = r
            seen[r.name] = true
        end
    end
    for _, r in ipairs(old) do
        if not seen[r.name] and BelongsTo(key, r) then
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
                        reagents = DataReagents(e), fromData = true,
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
local function RecipeProfKey(id)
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

local function LinkID(link)
    return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

-- Reagents of a recipe in the newer interface: { {id, need, name}, ... }
local function ModernReagents(id)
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
-- changes: orange at skill R means yellow starts above R, yellow at R means it starts at R or
-- below, and so on. Saved for the account (FieldkitDB.colorSeen), so every character gains.
local COLOR_STEP = { optimal = 0, medium = 1, easy = 2, trivial = 3 }
local function ApplyColors()
    local cs = FieldkitDB and FieldkitDB.colorSeen
    if not cs then return end
    for key, list in pairs(cs) do
        local data = RD and RD.profs and RD.profs[key]
        for id, c in pairs(list) do
            local e = data and data[id]
            if e and e[6] and e[7] and e[8] then
                local function Clamp(v, lo, hi)
                    if lo and v < lo then v = lo end
                    if hi and v > hi then v = hi end
                    return v
                end
                e[6] = Clamp(e[6], c.yLo, c.yHi)
                e[7] = Clamp(e[7], c.gLo, c.gHi)
                e[8] = Clamp(e[8], c.grLo, c.grHi)
                if e[5] and e[6] < e[5] then e[6] = e[5] end
                if e[7] < e[6] then e[7] = e[6] end
                if e[8] < e[7] then e[8] = e[7] end
            end
        end
    end
    if ns.RecipeList and ns.RecipeList.Invalidate then ns.RecipeList.Invalidate() end
end
local function LearnColors(key, list)
    local pr = char and char.profs and char.profs[key]
    local rank = pr and pr.rank
    if not rank or rank <= 0 then return end
    FieldkitDB.colorSeen = FieldkitDB.colorSeen or {}
    local cs = FieldkitDB.colorSeen
    cs[key] = cs[key] or {}
    local function Lo(c, f, v) if not c[f] or v > c[f] then c[f] = v end end
    local function Hi(c, f, v) if not c[f] or v < c[f] then c[f] = v end end
    for _, r in ipairs(list) do
        local step = r.recipeID and COLOR_STEP[r.kind]
        if step then
            local c = cs[key][r.recipeID] or {}
            -- the colour of each threshold: below it (lower step) or at / above it
            if step < 1 then Lo(c, "yLo", rank + 1) else Hi(c, "yHi", rank) end
            if step < 2 then Lo(c, "gLo", rank + 1) else Hi(c, "gHi", rank) end
            if step < 3 then Lo(c, "grLo", rank + 1) else Hi(c, "grHi", rank) end
            -- a sighting that contradicts older ones (skill read a moment too early, or Forever
            -- changed the recipe): start that threshold over from this sighting
            for _, t in ipairs({ "y", "g", "gr" }) do
                local lo, hi = c[t .. "Lo"], c[t .. "Hi"]
                if lo and hi and lo > hi then
                    c[t .. "Lo"], c[t .. "Hi"] = nil, nil
                    if step < ({ y = 1, g = 2, gr = 3 })[t] then c[t .. "Lo"] = rank + 1 else c[t .. "Hi"] = rank end
                end
            end
            cs[key][r.recipeID] = c
        end
    end
    ApplyColors()
end
ns.ApplyColors = ApplyColors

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

------------------------------------------------------------
-- Main window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
-- 8 Dec 2026 (Andreas): roomier, as tall as the profession window when docked
local FK_W, FK_H = 470, 600
f:SetSize(FK_W, FK_H)
f:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 },
})
if f.SetBackdropColor then f:SetBackdropColor(0, 0, 0, 1) end
-- Solid background so the game world does not show through
f.solidBg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
f.solidBg:SetPoint("TOPLEFT", f, "TOPLEFT", 6, -6)
f.solidBg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 6)
f.solidBg:SetColorTexture(0.06, 0.06, 0.06, 1)
f:SetToplevel(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetClampedToScreen(true)
f:Hide()
f.tab = "overview"
tinsert(UISpecialFrames, "FieldkitFrame")

f:SetScript("OnDragStart", function(self)
    if not self.docked then self:StartMoving() end
end)
f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if not self.docked then
        local point, _, _, x, y = self:GetPoint()
        db.settings.pos = { point, x, y }
    end
end)

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -14)
title:SetText("Fieldkit")

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)

-- 11 Dec 2026: recipe book, info and settings sit in the profession window's title bar now

-- Tabs
local TABS = {
    { id = "overview", label = T("TAB_OVERVIEW", "Overview") },
    { id = "learn",    label = T("TAB_LEARN", "Learn next") },
    { id = "skill",    label = T("TAB_SKILL", "Skill up") },
    { id = "gold",     label = T("TAB_GOLD", "Gold") },
}
local tabButtons = {}
local Refresh -- forward

for i, t in ipairs(TABS) do
    local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    -- equal tabs over the full width (five since 8 Dec 2026: "Skill up")
    local tw = math.floor((FK_W - 24 - (#TABS - 1) * 4) / #TABS)
    b:SetSize(tw, 24)
    b:SetText(t.label)
    b:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + (i - 1) * (tw + 4), -38)
    b:SetScript("OnClick", function()
        f.tab = t.id
        if f.back then wipe(f.back) end
        FieldkitScroll:SetVerticalScroll(0)
        Refresh()
    end)
    b.id = t.id
    b:SetMotionScriptsWhileDisabled(true)
    b:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(t.label, 1, 1, 1)
        GameTooltip:AddLine(T("TIP_TAB_" .. t.id, ""), 1, 0.82, 0, true)
        if t.id == "learn" then GameTooltip:AddLine(T("TIP_TAB_COUNT", ""), 0.5, 0.75, 1, true) end
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave", GameTooltip_Hide)
    tabButtons[i] = b
end

-- Scrolling content
local scroll = CreateFrame("ScrollFrame", "FieldkitScroll", f, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -70)
scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, 16)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(FK_W - 54, 10)
-- width of a row: follows the window
local function RW() return math.max(200, content:GetWidth()) end
scroll:SetScrollChild(content)

------------------------------------------------------------
-- Search and filters (8 Dec 2026, Andreas, look of ForeverRecipes). The search text lives only
-- in the window (f.search), the filter switches and ranges in db.settings.filter.
------------------------------------------------------------
f.hidden = 0
local FILTER_DEFAULT = {
    srcT = true, srcV = true, srcD = true, srcQ = true, srcO = true, boe = true, bop = true,
    goldSort = "profit", goldView = "craft", goldGroup = "prof", skView = "buy",
}
local function FS()
    db.settings.filter = db.settings.filter or {}
    return db.settings.filter
end
local function Flt(id)
    local v = FS()[id]
    if v == nil then return FILTER_DEFAULT[id] end
    return v
end

-- material names of a recipe: { { ids = {..}, name } } (scanned) or { id, count, ... } (data)
local function FItemName(id)
    if C_Item and C_Item.GetItemInfo then return (C_Item.GetItemInfo(id)) end
    return GetItemInfo and (GetItemInfo(id)) or nil
end
local function MatHay(reagents, flat)
    local t = {}
    if flat then
        for i = 1, #reagents, 2 do t[#t + 1] = FItemName(reagents[i]) or "" end
    else
        for _, rg in ipairs(reagents) do
            t[#t + 1] = (rg.ids and rg.ids[1] and FItemName(rg.ids[1])) or rg.name or ""
        end
    end
    return table.concat(t, "\n")
end

-- required level of the product (item info, else the data)
local function ProdLevel(link, dat)
    if link then
        local lv
        if C_Item and C_Item.GetItemInfo then lv = select(5, C_Item.GetItemInfo(link)) else lv = select(5, GetItemInfo(link)) end
        if type(lv) == "number" then return math.max(lv, 1) end
    end
    if dat and dat[10] then return math.max(dat[10], 1) end
end

local function InRange(v, lo, hi)
    if v == nil then return true end
    if lo and v < lo then return false end
    if hi and v > hi then return false end
    return true
end

-- the common part: search text (name and materials), level and skill range
local function Keep(name, mats, lvl, skill)
    local s = f.search
    if s and s ~= "" then
        local hay = ((name or "") .. "\n" .. (mats or "")):lower()
        if not hay:find(s, 1, true) then return false end
    end
    local F = FS()
    if not InRange(lvl, F.lvlMin, F.lvlMax) then return false end
    if not InRange(skill, F.skMin, F.skMax) then return false end
    return true
end

-- Learn tab: source letters ("TVDQO"), binding of the recipe item, new in Forever
local function LearnKeep(ways, d)
    local any = false
    for c in ways:gmatch(".") do
        if Flt("src" .. c) then any = true; break end
    end
    if not any then return false end
    local bind = d and d[13]
    if bind == 1 and not Flt("bop") then return false end
    if bind == 2 and not Flt("boe") then return false end
    if Flt("newOnly") and not (d and d[22]) then return false end
    return true
end
local function WaysOf(d, trainer)
    local w = trainer and "T" or ""
    if d then
        local dw = (d[14] or ""):gsub("A", "")
        w = w .. dw
        if d[18] then w = w .. "O" end
        if d[15] and not w:find("V", 1, true) then w = w .. "V" end
        if (d[16] or d[17]) and not w:find("D", 1, true) then w = w .. "D" end
        if d[19] and not w:find("Q", 1, true) then w = w .. "Q" end
    end
    if w == "" then w = "T" end
    return w
end

-- how many filter settings differ from the default (number on the Filter button)
local FILTER_KEYS = {
    learn = { "srcT", "srcV", "srcD", "srcQ", "srcO", "boe", "bop", "newOnly" },
    gold = { "profitOnly", "goldSort", "goldView", "goldGroup" },
    skill = { "skHave", "skKnownPrice", "skView" },
}
local function ActiveFilters(tab)
    local n = 0
    for _, k in ipairs(FILTER_KEYS[tab] or {}) do
        if Flt(k) ~= FILTER_DEFAULT[k] and not (FILTER_DEFAULT[k] == nil and Flt(k) == false) then n = n + 1 end
    end
    local F = FS()
    if F.lvlMin or F.lvlMax then n = n + 1 end
    if F.skMin or F.skMax then n = n + 1 end
    return n
end


-- (the bar's own helpers live in a do-block: Lua allows only 200 locals in a file)
local search, fmenu, UpdateFilterBar
do
-- Search and filter bar under the tabs (8 Dec 2026, Andreas: look of ForeverRecipes)
local SCROLL_TOP_PLAIN, SCROLL_TOP_BAR = -70, -126
local fbar = CreateFrame("Frame", nil, f)
fbar:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -66)
fbar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -66)
fbar:SetHeight(56)
local fline = fbar:CreateTexture(nil, "ARTWORK")
fline:SetPoint("BOTTOMLEFT", 2, 0); fline:SetPoint("BOTTOMRIGHT", -2, 0); fline:SetHeight(1)
fline:SetColorTexture(1, 0.82, 0, 0.25)

local searchTimer
search = CreateFrame("EditBox", "FieldkitSearchBox", fbar, "SearchBoxTemplate")
search:SetPoint("TOPLEFT", fbar, "TOPLEFT", 6, -4)
search:SetPoint("RIGHT", fbar, "RIGHT", -104, 0)
search:SetHeight(22)
search:SetAutoFocus(false)
if search.Instructions then search.Instructions:SetText(T("SEARCH_HINT", "Search recipes and materials")) end
search:HookScript("OnTextChanged", function(self)
    local t = (self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if t == f.search or (t == "" and not f.search) then return end
    f.search = t ~= "" and t or nil
    if searchTimer then searchTimer:Cancel() end
    searchTimer = C_Timer.NewTimer(0.25, function()
        searchTimer = nil
        FieldkitScroll:SetVerticalScroll(0)
        if Refresh then Refresh() end
    end)
end)
search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

-- Back after jumping from a material to its recipe (plan item 12)
local backBtn = CreateFrame("Button", nil, fbar, "UIPanelButtonTemplate")
backBtn:SetSize(70, 22)
backBtn:SetPoint("TOPLEFT", fbar, "TOPLEFT", 2, -4)
backBtn:SetText(T("BACK", "Back"))
backBtn:SetScript("OnClick", function() if f.GoBack then f.GoBack() end end)
backBtn:Hide()
f.back = {}

local fbtn = CreateFrame("Button", nil, fbar, "UIPanelButtonTemplate")
fbtn:SetSize(94, 22)
fbtn:SetPoint("TOPRIGHT", fbar, "TOPRIGHT", -2, -4)
fbtn.arrow = fbtn:CreateTexture(nil, "OVERLAY")
fbtn.arrow:SetSize(12, 12)
fbtn.arrow:SetPoint("RIGHT", -8, 0)
fbtn.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")

-- tooltips (plan item 18)
local function Tip(w, title, text)
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(title, 1, 1, 1)
        GameTooltip:AddLine(text, 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end
Tip(search, T("FLT_SEARCH", "Search"), T("TIP_SEARCH", "Finds recipes by name and by material, in this tab."))
Tip(fbtn, T("FLT_BUTTON", "Filter"), T("TIP_FILTER", "What this tab shows and in which order. The number counts the active filters."))
Tip(backBtn, T("BACK", "Back"), T("TIP_BACK", "Back to where you were before the jump to a recipe."))

-- number boxes for the ranges; empty = no limit
local function RangeBox(key, hint, x, anchor)
    local e = CreateFrame("EditBox", nil, fbar, "InputBoxTemplate")
    e:SetSize(34, 20)
    e:SetAutoFocus(false)
    e:SetNumeric(true)
    e:SetMaxLetters(3)
    e:SetJustifyH("CENTER")
    e:SetPoint("LEFT", anchor, "RIGHT", x, 0)
    e.hint = e:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    e.hint:SetPoint("CENTER")
    e.hint:SetText(hint)
    e.key = key
    e:SetScript("OnTextChanged", function(self, user)
        local n = tonumber(self:GetText() or "")
        self.hint:SetShown(not n)
        if not user then return end
        FS()[key] = n
        if Refresh then Refresh() end
    end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return e
end
local lvLabel = fbar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
lvLabel:SetPoint("TOPLEFT", fbar, "TOPLEFT", 8, -36)
lvLabel:SetText(T("FLT_LEVEL", "Level"))
local lvMin = RangeBox("lvlMin", "1", 10, lvLabel)
local lvDash = fbar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
lvDash:SetPoint("LEFT", lvMin, "RIGHT", 4, 0); lvDash:SetText("-")
local lvMax = RangeBox("lvlMax", "60", 10, lvDash)
local skLabel = fbar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
skLabel:SetPoint("LEFT", lvMax, "RIGHT", 22, 0)
skLabel:SetText(T("FLT_SKILL", "Skill"))
local skMin = RangeBox("skMin", "1", 10, skLabel)
local skDash = fbar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
skDash:SetPoint("LEFT", skMin, "RIGHT", 4, 0); skDash:SetText("-")
local skMax = RangeBox("skMax", "300", 10, skDash)
local rangeBoxes = { lvMin, lvMax, skMin, skMax }
for _, e in ipairs({ lvMin, lvMax }) do Tip(e, T("FLT_LEVEL", "Level"), T("TIP_LEVEL", "Level needed to use the item made. Empty = no limit.")) end
for _, e in ipairs({ skMin, skMax }) do Tip(e, T("FLT_SKILL", "Skill"), T("TIP_SKILL", "Skill at which you learn the recipe. Empty = no limit.")) end

-- Welcome page on the first start (plan item 14)
local welcome = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
welcome:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -66)
welcome:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -10, 10)
welcome:SetFrameLevel(f:GetFrameLevel() + 20)
welcome:EnableMouse(true)
local wbg = welcome:CreateTexture(nil, "BACKGROUND")
wbg:SetAllPoints()
wbg:SetColorTexture(0.06, 0.06, 0.06, 1)
welcome:Hide()
local wTitle = welcome:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
wTitle:SetPoint("TOP", 0, -24)
wTitle:SetText(T("WELCOME_TITLE", "Welcome to Fieldkit"))
local wText = welcome:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
wText:SetPoint("TOPLEFT", 26, -64)
wText:SetPoint("TOPRIGHT", -26, -64)
wText:SetJustifyH("LEFT")
wText:SetSpacing(4)
local wOk = CreateFrame("Button", nil, welcome, "UIPanelButtonTemplate")
wOk:SetSize(150, 26)
wOk:SetPoint("BOTTOM", welcome, "BOTTOM", -80, 30)
wOk:SetText(T("WELCOME_GO", "Let's go"))
wOk:SetScript("OnClick", function()
    db.settings.welcomed = true
    welcome:Hide()
    Refresh()
end)
local wInfo = CreateFrame("Button", nil, welcome, "UIPanelButtonTemplate")
wInfo:SetSize(150, 26)
wInfo:SetPoint("BOTTOM", welcome, "BOTTOM", 80, 30)
wInfo:SetText(T("BTN_INFO", "Info"))
wInfo:SetScript("OnClick", function() if ns.ToggleInfo then ns.ToggleInfo("start") end end)
f.ShowWelcome = function(on)
    if on == false then welcome:Hide(); return end
    wText:SetText(T("WELCOME_TEXT", "Fieldkit tells you what your professions are good for right now."))
    welcome:Show()
end

-- "x hidden by filters" on the right of the range row
local hiddenFs = fbar:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hiddenFs:SetPoint("RIGHT", fbar, "TOPRIGHT", -6, -46)
hiddenFs:SetJustifyH("RIGHT")

-- Filter menu: own panel (no Blizzard menu code, no taint)
fmenu = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
fmenu:SetFrameStrata("DIALOG")
fmenu:SetPoint("TOPLEFT", fbtn, "TOPRIGHT", 6, 4)
fmenu:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
if fmenu.SetBackdropColor then fmenu:SetBackdropColor(0.05, 0.05, 0.05, 0.97) end
fmenu:EnableMouse(true)
fmenu:Hide()
fmenu.items = {}

local FILTER_MENU = {
    learn = {
        { head = "FLT_SOURCE", d = "Source" },
        { id = "srcT", l = "CHIP_TRAINER", d = "Trainer" },
        { id = "srcV", l = "CHIP_VENDOR", d = "Vendor" },
        { id = "srcD", l = "CHIP_DROP", d = "Drop" },
        { id = "srcQ", l = "CHIP_QUEST", d = "Quest" },
        { id = "srcO", l = "CHIP_OBJECT", d = "Chest" },
        { head = "FLT_RECIPE", d = "Recipe item" },
        { id = "boe", l = "FLT_BOE", d = "Tradeable (BoE)" },
        { id = "bop", l = "FLT_BOP", d = "Bind on pickup (BoP)" },
        { id = "newOnly", l = "FLT_NEW", d = "Only new in Forever" },
    },
    skill = {
        { head = "FLT_VIEW", d = "View" },
        { radio = "skView", v = "buy", l = "FLT_SK_BUY", d = "Buy everything (fast)" },
        { radio = "skView", v = "gather", l = "FLT_SK_GATHER", d = "Gather what I can myself" },
        { head = "FLT_SHOW", d = "Show only" },
        { id = "skHave", l = "FLT_SKHAVE", d = "Materials all in my bags" },
        { id = "skKnownPrice", l = "FLT_SKPRICE", d = "Only with known prices" },
    },
    gold = {
        { head = "FLT_VIEW", d = "View" },
        { radio = "goldView", v = "craft", l = "FLT_V_CRAFT", d = "Profit per craft" },
        { radio = "goldView", v = "skill", l = "FLT_V_SKILL", d = "Cost per skill point" },
        { head = "FLT_SHOW", d = "Show only" },
        { id = "profitOnly", l = "FLT_PROFIT", d = "Only with profit" },
        { head = "FLT_SORTBY", d = "Sort by" },
        { radio = "goldSort", v = "profit", l = "FLT_S_PROFIT", d = "Profit" },
        { radio = "goldSort", v = "pct", l = "FLT_S_PCT", d = "Profit in %" },
        { radio = "goldSort", v = "sell", l = "FLT_S_SELL", d = "Sale price" },
        -- 11 Dec 2026 (Andreas): by profession, or one list of all professions, most gold first
        { head = "FLT_GROUP", d = "Arrange" },
        { radio = "goldGroup", v = "prof", l = "FLT_G_PROF", d = "By profession" },
        { radio = "goldGroup", v = "all", l = "FLT_G_ALL", d = "All professions together" },
    },
}

local function MenuItem(i)
    local it = fmenu.items[i]
    if it then return it end
    it = CreateFrame("CheckButton", nil, fmenu, "UICheckButtonTemplate")
    it:SetSize(22, 22)
    it.label = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    it.label:SetPoint("LEFT", it, "RIGHT", 2, 0)
    it.head = fmenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    -- 11 Dec 2026 (Andreas): ticks wait for "Apply"
    it:SetScript("OnClick", function(self)
        local d = self.def
        if d.radio then
            fmenu.pending[d.radio] = d.v
        else
            fmenu.pending[d.id] = self:GetChecked() and true or false
        end
        fmenu.Build()
    end)
    fmenu.items[i] = it
    return it
end

fmenu.pending = {}
-- what a tick shows: not applied yet, else the saved filter
local function Pending(id)
    local v = fmenu.pending[id]
    if v ~= nil then return v end
    return Flt(id)
end

-- Reset ticks the defaults; like every tick it counts only after "Apply"
local reset = CreateFrame("Button", nil, fmenu, "UIPanelButtonTemplate")
reset:SetSize(100, 20)
reset:SetText(T("FLT_RESET", "Reset"))
reset:SetScript("OnClick", function()
    for _, k in ipairs(FILTER_KEYS[f.tab] or {}) do
        local v = FILTER_DEFAULT[k]
        if v == nil then v = false end
        fmenu.pending[k] = v
    end
    fmenu.doReset = true
    fmenu.Build()
end)

local apply = CreateFrame("Button", nil, fmenu, "UIPanelButtonTemplate")
apply:SetSize(100, 20)
apply:SetText(T("FLT_APPLY", "Apply"))
apply:SetPoint("LEFT", reset, "RIGHT", 6, 0)
apply:SetScript("OnClick", function()
    local F = FS()
    for k, v in pairs(fmenu.pending) do
        if v == FILTER_DEFAULT[k] or (v == false and FILTER_DEFAULT[k] == nil) then F[k] = nil else F[k] = v end
    end
    if fmenu.doReset then
        F.lvlMin, F.lvlMax, F.skMin, F.skMax = nil, nil, nil, nil
        search:SetText("")
        f.search = nil
    end
    wipe(fmenu.pending)
    fmenu.doReset = nil
    fmenu:Hide()
    FieldkitScroll:SetVerticalScroll(0)
    if Refresh then Refresh() end
    if UpdateFilterBar then UpdateFilterBar() end
end)

function fmenu.Build()
    fmenu.tab = f.tab
    local defs = FILTER_MENU[f.tab] or {}
    local y, w = -10, 150
    for i, d in ipairs(defs) do
        local it = MenuItem(i)
        it.def = d
        it.head:Hide(); it:Hide()
        if d.head then
            if i > 1 then y = y - 4 end
            it.head:ClearAllPoints()
            it.head:SetPoint("TOPLEFT", fmenu, "TOPLEFT", 12, y - 2)
            it.head:SetText(T(d.head, d.d))
            it.head:Show()
            y = y - 18
        else
            it:ClearAllPoints()
            it:SetPoint("TOPLEFT", fmenu, "TOPLEFT", 10, y)
            it.label:SetText(T(d.l, d.d))
            if d.radio then
                it:SetChecked(Pending(d.radio) == d.v)
            else
                it:SetChecked(Pending(d.id) and true or false)
            end
            it:Show()
            w = math.max(w, it.label:GetStringWidth() + 48)
            y = y - 22
        end
    end
    for i = #defs + 1, #fmenu.items do fmenu.items[i]:Hide(); fmenu.items[i].head:Hide() end
    reset:ClearAllPoints()
    reset:SetPoint("TOPLEFT", fmenu, "TOPLEFT", 12, y - 6)
    fmenu:SetSize(math.max(w, 230), -y + 36)
    if UpdateFilterBar then UpdateFilterBar() end
end

fbtn:SetScript("OnClick", function()
    if fmenu:IsShown() then fmenu:Hide() else wipe(fmenu.pending); fmenu.doReset = nil; fmenu.Build(); fmenu:Show() end
end)
-- closed without "Apply": the ticks are forgotten
fmenu:HookScript("OnHide", function() wipe(fmenu.pending); fmenu.doReset = nil end)
fbar:SetScript("OnHide", function() fmenu:Hide() end)

-- Colour legend at the bottom (plan item 16), one line per tab
local legend = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
legend:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 18, 14)
legend:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 14)
legend:SetJustifyH("LEFT")
local legendLine = f:CreateTexture(nil, "ARTWORK")
legendLine:SetPoint("BOTTOMLEFT", legend, "TOPLEFT", -2, 4)
legendLine:SetPoint("BOTTOMRIGHT", legend, "TOPRIGHT", 2, 4)
legendLine:SetHeight(1)
legendLine:SetColorTexture(1, 0.82, 0, 0.25)
local function LegendText()
    local t = f.tab
    if t == "learn" then
        local c = "  |cffffd100" .. T("CHIP_TRAINER", "Trainer") .. "|r |cff40c0ff" .. T("CHIP_VENDOR", "Vendor")
            .. "|r |cffff8040" .. T("CHIP_DROP", "Drop") .. "|r |cffc080ff" .. T("CHIP_QUEST", "Quest")
            .. "|r |cffc0a060" .. T("CHIP_OBJECT", "Chest") .. "|r"
        return T("LEG_LEARN", "|cff40ff40learn now|r  |cffffd100soon|r  |cffff8040next rank|r   ") .. c
    elseif t == "gold" then
        if Flt("goldView") == "skill" then
            return T("LEG_SKILL", "|cffffd100cost per skill point|r  |cffff8040a material has no price|r  % = chance")
        end
        return T("LEG_GOLD", "|cff40ff40profit|r  |cffff4040loss|r  |cff808080old price|r     |cff40ff40piece|r/|cffffd100stack|r")
    end
end

UpdateFilterBar = function()
    local on = f.tab ~= "overview"
    fbar:SetShown(on)
    if not on then fmenu:Hide() end
    -- 8 Dec 2026 (Andreas): the legend line was not clear, taken out
    local leg = nil
    legend:SetText(leg or "")
    legend:SetShown(leg and true or false)
    legendLine:SetShown(leg and true or false)
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 16, on and SCROLL_TOP_BAR or SCROLL_TOP_PLAIN)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, leg and 34 or 16)
    if not on then return end
    local hasBack = #f.back > 0
    backBtn:SetShown(hasBack)
    search:ClearAllPoints()
    search:SetPoint("TOPLEFT", fbar, "TOPLEFT", hasBack and 82 or 6, -4)
    search:SetPoint("RIGHT", fbar, "RIGHT", -104, 0)
    search:SetHeight(22)
    local n = ActiveFilters(f.tab)
    fbtn:SetText(n > 0 and (T("FLT_BUTTON", "Filter") .. " (" .. n .. ")") or T("FLT_BUTTON", "Filter"))
    if fbtn:GetFontString() then
        fbtn:GetFontString():ClearAllPoints()
        fbtn:GetFontString():SetPoint("CENTER", -6, 0)
    end
    local F = FS()
    for _, e in ipairs(rangeBoxes) do
        if not e:HasFocus() then
            local v = F[e.key]
            e:SetText(v and tostring(v) or "")
            e.hint:SetShown(not v)
        end
    end
    local hid = f.hidden or 0
    hiddenFs:SetText(hid > 0 and T("FLT_HIDDEN", "%d hidden by filter"):format(hid) or "")
end
end -- filter bar

-- Rows: plain text lines, or recipe rows with a count on the right and a tooltip
local rowPool = {}

local function RowOnEnter(self)
    local e = self.entry
    if not e or not e.rate then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local shown = false
    if e.link then
        shown = pcall(GameTooltip.SetHyperlink, GameTooltip, e.link)
    end
    if not shown then GameTooltip:SetText(e.name or "") end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
    for _, l in ipairs(e.rate.lines) do
        if l.left then
            -- 0.6.0: label left in gold, value right
            GameTooltip:AddDoubleLine(l.left, l.right or "", 1, 0.82, 0, 1, 1, 1)
        else
            GameTooltip:AddLine(l[1], l[2], l[3], l[4], true)
        end
    end
    if e.key and ns.L then
        if e.tracked then GameTooltip:AddLine(LIST_MARK .. " " .. ns.L.ON_LIST_TRACKED, 0.25, 1, 0.25, true) end
        if e.pinned then GameTooltip:AddLine(LIST_MARK .. " " .. ns.L.ON_LIST_PINNED, 0.25, 1, 0.25, true) end
        GameTooltip:AddLine(ns.L.PIN_HINT, 0.5, 0.75, 1, true)
    end
    if e.reagentLines then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(T("MAKE_NOW", "You can make %d now. In your bags:"):format(tonumber(e.count) or 0), 1, 0.82, 0)
        for _, l in ipairs(e.reagentLines) do
            GameTooltip:AddLine(l[1], l[2], l[3], l[4])
        end
    end
    GameTooltip:Show()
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
                if list.SelectRecipe and pcall(list.SelectRecipe, list, info, true) then return true end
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

local Navigate -- set below: a material was clicked (jump to the recipe that makes it)

local function RowOnClick(self, button)
    local e = self.entry
    if not e then return end
    -- profession headers fold and unfold (8 Dec 2026)
    if e.foldProf then
        char.foldProf = char.foldProf or {}
        char.foldProf[e.foldProf] = not char.foldProf[e.foldProf] or nil
        Refresh()
        return
    end
    if e.mat then
        if button == "LeftButton" and Navigate then Navigate(e) end
        return
    end
    if e.heading then return end
    if e.ovKey then
        local def = D.PROFS[e.ovKey]
        f.tab = (def and def.gather) and "gold" or "learn"
        if f.selected and f.selected ~= e.ovKey then f.selected = e.ovKey end
        if char.foldProf then char.foldProf[e.ovKey] = nil end
        f.jumpTo = "prof:" .. e.ovKey
        Refresh()
        return
    end
    if e.fold then
        f.openOther = f.openOther or {}
        f.openOther[e.fold] = not f.openOther[e.fold] or nil
        Refresh()
        return
    end
    if button == "RightButton" and e.way and not IsShiftKeyDown() then
        ClearWaypoint()
        return
    end
    if button == "RightButton" then
        -- shift + right-click: put the recipe on the gathering list or take it off (0.4.0)
        if IsShiftKeyDown() and e.key and ns.Gather then
            ns.Gather.TogglePin(e.key, e.name)
            Refresh()
        end
        return
    end
    if IsModifiedClick and IsModifiedClick("CHATLINK") and e.link and e.link:find("|H", 1, true) then
        if ChatEdit_InsertLink then ChatEdit_InsertLink(e.link) end
        return
    end
    if e.way then
        SetWaypoint(e.way)
        return
    end
    -- Useful tab: a click opens the materials below the recipe (and selects it in Blizzard's window)
    if e.expand then
        f.expanded = (f.expanded ~= e.expand) and e.expand or nil
        Refresh()
    end
    if InCombatLockdown() or e.learn then return end
    if not OpenRecipeInBlizzard(e) and not e.expand then
        Print(T("OPEN_PROF", "Open the %s window to make %s."):format(e.profName or "?", e.name or "?"))
    end
end

-- 0.6.0: star (gathering list), skill bar and source chips in a row
local STAR_TEX = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"
local CHIP_COLOR = { T = "ffd100", V = "40c0ff", D = "ff8040", Q = "c080ff", O = "c0a060" }
local BAR_COLORS = { { 1, 0.5, 0.25 }, { 1, 1, 0 }, { 0.25, 0.75, 0.25 }, { 0.5, 0.5, 0.5 } }

local function ChipOnEnter(self)
    local c = self.chip
    if not c then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    for i, l in ipairs(c.lines or {}) do
        if i == 1 then GameTooltip:SetText(l[1], l[2], l[3], l[4]) else GameTooltip:AddLine(l[1], l[2], l[3], l[4], true) end
    end
    GameTooltip:AddLine(T("SRC_CHIP_HINT", "Click: open the list."), 0.5, 0.75, 1, true)
    if c.way then GameTooltip:AddLine(T("SRC_BTN_HINT2", "Right-click: Arrow to the nearest one."), 0.5, 0.75, 1, true) end
    GameTooltip:Show()
end
local function ChipOnClick(self, button)
    local c = self.chip
    if not c then return end
    -- 10 Dec 2026: click opens the list (Sources.lua), right-click sets the Arrow
    if button ~= "RightButton" and ns.Sources and ns.Sources.Open(c.key, c.spell, c.kind, f) then return end
    if c.way then SetWaypoint(c.way) end
end
local function GetChip(row, i)
    row.chipPool = row.chipPool or {}
    local b = row.chipPool[i]
    if b then return b end
    b = CreateFrame("Button", nil, row)
    b:SetHeight(12)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.line = b:CreateTexture(nil, "ARTWORK")
    b.line:SetPoint("BOTTOMLEFT"); b.line:SetPoint("BOTTOMRIGHT"); b.line:SetHeight(1)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER", 0, 0)
    local font, size = b.text:GetFont()
    if font and size then b.text:SetFont(font, math.max(8, size - 1)) end
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnEnter", ChipOnEnter)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnClick", ChipOnClick)
    row.chipPool[i] = b
    return b
end
local function Hex(c) return tonumber(c:sub(1, 2), 16) / 255, tonumber(c:sub(3, 4), 16) / 255, tonumber(c:sub(5, 6), 16) / 255 end

local function LayoutBar(row, bar, width)
    if not row.bar then
        row.bar = CreateFrame("Frame", nil, row)
        row.bar:SetHeight(4)
        row.bar.bg = row.bar:CreateTexture(nil, "BACKGROUND")
        row.bar.bg:SetAllPoints()
        row.bar.bg:SetColorTexture(0, 0, 0, 0.6)
        row.bar.seg = {}
        for i = 1, 4 do
            local t = row.bar:CreateTexture(nil, "ARTWORK")
            t:SetColorTexture(BAR_COLORS[i][1], BAR_COLORS[i][2], BAR_COLORS[i][3], 0.9)
            row.bar.seg[i] = t
        end
        row.bar.mark = row.bar:CreateTexture(nil, "OVERLAY")
        row.bar.mark:SetColorTexture(1, 1, 1, 1)
        row.bar.mark:SetSize(2, 8)
    end
    local o, y, g, gr, rank = bar[1], bar[2], bar[3], bar[4], bar[5]
    local lo = o
    local hi = gr + math.max(5, (gr - o) * 0.15)
    local span = math.max(1, hi - lo)
    local function X(v) return math.max(0, math.min(width, (v - lo) / span * width)) end
    local edges = { o, y, g, gr, hi }
    for i = 1, 4 do
        local t = row.bar.seg[i]
        local x1, x2 = X(edges[i]), X(edges[i + 1])
        t:ClearAllPoints()
        if x2 - x1 >= 0.5 then
            t:SetPoint("TOPLEFT", row.bar, "TOPLEFT", x1, 0)
            t:SetSize(x2 - x1, 4)
            t:Show()
        else
            t:Hide()
        end
    end
    row.bar:SetWidth(width)
    row.bar.mark:ClearAllPoints()
    row.bar.mark:SetPoint("CENTER", row.bar, "LEFT", X(rank), 0)
    row.bar:Show()
end

local function GetRow(i)
    local row = rowPool[i]
    if row then return row end
    row = CreateFrame("Button", nil, content)
    row:SetWidth(RW())
    row.fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.fs:SetJustifyH("LEFT")
    row.fs:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.cnt = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.cnt:SetJustifyH("RIGHT")
    row.cnt:SetWidth(34)
    row.cnt:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
    row.hl = row:CreateTexture(nil, "HIGHLIGHT")
    row.hl:SetAllPoints()
    row.hl:SetColorTexture(1, 1, 1, 0.08)
    -- 13 Dec 2026: ">" on rows that lead somewhere (overview: profession -> its tab); gold on hover
    row.go = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.go:SetPoint("TOPRIGHT", row.cnt, "TOPLEFT", -2, 0)
    row.go:SetText(">")
    row.go:Hide()
    -- gold line under a profession heading (8 Dec 2026)
    row.uline = row:CreateTexture(nil, "ARTWORK")
    row.uline:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 1)
    row.uline:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 1)
    row.uline:SetHeight(1)
    row.uline:SetColorTexture(1, 0.82, 0, 0.6)
    row.uline:Hide()
    row.star = CreateFrame("Button", nil, row)
    row.star:SetSize(11, 11)
    row.star:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    row.star.tex = row.star:CreateTexture(nil, "ARTWORK")
    row.star.tex:SetAllPoints()
    row.star.tex:SetTexture(STAR_TEX)
    -- star = on the gathering list, the same as Blizzard's "Track recipe" box (7 Dec 2026):
    -- a click ticks or unticks that box; without a recipe ID Fieldkit pins it itself
    row.star:SetScript("OnClick", function(self)
        local e = row.entry
        if not (e and e.key and e.name and ns.Gather) then return end
        local T = C_TradeSkillUI
        if e.tracked or e.pinned then
            if e.tracked and e.recipeID and T and T.SetRecipeTracked then TrackRecipe(e.recipeID, false) end
            if e.pinned then ns.Gather.TogglePin(e.key, e.name) end
        else
            ns.Gather.Add(e.key, { recipeID = e.recipeID, name = e.name })
        end
        Refresh()
        C_Timer.After(0.3, function() if f:IsShown() then Refresh() end end)
    end)
    row.star:SetScript("OnEnter", function(self)
        local e = row.entry
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(e and (e.pinned or e.tracked) and T("STAR_TIP_ON", "On the gathering list. Click: take it off.")
            or T("STAR_TIP_OFF", "Click: put it on the gathering list."), 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    row.star:SetScript("OnLeave", GameTooltip_Hide)
    row.side = CreateFrame("Frame", nil, row)
    row.side:SetSize(12, 12)
    row.side.tex = row.side:CreateTexture(nil, "ARTWORK")
    row.side.tex:SetAllPoints()
    row.side.tex:SetTexCoord(0, 0.59375, 0, 0.59375)
    row.side:EnableMouse(true)
    row.side:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.title or "", 1, 1, 1)
        if self.mine then GameTooltip:AddLine(T("FACTION_TIP_MINE", ""), 0.8, 0.8, 0.8, true) end
        GameTooltip:Show()
    end)
    row.side:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnEnter", RowOnEnter)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", RowOnClick)
    row:SetScript("OnLeave", GameTooltip_Hide)
    -- after SetScript (it would drop the hooks): brighter row and gold ">" while the mouse is on it
    row:HookScript("OnEnter", function(self)
        if self.go:IsShown() then self.go:SetTextColor(1, 0.82, 0); self.hl:SetColorTexture(1, 1, 1, 0.15) end
    end)
    row:HookScript("OnLeave", function(self)
        self.go:SetTextColor(0.6, 0.6, 0.6); self.hl:SetColorTexture(1, 1, 1, 0.08)
    end)
    rowPool[i] = row
    return row
end

local function RenderLines(lines)
    local y = 0
    for i, e in ipairs(lines) do
        local row = GetRow(i)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        local h
        if type(e) == "table" then
            row.entry = e
            e.y = y
            local cw = e.countWidth or 34 -- wider for money (Gold tab)
            local left = e.star and 14 or 0
            row.cnt:SetWidth(cw)
            -- Useful tab: numbers centred under the heading "possible" (8 Dec 2026)
            row.cnt:SetJustifyH(e.countCenter and "CENTER" or "RIGHT")
            -- the heading word in the same size as the profession name
            row.cnt:SetFontObject((e.foldProf or e.heading) and GameFontHighlightSmall or GameFontNormal)
            row.fs:ClearAllPoints()
            row.fs:SetPoint("TOPLEFT", row, "TOPLEFT", left, 0)
            row:SetWidth(RW())
            row.fs:SetWidth(RW() - 6 - cw - left)
            row.fs:SetText(e.text)
            row.cnt:SetText("|cff" .. (e.countColor or "ffffff") .. (e.count or 0) .. "|r")
            row.go:SetShown(e.ovKey and true or false)
            row.go:SetTextColor(0.6, 0.6, 0.6)
            row:EnableMouse(true)
            -- star: on the gathering list (pinned) bright, else dim
            if e.star and e.key then
                local on = e.pinned or e.tracked
                row.star.tex:SetDesaturated(not on)
                row.star:SetAlpha(on and 1 or 0.35)
                row.star:Show()
            else
                row.star:Hide()
            end
            h = math.max(row.fs:GetStringHeight(), 12)
            local indent = left + 10
            if e.bar then
                LayoutBar(row, e.bar, RW() - 6 - cw - indent - 4)
                row.bar:ClearAllPoints()
                row.bar:SetPoint("TOPLEFT", row, "TOPLEFT", indent, -(h + 2))
                h = h + 7
            elseif row.bar then
                row.bar:Hide()
            end
            -- skill bar of a profession (overview), the same as in the settings window
            if e.progress then
                if not row.prog then
                    row.prog = CreateFrame("Frame", nil, row)
                    row.prog:SetHeight(6)
                    local bg = row.prog:CreateTexture(nil, "BACKGROUND")
                    bg:SetAllPoints()
                    bg:SetColorTexture(0, 0, 0, 0.55)
                    row.prog.fill = row.prog:CreateTexture(nil, "ARTWORK")
                    row.prog.fill:SetPoint("TOPLEFT"); row.prog.fill:SetPoint("BOTTOMLEFT")
                end
                local w = RW() - 6 - cw - indent - 4
                local rk, mx = e.progress[1] or 0, e.progress[2] or 0
                local frac = mx > 0 and math.min(1, rk / mx) or 0
                row.prog:SetWidth(w)
                row.prog.fill:SetWidth(math.max(1, w * frac))
                if mx > 0 and rk >= mx then row.prog.fill:SetColorTexture(0.95, 0.75, 0.2, 0.95)
                else row.prog.fill:SetColorTexture(0.25, 0.75, 0.3, 0.95) end
                row.prog.fill:SetShown(frac > 0)
                row.prog:ClearAllPoints()
                row.prog:SetPoint("TOPLEFT", row, "TOPLEFT", indent, -(h + 3))
                row.prog:Show()
                h = h + 9
            elseif row.prog then
                row.prog:Hide()
            end
            local n = 0
            if e.chips and #e.chips > 0 then
                local x = indent
                local maxX = RW() - 10
                for k, c in ipairs(e.chips) do
                    local b = GetChip(row, k)
                    b.chip = c
                    b.text:SetText(c.label)
                    local r, g, bl = Hex(CHIP_COLOR[c.kind] or "ffffff")
                    b.text:SetTextColor(r, g, bl)
                    b.bg:SetColorTexture(r, g, bl, 0.15)
                    b.line:SetColorTexture(r, g, bl, 0.8)
                    b:SetWidth(math.floor(b.text:GetStringWidth() + 10))
                    if x > indent and x + b:GetWidth() > maxX then
                        -- next chip line
                        x = indent
                        h = h + 14
                    end
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", row, "TOPLEFT", x, -(h + 1))
                    b:Show()
                    x = x + b:GetWidth() + 4
                    n = k
                end
                if e.side then
                    row.side.tex:SetTexture(e.side == "H" and "Interface\\TargetingFrame\\UI-PVP-Horde" or "Interface\\TargetingFrame\\UI-PVP-Alliance")
                    row.side.title = e.side == "H" and T("FACTION_H", "Horde only") or T("FACTION_A", "Alliance only")
                    row.side.mine = (e.side == ((UnitFactionGroup and UnitFactionGroup("player") == "Horde") and "H" or "A"))
                    row.side:ClearAllPoints()
                    row.side:SetPoint("TOPLEFT", row, "TOPLEFT", x, -h)
                    row.side:Show()
                else
                    row.side:Hide()
                end
                h = h + 14
            else
                row.side:Hide()
            end
            for k = n + 1, #(row.chipPool or {}) do row.chipPool[k]:Hide(); row.chipPool[k].chip = nil end
        else
            row.entry = nil
            row.fs:ClearAllPoints()
            row.fs:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
            row:SetWidth(RW())
            row.fs:SetWidth(RW())
            row.fs:SetText(e)
            row.cnt:SetText("")
            row.go:Hide()
            row:EnableMouse(false)
            row.star:Hide()
            row.side:Hide()
            if row.bar then row.bar:Hide() end
            if row.prog then row.prog:Hide() end
            for k = 1, #(row.chipPool or {}) do row.chipPool[k]:Hide(); row.chipPool[k].chip = nil end
            h = math.max(row.fs:GetStringHeight(), 12)
        end
        h = h + 3
        local ul = type(e) == "table" and (e.foldProf or e.heading)
        if ul then h = h + 2 end
        row.uline:SetShown(ul and true or false)
        row:SetHeight(h)
        row:Show()
        y = y + h
    end
    for i = #lines + 1, #rowPool do
        rowPool[i]:Hide()
        rowPool[i].entry = nil
    end
    content:SetHeight(math.max(y, 10))
end

------------------------------------------------------------
-- Tab contents
------------------------------------------------------------
local GREY, GOLD = "|cff999999", "|cffffd100"

-- Overview (8 Dec 2026, cleaned up like the other tabs): crafting and gathering professions
-- under gold headings, skill centred in a column, a skill bar like in the settings window,
-- one grey info line. A click leads to "Useful" (gathering: "Gold") for that profession.
local RANK_BY_MAX = { [75] = "Apprentice", [150] = "Journeyman", [225] = "Expert", [300] = "Artisan" }
local function OverviewLines()
    local lines = { GREY .. T("OV_HELP", "Your professions with skill and rank. Click a profession: what it is good for.") .. "|r", " " }
    local any = false
    for _, gather in ipairs({ false, true }) do
        local headed = false
        for _, key in ipairs(D.ORDER) do
            local pr = char.profs[key]
            local p = D.PROFS[key]
            if pr and p and (p.gather and true or false) == gather then
                any = true
                if not headed then
                    headed = true
                    lines[#lines + 1] = {
                        text = GOLD .. (gather and T("OV_GATHERING", "Gathering") or T("OV_CRAFTING", "Crafting")) .. "|r",
                        count = T("OV_COL", "Skill"), countColor = "ffd100", countWidth = 64, countCenter = true,
                        heading = true, learn = true,
                    }
                end
                local rank, max = pr.rank or 0, pr.max or 0
                local capped = max > 0 and rank >= max and max < 300
                local rk = RANK_BY_MAX[max]
                local rkName = rk and ((ns.L and ns.L.RANKS and ns.L.RANKS[rk]) or rk) or nil
                local tip = {}
                local info = {}
                local st = f.OvStats and f.OvStats(key, pr) or {}
                if not gather or (st.known or 0) > 0 then
                    info[#info + 1] = T("OV_KNOWN", "%d recipes known"):format(st.known or 0)
                    if (st.make or 0) > 0 then info[#info + 1] = "|cff40ff40" .. T("OV_MAKE", "%d possible now"):format(st.make) .. "|r" end
                end
                if (st.learn or 0) > 0 then info[#info + 1] = "|cffffd100" .. T("OV_LEARN", "%d to learn now"):format(st.learn) .. "|r" end
                if capped then info[#info + 1] = "|cffff8040" .. T("OV_CAP", "Skill cap reached, visit your trainer") .. "|r" end
                tip[#tip + 1] = { left = T("OV_COL", "Skill"), right = rank .. " / " .. max }
                if rkName then tip[#tip + 1] = { left = T("OV_RANK", "Rank"), right = rkName } end
                tip[#tip + 1] = { gather and T("OV_CLICK_G", "Click: what your gathered goods fetch (Gold).")
                    or T("OV_CLICK", "Click: what you can learn next in this profession."), 0.5, 0.75, 1, true }
                lines[#lines + 1] = {
                    text = "|cffffffff" .. pr.name .. "|r" .. (rkName and ("  " .. GREY .. rkName .. "|r") or ""),
                    count = rank .. "/" .. max, countColor = capped and "ff8040" or "ffffff", countWidth = 64, countCenter = true,
                    progress = { rank, max }, ovKey = key, name = pr.name, rate = { lines = tip },
                }
                if #info > 0 then
                    lines[#lines + 1] = "   " .. GREY .. table.concat(info, GREY .. "  \194\183  |r") .. "|r"
                end
                lines[#lines + 1] = " "
            end
        end
    end
    if not any then
        lines[#lines + 1] = GREY .. T("NO_PROFS_FOUND", "No professions found. Learn one at a trainer.") .. "|r"
    end
    return lines
end

local function BagCount(id)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
    return GetItemCount and GetItemCount(id) or 0
end

local function ItemName(id)
    local name
    if C_Item and C_Item.GetItemInfo then name = C_Item.GetItemInfo(id) else name = GetItemInfo(id) end
    return name
end

-- How many can be made right now from the bags, plus the reagent lines for the tooltip
local function Craftable(r)
    if not r.reagents or #r.reagents == 0 then return r.avail or 0, nil end
    local count, lines = math.huge, {}
    for _, rg in ipairs(r.reagents) do
        local have = 0
        for _, id in ipairs(rg.ids) do have = have + BagCount(id) end
        count = math.min(count, math.floor(have / rg.need))
        local name = ItemName(rg.ids[1]) or rg.name or ("item " .. rg.ids[1])
        local ok = have >= rg.need
        lines[#lines + 1] = { name .. ": " .. have .. " / " .. rg.need,
            ok and 0.25 or 1, ok and 1 or 0.3, ok and 0.25 or 0.3 }
    end
    if count == math.huge then count = 0 end
    return count, lines
end


local GROUP_LABEL = { food = "food", potion = "potion", bandage = "bandage" }

-- Among usable consumables of the same kind, only the best stays green
local function RankConsumables(list)
    local best = {}
    for _, x in ipairs(list) do
        if x.rate.state == "up" and x.r.link then
            local c = ns.ConsumableInfo(x.r.link)
            if c then
                x.cons = c
                local b = best[c.group]
                if not b or c.score > b.cons.score then best[c.group] = x end
            elseif x.rate.loading == nil then
                f.loading = true
            end
        end
    end
    for _, x in ipairs(list) do
        local c = x.cons
        if c then
            local b = best[c.group]
            local lines = x.rate.lines
            lines[#lines + 1] = { "Effect: " .. ns.DescribeConsumable(c), 0.7, 0.7, 0.7 }
            if c.score < b.cons.score then
                x.rate.state = "weaker"
                lines[#lines + 1] = { "You can make better " .. GROUP_LABEL[c.group] .. ": " .. b.r.name
                    .. " (" .. ns.DescribeConsumable(b.cons) .. ").", 1, 0.82, 0 }
            else
                lines[#lines + 1] = { "Best " .. GROUP_LABEL[c.group] .. " you can make.", 0.25, 1, 0.25 }
            end
        end
    end
end

-- All known recipes of a profession with rating, craftable count and reagent lines,
-- consumables ranked against each other (shared with the gathering list)
local function RatedList(key)
    local rec = char.recipes[key]
    if not rec or #rec.list == 0 then return nil end
    local list = {}
    for _, r in ipairs(rec.list) do
        local rate = ns.Rate(r.link)
        if rate.loading then f.loading = true end
        local count, reagentLines = Craftable(r)
        list[#list + 1] = { r = r, rate = rate, count = count, reagentLines = reagentLines }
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

-- Profession heading that folds with a click (8 Dec 2026, plan item 11). Returns true when open.
local function ProfHeader(lines, key, title, n, column)
    local closed = char.foldProf and char.foldProf[key]
    lines[#lines + 1] = {
        text = (closed and "|cffffd100+ " or "|cffffd100- ") .. title .. "|r"
            .. (closed and n and ("  " .. GREY .. "(" .. n .. ")|r") or ""),
        -- heading of the number column (8 Dec 2026: "how many can I make")
        count = (not closed and column) or "", countColor = "ffd100", countWidth = column and 64 or nil,
        countCenter = column and true or nil,
        foldProf = key,
    }
    return not closed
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

-- 11 Dec 2026: the "Useful" tab is gone; the recipe list over the profession window
-- (RecipeList.lua) shows the same: stronger (+), gathering list, materials and where they come from.

local LearnLines -- set below
local GoldLines  -- set below
local SkillTabLines -- set below
local CalcProfit -- set below (Gold tab and the box at the profession window)

local function PushState()
    local st = { tab = f.tab, selected = f.selected, expanded = f.expanded, search = f.search,
        scroll = FieldkitScroll:GetVerticalScroll() }
    f.back[#f.back + 1] = st
    if #f.back > 10 then table.remove(f.back, 1) end
end

local function SetSearch(text)
    f.search = (text and text ~= "") and text:lower() or nil
    search:SetText(text or "")
end

Navigate = function(e)
    if e.matKey then
        -- 11 Dec 2026: "your recipe >" leads into the recipe list over the profession window
        local rid
        for _, r in ipairs(char.recipes[e.matKey] and char.recipes[e.matKey].list or {}) do
            if r.name == e.matRecipe then rid = r.recipeID; break end
        end
        if ns.HasProfHost and ns.HasProfHost() and OpenProfKey() == e.matKey and rid then
            if not InCombatLockdown() then OpenRecipeInBlizzard({ name = e.matRecipe, recipeID = rid }) end
            if ns.RecipeList and ns.RecipeList.JumpTo then ns.RecipeList.JumpTo(rid) end
        else
            local def = D.PROFS[e.matKey]
            Print(T("MAT_OPEN_PROF", "You make %s with %s: open that profession."):format(e.matRecipe or "?",
                (def and SpellName(def.spell)) or e.matKey))
        end
    elseif e.matLearn then
        PushState()
        f.tab = "learn"
        if f.selected then f.selected = e.matLearn.key end
        SetSearch(e.name)
        FieldkitScroll:SetVerticalScroll(0)
        Refresh()
    end
end

f.GoBack = function()
    local st = table.remove(f.back)
    if not st then return end
    f.tab, f.selected, f.expanded = st.tab, st.selected, st.expanded
    SetSearch(st.search)
    f.restoreScroll = st.scroll
    Refresh()
end

Refresh = function()
    if not char then return end
    f.hidden = 0
    if f.ShowWelcome and db and not db.settings.welcomed then f.ShowWelcome(true) end
    -- no profession window open (only the spell book's professions tab, or opened on its own):
    -- every tab shows all professions (8 Dec 2026, Andreas)
    if f.selected and ns.HasProfHost and not ns.HasProfHost() then f.selected = nil end
    for i, b in ipairs(tabButtons) do
        if b.id == f.tab then b:Disable() else b:Enable() end
        -- 13 Dec 2026: the Learn tab counts what a trainer teaches you right now, e.g. "Learn (3)"
        if b.id == "learn" then
            local n = 0
            if f.OvStats then
                for key, pr in pairs(char.profs or {}) do
                    if not f.selected or f.selected == key then n = n + (f.OvStats(key, pr).learn or 0) end
                end
            end
            b:SetText(TABS[i].label .. (n > 0 and (" (" .. n .. ")") or ""))
        end
    end
    local lines
    if f.tab == "learn" then
        lines = LearnLines()
    elseif f.tab == "gold" then
        lines = GoldLines()
    elseif f.tab == "skill" then
        lines = SkillTabLines()
    else
        lines = OverviewLines()
    end
    RenderLines(lines)
    -- after a jump to a recipe: scroll it into view; after "Back": the old position
    local target, y = f.jumpTo, f.restoreScroll
    f.jumpTo, f.restoreScroll = nil, nil
    if target then
        for _, e in ipairs(lines) do
            if type(e) == "table" and e.y and (e.expand == target or (e.foldProf and "prof:" .. e.foldProf == target)) then
                y = math.max(0, e.y - 4); break
            end
        end
    end
    if y then
        C_Timer.After(0, function()
            FieldkitScroll:SetVerticalScroll(math.min(y, FieldkitScroll:GetVerticalScrollRange() or 0))
        end)
    end
    if UpdateFilterBar then UpdateFilterBar() end
    if fmenu:IsShown() and fmenu.tab ~= f.tab then wipe(fmenu.pending); fmenu.doReset = nil; fmenu.Build() end
end
f:SetScript("OnShow", function() Refresh() end)

------------------------------------------------------------
-- Learn next: trainer recipes and ranks (data: ForeverDB.net, TrainerData.lua)
-- plus what Fieldkit saw itself at trainers (FieldkitDB.trainerSeen)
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

local function PickTrainers(ids, max)
    local here = PlayerMap()
    -- nearest on your continent first (5 Dec 2026: a trainer you had visited in
    -- Darnassus beat the ones in Stormwind, and no arrow works across continents)
    local pc, px, py = PlayerWorld()
    local seenAt = FieldkitDB.trainerSeen or {}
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
            list[#list + 1] = { id = id, score = score, seen = seen,
                way = { map = mapID, x = x, y = y, name = (mine and mine.name) or (t and t[1]) or ("NPC " .. id) },
                text = ((mine and mine.name) or (t and t[1]) or ("NPC " .. id)) .. ", "
                    .. ZoneName(mapID, t and t[7]) .. string.format(" (%.0f, %.0f)", x, y)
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

-- What Fieldkit saw at trainers for this recipe (by localized name): skill, cost, trainer ids
local function SeenAtTrainers(key, name)
    local skill, cost, ids = nil, nil, {}
    local low = name and name:lower()
    for id, t in pairs(FieldkitDB.trainerSeen or {}) do
        local s = t.services and low and t.services[low]
        if s and (not s.prof or s.prof == key) then
            skill = s.skill or skill
            cost = s.cost or cost
            ids[#ids + 1] = id
        end
    end
    return skill, cost, ids
end

------------------------------------------------------------
-- 0.6.0: skill bar, source chips, faction icon (data: RecipeData.lua)
------------------------------------------------------------
local RDP = ns.RecipeData and ns.RecipeData.profs or {}
local RDN = ns.RecipeData and ns.RecipeData.npcs or {}

-- items a recipe I can still learn makes: itemID -> { key, spell } (built once, data is fixed)
local learnMap
-- numbers for the overview: recipes known, possible now from the bags, trainer recipes to learn now
f.OvStats = function(key, pr)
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

-- lines about the recipe item: binding, reputation, new in Forever
local function DataNotes(e, lines)
    if e[13] == 1 then lines[#lines + 1] = { T("SRC_BIND_BOP", "Recipe binds when picked up."), 1, 0.5, 0.25, true }
    elseif e[13] == 2 or e[13] == 0 then lines[#lines + 1] = { T("SRC_BIND_BOE", "Recipe is tradeable: also at the auction house."), 0.5, 0.75, 1, true } end
    if e[20] then
        local fname
        if GetFactionInfoByID then
            local ok, n = pcall(GetFactionInfoByID, e[20]); if ok then fname = n end
        end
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
            if rate.loading then f.loading = true end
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
    if not (e and e[5]) then return nil end
    return { left = T("SKILLUP", "Skill-up"), right = string.format("|cffff8040%d|r  |cffffff00%d|r  |cff40ff40%d|r  |cff999999%d|r", e[5], e[6], e[7], e[8]) }
end

local function RecipeEntry(key, r, pname, rank, max, fac)
    local name = RecipeName(r)
    local skill, cost, seenIds = SeenAtTrainers(key, name)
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
    local su = SkillupLine(data) or { left = T("SKILLUP", "Skill-up"), right = string.format("|cffffff00%d|r  |cff999999%d|r", r[5], r[6]) }
    lines[#lines + 1] = su
    if est then lines[#lines + 1] = { T("LEARN_EST", "Estimated."), 0.6, 0.6, 0.6, true } end
    if learnAt > max then lines[#lines + 1] = { T("LEARN_NEXTRANK", "Needs the next rank first (your cap is %d)."):format(max), 1, 0.5, 0.25 } end
    local icon = ProfIcon(key)
    -- trainer chip
    local chips = {}
    local pick, total = PickTrainers(ids, 4)
    if #pick > 0 then
        local tl = { { T("TRAINERS", "Trainers:"), 1, 0.82, 0 } }
        for _, p in ipairs(pick) do tl[#tl + 1] = { "  " .. p.text, 0.85, 0.85, 0.85 } end
        if total > #pick then tl[#tl + 1] = { "  " .. T("MORE", "and %d more"):format(total - #pick), 0.6, 0.6, 0.6 } end
        pick[1].way.prof = pname; pick[1].way.icon = icon
        chips[1] = { kind = "T", label = T("CHIP_TRAINER", "Trainer") .. ": " .. ZoneName(pick[1].way.map), lines = tl, way = pick[1].way }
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
        bar = BarFor(data, rank), chips = chips, side = OnlySide(sides), dat = data,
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
        local pick, total = PickTrainers(ids, 4)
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
    local rname = SpellName(nextRank[3]) or nextRank[1]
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
    local pick = PickTrainers(ids, 3)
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

LearnLines = function()
    local lines = {
        GREY .. T("LEARN_HELP", "Number = skill needed.") .. "|r",
        " ",
    }
    if not TD then
        lines[#lines + 1] = GREY .. T("DATA_MISSING", "Trainer data missing (TrainerData.lua).") .. "|r"
        return lines
    end
    f.loading = false
    local fac = Faction()
    local any = false
    for _, key in ipairs(D.ORDER) do
        local pr = char.profs[key]
        local data = TD.profs[key]
        if pr and (data or RDP[key]) and (not f.selected or f.selected == key) then
            any = true
            local pname = pr.name or key
            local rank, max = pr.rank or 0, pr.max or 0
            if ProfHeader(lines, key, pname .. "  " .. rank .. " / " .. max) then
            if data then RankLines(lines, key, pr) end
            local now, soon, later = {}, {}, {}
            local function sort(e)
                if e.sortSkill <= rank then now[#now + 1] = e
                elseif e.sortSkill <= max then soon[#soon + 1] = e
                else later[#later + 1] = e end
            end
            local fromTrainer = {}
            for _, r in ipairs(data and data.recipes or {}) do
                fromTrainer[r[1]] = true
                if r[2] <= rank + Soon() and not Known(key, r[1]) then
                    local e, forMe = RecipeEntry(key, r, pname, rank, max, fac)
                    if forMe then
                        local d = e.dat
                        if Keep(e.name, d and d[11] and MatHay(d[11], true), ProdLevel(e.link, d), e.sortSkill)
                            and LearnKeep(WaysOf(d, true), d) then
                            sort(e)
                        else
                            f.hidden = f.hidden + 1
                        end
                    end
                end
            end
            -- vendors, drops and quests (0.6.0): many recipes, so in their own section that
            -- opens with a click (closed by default)
            local others = {}
            local noTrainerList = not (data and data.recipes and #data.recipes > 0)
            for spell, e in pairs(RDP[key] or {}) do
                -- only what still gives skill points well (yellow or better): otherwise every old
                -- drop recipe below your skill would be listed
                -- trainer recipes come from the trainer data; only where it has none (gathering
                -- professions with Forever's own recipes) they are listed here
                if not fromTrainer[spell] and (e[9] or 1) <= rank + Soon() and (noTrainerList or not e[6] or e[6] > rank)
                    and not e[14]:find("A", 1, true) and (noTrainerList or not e[14]:find("T", 1, true))
                    and MineCheap(e, fac) and not Known(key, spell) then
                    local link = (e[2] and e[2] > 0) and ("item:" .. e[2]) or nil
                    if Keep(SpellName(spell) or e[1], e[11] and MatHay(e[11], true), ProdLevel(link, e), e[9] or 1)
                        and LearnKeep(WaysOf(e, false), e) then
                        others[#others + 1] = spell
                    else
                        f.hidden = f.hidden + 1
                    end
                end
            end
            local function add(title, list)
                if #list == 0 then return end
                table.sort(list, function(a, b)
                    if a.sortSkill ~= b.sortSkill then return a.sortSkill < b.sortSkill end
                    return a.name < b.name
                end)
                lines[#lines + 1] = title
                for _, e in ipairs(list) do lines[#lines + 1] = e end
            end
            add("|cff40ff40" .. T("LEARN_NOW", "Learn now") .. "|r", now)
            add("|cffffd100" .. T("LEARN_SOON", "Soon (next %d skill)"):format(Soon()) .. "|r", soon)
            add("|cffff8040" .. T("LEARN_LATER", "After the next rank") .. "|r", later)
            if #others > 0 then
                f.openOther = f.openOther or {}
                -- while searching the section opens by itself
                local open = f.openOther[key] or f.search ~= nil
                lines[#lines + 1] = {
                    text = (open and "|cff80c0ff- " or "|cff80c0ff+ ") .. T("LEARN_OTHER", "From vendors, drops and quests: %d"):format(#others)
                        .. "|r  " .. GREY .. (open and T("FOLD_CLOSE", "(click to close)") or T("FOLD_OPEN", "(click to open)")) .. "|r",
                    count = "", fold = key,
                }
                if open then
                    local list = {}
                    for _, spell in ipairs(others) do
                        local x = DataEntry(key, spell, RDP[key][spell], pname, rank, max, fac)
                        if x then list[#list + 1] = x end
                    end
                    table.sort(list, function(a, b)
                        if a.sortSkill ~= b.sortSkill then return a.sortSkill < b.sortSkill end
                        return a.name < b.name
                    end)
                    for _, e in ipairs(list) do lines[#lines + 1] = e end
                end
            end
            if #now + #soon + #later + #others == 0 then
                lines[#lines + 1] = "   " .. GREY .. T("LEARN_NOTHING", "Nothing new in the next %d skill points."):format(Soon()) .. "|r"
            end
            -- already learned (plan item 11): its own section, closed by default
            local known = {}
            local rec = char.recipes[key]
            for _, r in ipairs(rec and rec.list or {}) do
                local d = r.recipeID and RDP[key] and RDP[key][r.recipeID]
                if Keep(r.name, r.reagents and MatHay(r.reagents), ProdLevel(r.link, d), d and d[9]) then
                    known[#known + 1] = { r = r, d = d }
                end
            end
            if #known > 0 then
                local fk = "known:" .. key
                f.openOther = f.openOther or {}
                local kopen = f.openOther[fk] or f.search ~= nil
                lines[#lines + 1] = {
                    text = (kopen and "|cff80c0ff- " or "|cff80c0ff+ ") .. T("LEARN_KNOWN", "Already learned: %d"):format(#known)
                        .. "|r  " .. GREY .. (kopen and T("FOLD_CLOSE", "(click to close)") or T("FOLD_OPEN", "(click to open)")) .. "|r",
                    count = "", fold = fk,
                }
                if kopen then
                    table.sort(known, function(a, b)
                        local sa, sb = a.d and a.d[9] or 0, b.d and b.d[9] or 0
                        if sa ~= sb then return sa < sb end
                        return a.r.name < b.r.name
                    end)
                    for _, k in ipairs(known) do
                        local color = D.DIFF_COLOR[k.r.kind] or "ffffff"
                        lines[#lines + 1] = {
                            text = "   |cff" .. color .. k.r.name .. "|r",
                            count = k.d and k.d[9] or "", countColor = "999999",
                            name = k.r.name, link = k.r.link, recipeID = k.r.recipeID, profName = pname,
                            bar = k.d and k.d[5] and { k.d[5], k.d[6], k.d[7], k.d[8], rank } or nil,
                            rate = { lines = { { T("LEARN_KNOWN_TIP", "You know this recipe. Click: open it in the profession window."), 0.5, 0.75, 1, true } } },
                        }
                    end
                end
            end
            end -- profession open
            lines[#lines + 1] = " "
        end
    end
    if not any then
        lines[#lines + 1] = GREY .. T("NO_PROFS_FOUND", "No professions found. Learn one at a trainer.") .. "|r"
    end
    lines[#lines + 1] = GREY .. T("DATA_LINE", "Data from ForeverDB.net and CMaNGOS, game build %s."):format(TD.build) .. "|r"
    return lines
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
    local seen = db and db.vendorSeen and db.vendorSeen[id]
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

-- Crafting profession -> the gathering profession that supplies it (Gold tab shows both)

-- Stack size of an item (7 Dec 2026: leather, cloth, herbs, ore are sold in stacks of 20)
local function StackSize(id)
    local n
    if C_Item and C_Item.GetItemMaxStackSizeByID then
        local ok, v = pcall(C_Item.GetItemMaxStackSizeByID, id); if ok then n = v end
    end
    if not n and GetItemInfo then n = select(8, GetItemInfo(id)) end
    return n or 20
end
-- "piece/stack" in the price column (7 Dec 2026: 39c/7s80c, money without spaces)
local function Tight(c) return (GoldMoney(c):sub(2):gsub(" ", "")) end
-- piece green, stack yellow (grey when the price is old or out of reach)
local function PieceStack(each, stack, dim)
    if dim then
        if stack and stack > 1 then return Tight(each) .. "/" .. Tight(each * stack) end
        return Tight(each)
    end
    local t = "|cff40ff40" .. Tight(each) .. "|r"
    if stack and stack > 1 then t = t .. "|cff8a8a8a/|r|cffffd100" .. Tight(each * stack) .. "|r" end
    return t
end
-- Cloth drops from humanoids for everyone: its own block in the Gold tab (Tailoring, First Aid)
local CLOTH = { 2589, 2592, 4306, 4338, 14047, 14256 } -- Linen, Wool, Silk, Mageweave, Runecloth, Felcloth

-- Profit of one recipe at the auction house (shared by the Gold tab and the box at the
-- profession window, 7 Dec 2026). r = { link, reagents = { { ids, need, name } }, recipeID }
function CalcProfit(r, pid, sell)
    local L = ns.L or {}
    local Source = ns.Gather and ns.Gather.Source
    pid = pid or LinkID(r.link)
    sell = sell or (pid and AuctionPrice(pid))
    if not (sell and r.reagents and #r.reagents > 0) then return nil end
    local yield = Yield(r)
    local income = sell * yield * AH_CUT
    local cost, costAH, unknown = 0, 0, false
    local tip = {}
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
        local name = (id and ItemName(id)) or rg.name or "?"
        tip[#tip + 1] = { string.format("  %dx %s: %s (%s)%s", rg.need, name,
            each > 0 and GoldMoney(each * rg.need):sub(2) or (L.GOLD_FREE or "free"), label,
            kind == "gather" and ah and ("  |cff999999AH " .. GoldMoney(ah * rg.need):sub(2) .. "|r") or ""), 1, 1, 1 }
    end
    return { r = r, pid = pid, sell = sell, yield = yield, income = income,
        profit = income - cost, profitAH = income - costAH, cost = cost, unknown = unknown,
        tip = tip, age = AuctionAge(pid) }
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

-- Gold tab, view "per skill point" (plan item 13): what one skill point costs with each recipe,
-- cheapest first. Materials you gather yourself cost nothing, so they win.
local function SkillLines(lines)
    local L = ns.L or {}
    lines[#lines + 1] = GREY .. T("GOLD_SKILL_HEAD", "Cost of one skill point: materials divided by the chance. Own gathered materials cost nothing.") .. "|r"
    local goldTracked = TrackedSet()
    for _, key in ipairs(D.ORDER) do
        local rec, pr = char.recipes[key], char.profs[key]
        -- 11 Dec 2026: every profession, as in the Gold tab
        if rec and rec.list and #rec.list > 0 and pr then
            local rank = pr.rank or 0
            local rows = {}
            for _, r in ipairs(rec.list) do
                local d = r.recipeID and RDP[key] and RDP[key][r.recipeID]
                if r.reagents and #r.reagents > 0 then
                    if not Keep(r.name, MatHay(r.reagents), ProdLevel(r.link, d), d and d[9]) then
                        f.hidden = f.hidden + 1
                    else
                        local chance = SkillChance(d, rank, r.kind)
                        if chance > 0 then
                            local x = CalcProfit(r, LinkID(r.link), 0)
                            if x then
                                x.chance = chance
                                x.perPoint = x.cost / chance
                                x.d = d
                                rows[#rows + 1] = x
                            end
                        end
                    end
                end
            end
            if #rows > 0 then
                table.sort(rows, function(a, b)
                    if a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
                    return a.chance > b.chance
                end)
                lines[#lines + 1] = " "
                local open = ProfHeader(lines, key, pr.name .. "  " .. rank .. " / " .. (pr.max or 0), #rows)
                for _, x in ipairs(open and rows or {}) do
                    local color = D.DIFF_COLOR[x.r.kind] or "ffffff"
                    local pct = math.floor(x.chance * 100 + 0.5)
                    local t = {
                        { left = T("TT_CHANCE", "Chance for a skill point"), right = pct .. " %" },
                        { left = T("TT_MATCOST", "Materials per craft"), right = x.cost > 0 and GoldMoney(x.cost):sub(2) or (L.GOLD_FREE or "free") },
                        { left = T("TT_PERPOINT", "Per skill point"), right = "|cffffd100" .. (x.perPoint > 0 and GoldMoney(x.perPoint):sub(2) or (L.GOLD_FREE or "free")) .. "|r" },
                        { " ", 1, 1, 1 },
                        { T("TT_MATS", "Materials"), 1, 0.82, 0 },
                    }
                    for _, l in ipairs(x.tip) do t[#t + 1] = l end
                    if x.unknown then t[#t + 1] = { L.GOLD_UNKNOWN or "Some materials have no price: profit too high.", 1, 0.5, 0.2, true } end
                    t[#t + 1] = { L.GOLD_CLICK or "Click: open the recipe. Shift + right-click: gathering list.", 0.5, 0.75, 1, true }
                    lines[#lines + 1] = {
                        text = "   |cff" .. color .. x.r.name .. "|r  " .. GREY .. pct .. " %|r",
                        count = x.perPoint > 0 and Tight(x.perPoint) or (L.GOLD_FREE or "free"),
                        countColor = x.unknown and "ff8040" or "ffd100", countWidth = 72,
                        link = x.r.link, recipeID = x.r.recipeID, name = x.r.name, key = key,
                        profName = pr.name, rate = { lines = t },
                        star = true, pinned = IsPinned(key, x.r.name),
                        tracked = x.r.recipeID and goldTracked[x.r.recipeID] or false,
                        bar = x.d and x.d[5] and { x.d[5], x.d[6], x.d[7], x.d[8], rank } or nil,
                    }
                end
            end
        end
    end
    return lines
end

-- "Skill up" tab (8 Dec 2026, Andreas): what to make right now to raise the skill fast.
-- Only recipes that still give points, cheapest skill point first. Cost = the materials you
-- still lack, at vendor or AH price; what is in your bags costs nothing. Nothing is
-- counted as "gather it yourself": this is the quick way.
local function SkillBuy(r, selfGather)
    local L = ns.L or {}
    local Source = ns.Gather and ns.Gather.Source
    local cost, unknown, mats = 0, false, {}
    for _, rg in ipairs(r.reagents or {}) do
        local id = rg.ids and rg.ids[1]
        if id then
            local have = BagCount(id)
            local missing = math.max(0, rg.need - have)
            local vend = VendorPrice(id)
            local ah = AuctionPrice(id)
            local each, label, gather
            -- 8 Dec 2026 view "gather what I can": what my gathering professions and skill
            -- can get (herbs, ore, leather, fish) costs nothing
            if selfGather and Source and Source(id) == "gather" then
                each, label, gather = 0, nil, true
            elseif ns.VENDOR and ns.VENDOR[id] and vend then each, label = vend, L.GOLD_VENDOR or "vendor"
            elseif ah then each, label = ah, "AH"
            elseif vend then each, label = vend, L.GOLD_VENDOR or "vendor" end
            if missing > 0 then
                if each then cost = cost + each * missing else unknown = true end
            end
            mats[#mats + 1] = { id = id, name = ItemName(id) or rg.name or ("item " .. id), need = rg.need,
                have = have, missing = missing, each = each, label = label, gather = gather }
        end
    end
    return cost, unknown, mats
end

SkillTabLines = function()
    local L = ns.L or {}
    local lines = { GREY .. T("SK_HELP", "Recipes that give skill points now, the cheapest point first. Cost = the materials you still lack, at vendor or AH price; what is in your bags is free. Click a recipe: its materials.") .. "|r" }
    if Flt("skView") == "gather" then
        lines[#lines + 1] = "|cff40ff40" .. T("SK_HELP_GATHER", "View: what you can gather yourself (herbs, ore, leather, fish with your skill) counts as free.") .. "|r"
    end
    if not PricesAvailable() then
        lines[#lines + 1] = "|cffff8040" .. T("SK_NOPRICES", "No auction prices yet: scan once at the auction house (\"Fieldkit: scan prices\").") .. "|r"
    end
    lines[#lines + 1] = " "
    local tracked = TrackedSet()
    local any = false
    local selfGather = Flt("skView") == "gather"
    for _, key in ipairs(D.ORDER) do
        local rec, pr = char.recipes[key], char.profs[key]
        if rec and rec.list and #rec.list > 0 and pr and (not f.selected or f.selected == key) then
            local rank = pr.rank or 0
            local rows = {}
            for _, r in ipairs(rec.list) do
                local d = r.recipeID and RDP[key] and RDP[key][r.recipeID]
                local chance = SkillChance(d, rank, r.kind)
                if chance > 0 and r.reagents and #r.reagents > 0 then
                    if not Keep(r.name, MatHay(r.reagents), ProdLevel(r.link, d), d and d[9]) then
                        f.hidden = f.hidden + 1
                    else
                        local cost, unknown, mats = SkillBuy(r, selfGather)
                        local buyAll = selfGather and (SkillBuy(r, false)) or cost
                        if (Flt("skHave") and cost > 0) or (Flt("skKnownPrice") and unknown) then
                            f.hidden = f.hidden + 1
                        else
                            rows[#rows + 1] = { r = r, d = d, chance = chance, cost = cost, unknown = unknown,
                                mats = mats, perPoint = cost / chance, make = Craftable(r), buyAll = buyAll }
                        end
                    end
                end
            end
            if #rows > 0 then
                any = true
                table.sort(rows, function(a, b)
                    if a.unknown ~= b.unknown then return b.unknown end
                    if a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
                    if a.chance ~= b.chance then return a.chance > b.chance end
                    return a.r.name < b.r.name
                end)
                local open = ProfHeader(lines, key, pr.name .. "  " .. GREY .. rank .. " / " .. (pr.max or 0) .. "|r", #rows,
                    T("SK_COL", "Per point"))
                for i, x in ipairs(open and rows or {}) do
                    local color = D.DIFF_COLOR[x.r.kind] or "ffffff"
                    local pct = math.floor(x.chance * 100 + 0.5)
                    local free = x.cost == 0 and not x.unknown
                    local tip = {
                        { left = T("TT_CHANCE", "Chance for a skill point"), right = pct .. " %" },
                        { left = T("SK_TT_BUY", "To buy per craft"), right = free and ("|cff40ff40" .. T("SK_INBAGS", "all in your bags") .. "|r") or GoldMoney(x.cost):sub(2) },
                        { left = T("TT_PERPOINT", "Per skill point"), right = "|cffffd100" .. (free and "0c" or GoldMoney(x.perPoint):sub(2)) .. "|r" },
                        { left = T("SK_TT_FREE", "Free from your bags"), right = (x.make or 0) .. "x" },
                    }
                    if selfGather and x.buyAll ~= x.cost then
                        table.insert(tip, 3, { left = T("SK_TT_ALLBUY", "Buying everything"), right = GREY .. GoldMoney(x.buyAll):sub(2) .. "|r" })
                    end
                    if x.unknown then tip[#tip + 1] = { T("SK_TT_UNKNOWN", "A material has no price yet: the cost is too low."), 1, 0.5, 0.2, true } end
                    tip[#tip + 1] = { L.GOLD_CLICK or "Click: open the recipe. Shift + right-click: gathering list.", 0.5, 0.75, 1, true }
                    local ek = "skill\n" .. key .. "\n" .. x.r.name
                    lines[#lines + 1] = {
                        text = "|cff" .. color .. x.r.name .. "|r  " .. GREY .. pct .. " %|r",
                        -- 8 Dec 2026: how many crafts are free (from the bags)
                        count = free and ((x.make or 0) > 0 and (x.make .. "x " .. T("SK_FREE", "free")) or T("SK_FREE", "free"))
                            or (Tight(x.perPoint) .. (x.unknown and "+" or "")),
                        countColor = free and "40ff40" or (x.unknown and "ff8040" or "ffd100"),
                        countWidth = 72, countCenter = true,
                        link = x.r.link, recipeID = x.r.recipeID, name = x.r.name, key = key, profName = pr.name,
                        rate = { lines = tip }, star = true, pinned = IsPinned(key, x.r.name),
                        tracked = x.r.recipeID and tracked[x.r.recipeID] or false,
                        bar = x.d and x.d[5] and { x.d[5], x.d[6], x.d[7], x.d[8], rank } or nil,
                        expand = ek,
                    }
                    -- the cheapest recipe always shows what it needs, the others on a click
                    if i == 1 or f.expanded == ek then
                        for _, m in ipairs(x.mats) do
                            local hint
                            if m.missing == 0 then
                                hint = "|cff40ff40" .. T("SK_HAVE", "in your bags") .. "|r"
                            elseif m.gather then
                                hint = "|cff40ff40" .. T("SK_GATHER", "gather it yourself") .. ": "
                                    .. T("SK_PIECES", "%d pcs"):format(m.missing) .. "|r"
                            elseif m.each then
                                hint = "|cffffd100" .. (m.label or "AH") .. " " .. GoldMoney(m.each * m.missing):sub(2) .. "|r"
                                    .. (m.missing > 1 and (GREY .. "  (" .. m.missing .. " x " .. GoldMoney(m.each):sub(2) .. ")|r") or "")
                            else
                                hint = "|cffff8040" .. T("SK_NOPRICE", "no price") .. "|r"
                            end
                            lines[#lines + 1] = {
                                text = "        |cffd0d0d0" .. m.name .. "|r  " .. hint,
                                count = m.have .. "/" .. m.need, countColor = m.missing == 0 and "40ff40" or "ff6060",
                                countWidth = 72, countCenter = true,
                                link = "item:" .. m.id, name = m.name, learn = true,
                                rate = { lines = {} },
                            }
                        end
                    end
                end
                lines[#lines + 1] = " "
            end
        end
    end
    if not any then
        lines[#lines + 1] = GREY .. T("SK_NONE", "No recipe gives skill points right now: learn new recipes (\"Learn\" tab).") .. "|r"
    end
    return lines
end

GoldLines = function()
    local L = ns.L or {}
    local lines = {}
    if not PricesAvailable() then
        lines[#lines + 1] = GREY .. (L.GOLD_NO_AUCTIONATOR or "No prices yet: scan once at the auction house.") .. "|r"
        return lines
    end
    if Flt("goldView") == "skill" then return SkillLines(lines) end
    lines[#lines + 1] = GREY .. (L.GOLD_HEAD or "Profit at the auction house. Own gathered materials cost nothing.") .. "|r"
    local Source = ns.Gather and ns.Gather.Source
    local goldTracked = TrackedSet()
    -- 11 Dec 2026: sorting from the filter menu (profit, profit in %, sale price), for both arrangements
    local mode = Flt("goldSort")
    local function pct(x) return x.profit / math.max(x.cost, 1) end
    local function GoldOrder(a, b)
        if mode == "pct" then
            local pa, pb = pct(a), pct(b)
            if pa ~= pb then return pa > pb end
        elseif mode == "sell" then
            if a.sell ~= b.sell then return a.sell > b.sell end
        end
        return a.profit > b.profit
    end
    -- one line per recipe with its tooltip
    local function GoldRow(x, key, pr, withProf)
        if x.goods then
            -- gathered goods and cloth in the list of all professions: worth per piece
            local old = x.age and x.age > OLD_DAYS
            local name = ItemName(x.id) or ("item " .. x.id)
            local stack = StackSize(x.id)
            local t = {
                { left = T("TT_SELLS", "Sells for"), right = GoldMoney(x.sell):sub(2) },
                { left = T("TT_AFTERCUT", "after 5 % AH cut"), right = "|cff40ff40" .. GoldMoney(x.profit):sub(2) .. "|r" },
            }
            if stack > 1 then
                t[#t + 1] = { left = T("TT_STACK", "Stack of %d"):format(stack), right = "|cffffd100" .. GoldMoney(x.profit * stack):sub(2) .. "|r" }
            end
            if x.age then t[#t + 1] = { PriceAge(x.id, x.age), old and 1 or 0.6, old and 0.5 or 0.6, old and 0.2 or 0.6 } end
            lines[#lines + 1] = {
                text = "   |cffffffff" .. name .. "|r\n      |cff8a8a8a" .. x.label .. ", " .. (L.GOLD_PER_PIECE or "per piece") .. "|r",
                count = PieceStack(x.profit, stack, old), countColor = old and "808080" or "40ff40", countWidth = 72,
                link = "item:" .. x.id, name = name, rate = { lines = t },
            }
            return
        end
        local old = x.age and x.age > OLD_DAYS
        local color = old and "808080" or (x.profit > 0 and "40ff40" or "ff4040")
        local t = {
            { left = T("TT_SELLS", "Sells for"), right = GoldMoney(x.sell):sub(2) .. (x.yield ~= 1 and (" x" .. x.yield) or "") },
            { left = T("TT_AFTERCUT", "after 5 % AH cut"), right = GoldMoney(x.sell * x.yield * AH_CUT):sub(2) },
        }
        local pst = x.pid and StackSize(x.pid) or 1
        if pst > 1 then
            t[#t + 1] = { left = T("TT_STACK", "Stack of %d"):format(pst), right = "|cffffd100" .. GoldMoney(x.sell * AH_CUT * pst):sub(2) .. "|r" }
        end
        t[#t + 1] = { " ", 1, 1, 1 }
        t[#t + 1] = { T("TT_MATS", "Materials"), 1, 0.82, 0 }
        for _, l in ipairs(x.tip) do t[#t + 1] = l end
        t[#t + 1] = { " ", 1, 1, 1 }
        t[#t + 1] = { left = T("TT_PROFIT", "Profit"), right = (x.profit > 0 and "|cff40ff40" or "|cffff4040") .. GoldMoney(x.profit) .. "|r" }
        t[#t + 1] = { left = T("TT_PROFIT_AH", "With AH prices for all materials"), right = "|cffb0b0b0" .. GoldMoney(x.profitAH) .. "|r" }
        if x.unknown then t[#t + 1] = { L.GOLD_UNKNOWN or "Some materials have no price: profit too high.", 1, 0.5, 0.2, true } end
        if x.age then t[#t + 1] = { PriceAge(x.pid, x.age), old and 1 or 0.6, old and 0.5 or 0.6, old and 0.2 or 0.6 } end
        t[#t + 1] = { L.GOLD_CLICK or "Click: open the recipe. Shift + right-click: gathering list.", 0.5, 0.75, 1, true }
        lines[#lines + 1] = {
            -- all professions together: the profession under the name
            text = "   |cffffffff" .. x.r.name .. "|r" .. (withProf and ("\n      |cff8a8a8a" .. (pr.name or key) .. "|r") or ""),
            count = GoldMoney(x.profit), countColor = color, countWidth = 72,
            link = x.r.link, recipeID = x.r.recipeID, name = x.r.name, key = key,
            profName = pr.name, rate = { lines = t },
            star = true, pinned = IsPinned(key, x.r.name),
            tracked = x.r.recipeID and goldTracked[x.r.recipeID] or false,
        }
    end
    local flat = Flt("goldGroup") == "all"
    local flatRows = {}
    local headed = {}
    for _, key in ipairs(D.ORDER) do
        local rec = char.recipes[key]
        local pr = char.profs[key]
        -- 11 Dec 2026 (Andreas): every profession you have, whatever profession window is open
        if rec and rec.list and #rec.list > 0 and pr then
            local rows, noPrice = {}, {}
            local pdat = ns.RecipeData and ns.RecipeData.profs[key]
            local profitOnly = Flt("profitOnly")
            for _, r in ipairs(rec.list) do
                local pid = LinkID(r.link)
                local sell = pid and AuctionPrice(pid)
                local dat = r.recipeID and pdat and pdat[r.recipeID]
                if not r.reagents or #r.reagents == 0 then
                    -- nothing to calculate (no materials known)
                elseif not Keep(r.name, MatHay(r.reagents), ProdLevel(r.link, dat), dat and dat[9]) then
                    f.hidden = f.hidden + 1
                elseif not sell then
                    if profitOnly then f.hidden = f.hidden + 1 else noPrice[#noPrice + 1] = r end
                else
                    local x = CalcProfit(r, pid, sell)
                    if x and profitOnly and x.profit <= 0 then
                        f.hidden = f.hidden + 1
                    elseif x then
                        rows[#rows + 1] = x
                    end
                end
            end
            if flat then
                -- one list of all professions: collect now, show after the loop
                for _, x in ipairs(rows) do x.key, x.pr = key, pr; flatRows[#flatRows + 1] = x end
                rows, noPrice = {}, {}
            end
            if #rows > 0 or #noPrice > 0 then
                table.sort(rows, GoldOrder)
                lines[#lines + 1] = " "
                local open = ProfHeader(lines, key, pr.name, #rows + #noPrice)
                headed[key] = true
                for _, x in ipairs(open and rows or {}) do
                    GoldRow(x, key, pr)
                end
            end
            -- Recipes whose product has no AH price: listed after the others, in grey
            table.sort(noPrice, function(a, b) return (a.name or "") < (b.name or "") end)
            for _, r in ipairs((char.foldProf and char.foldProf[key]) and {} or noPrice) do
                local none = L.GOLD_NO_AH or "no AH price"
                lines[#lines + 1] = {
                    text = "   |cffb0b0b0" .. r.name .. "|r\n      |cff8a8a8a" .. none .. "|r",
                    count = "", countWidth = 72,
                    link = r.link, recipeID = r.recipeID, name = r.name, key = key,
                    profName = pr.name, rate = { lines = {
                        { L.GOLD_NO_AH_TIP or "No price: none were on offer at the last scan.", 1, 0.5, 0.2 },
                        { L.GOLD_CLICK or "Click: open the recipe. Shift + right-click: gathering list.", 0.5, 0.75, 1 },
                    } },
                }
            end
        end
    end
    -- Gathering professions: what the gathered goods fetch at the auction house (6 Dec 2026)
    for _, key in ipairs(D.ORDER) do
        local pr = char.profs[key]
        local def = D.PROFS[key]
        -- 11 Dec 2026: every gathering profession you have, whatever window is open;
        -- all professions together: what you can gather goes into the one list
        if flat and pr and def and def.gather and ns.GATHER then
            for id, g in pairs(ns.GATHER) do
                local ah = g[1] == key and g[2] <= (pr.rank or 0) and AuctionPrice(id)
                if ah and Keep(ItemName(id) or "", nil, nil, g[2]) then
                    flatRows[#flatRows + 1] = { goods = true, id = id, label = pr.name, sell = ah, profit = ah * AH_CUT,
                        cost = ah * AH_CUT, age = AuctionAge(id) }
                end
            end
        elseif pr and def and def.gather and ns.GATHER then
            local items = {}
            for id, g in pairs(ns.GATHER) do
                if g[1] == key then
                    if Keep(ItemName(id) or "", nil, nil, g[2]) then
                        items[#items + 1] = { id = id, skill = g[2], ah = AuctionPrice(id), vend = VendorPrice(id), age = AuctionAge(id) }
                    else
                        f.hidden = f.hidden + 1
                    end
                end
            end
            if #items > 0 then
                local rank = pr.rank or 0
                table.sort(items, function(a, b)
                    local ra, rb = a.skill <= rank, b.skill <= rank
                    if ra ~= rb then return ra end
                    if (a.ah ~= nil) ~= (b.ah ~= nil) then return a.ah ~= nil end
                    if a.ah and b.ah and a.ah ~= b.ah then return a.ah > b.ah end
                    if a.skill ~= b.skill then return a.skill < b.skill end
                    return a.id < b.id
                end)
                lines[#lines + 1] = " "
                local open = ProfHeader(lines, key, pr.name .. "|r  " .. GREY .. (L.GOLD_GATHERED or "gathered goods, per piece"), #items)
                for _, it in ipairs(open and items or {}) do
                    local name = ItemName(it.id) or ("item " .. it.id)
                    local can = it.skill <= rank
                    local old = it.age and it.age > OLD_DAYS
                    local second, count, color
                    local stack = StackSize(it.id)
                    if not can then
                        second = (L.GOLD_FROM_SKILL or "from skill %d"):format(it.skill)
                    elseif not it.ah then
                        second = L.GOLD_NO_AH or "no AH price"
                    end
                    if it.ah then
                        count = PieceStack(it.ah * AH_CUT, stack, old or not can)
                        color = (old or not can) and "808080" or "40ff40"
                    else
                        count = ""
                    end
                    local t = {}
                    if it.ah then
                        t[#t + 1] = { left = T("TT_SELLS", "Sells for"), right = GoldMoney(it.ah):sub(2) }
                        t[#t + 1] = { left = T("TT_AFTERCUT", "after 5 % AH cut"), right = "|cff40ff40" .. GoldMoney(it.ah * AH_CUT):sub(2) .. "|r" }
                        if stack > 1 then
                            t[#t + 1] = { left = T("TT_STACK", "Stack of %d"):format(stack), right = "|cffffd100" .. GoldMoney(it.ah * AH_CUT * stack):sub(2) .. "|r" }
                        end
                    else
                        t[#t + 1] = { L.GOLD_NO_AH_TIP or "No price: none were on offer at the last scan.", 1, 0.5, 0.2 }
                    end
                    if not can then
                        t[#t + 1] = { (L.GOLD_FROM_SKILL_TIP or "You can gather this from skill %d (you have %d)."):format(it.skill, rank), 0.7, 0.7, 0.7 }
                    end
                    if it.age then t[#t + 1] = { PriceAge(it.id, it.age), old and 1 or 0.6, old and 0.5 or 0.6, old and 0.2 or 0.6 } end
                    local nameColor = can and "ffffff" or "b0b0b0"
                    lines[#lines + 1] = {
                        text = "   |cff" .. nameColor .. name .. "|r" .. (second and ("\n      |cff8a8a8a" .. second .. "|r") or ""),
                        count = count, countColor = color, countWidth = 100,
                        link = "item:" .. it.id, name = name, learn = true,
                        rate = { lines = t },
                    }
                end
            end
        end
    end
    -- Cloth (7 Dec 2026): what cloth fetches, per piece and per stack
    -- 11 Dec 2026: always, whatever profession window is open; in the list of all professions
    -- cloth goes into that one list
    if flat then
        for _, id in ipairs(CLOTH) do
            local ah = AuctionPrice(id)
            if ah then
                flatRows[#flatRows + 1] = { goods = true, id = id, label = L.GOLD_CLOTH or "Cloth", sell = ah,
                    profit = ah * AH_CUT, cost = ah * AH_CUT, age = AuctionAge(id) }
            end
        end
    end
    -- the one list of all professions, most gold first, comes after everything is collected
    if flat and #flatRows > 0 then
        table.sort(flatRows, GoldOrder)
        lines[#lines + 1] = " "
        local open = ProfHeader(lines, "allgold", L.GOLD_ALL_HEAD or "All professions", #flatRows)
        for _, x in ipairs(open and flatRows or {}) do GoldRow(x, x.key, x.pr, true) end
    end
    if not flat then
        lines[#lines + 1] = " "
        local open = ProfHeader(lines, "cloth", (L.GOLD_CLOTH or "Cloth") .. "|r  " .. GREY .. (L.GOLD_CLOTH_SUB or "loot from humanoids, per piece"), #CLOTH)
        for _, id in ipairs(open and CLOTH or {}) do
          if not Keep(ItemName(id) or "", nil, nil, nil) then
            f.hidden = f.hidden + 1
          else
            local ah, age = AuctionPrice(id), AuctionAge(id)
            local name = ItemName(id) or ("item " .. id)
            local old = age and age > OLD_DAYS
            local stack = StackSize(id)
            local second = not ah and (L.GOLD_NO_AH or "no AH price") or nil
            local t = {}
            if ah then
                t[#t + 1] = { left = T("TT_SELLS", "Sells for"), right = GoldMoney(ah):sub(2) }
                t[#t + 1] = { left = T("TT_AFTERCUT", "after 5 % AH cut"), right = "|cff40ff40" .. GoldMoney(ah * AH_CUT):sub(2) .. "|r" }
                t[#t + 1] = { left = T("TT_STACK", "Stack of %d"):format(stack), right = "|cffffd100" .. GoldMoney(ah * AH_CUT * stack):sub(2) .. "|r" }
            else
                t[#t + 1] = { L.GOLD_NO_AH_TIP or "No price: none were on offer at the last scan.", 1, 0.5, 0.2 }
            end
            if age then t[#t + 1] = { PriceAge(id, age), old and 1 or 0.6, old and 0.5 or 0.6, old and 0.2 or 0.6 } end
            lines[#lines + 1] = {
                text = "   |cffffffff" .. name .. "|r" .. (second and ("\n      |cff8a8a8a" .. second .. "|r") or ""),
                count = ah and PieceStack(ah * AH_CUT, stack, old) or "", countColor = old and "808080" or "40ff40", countWidth = 100,
                link = "item:" .. id, name = name, learn = true, rate = { lines = t },
            }
          end
        end
    end
    return lines
end


-- helpers for Sources.lua (10 Dec 2026: list windows behind the source chips).
-- One table, no new locals: the main chunk is close to Lua's 200-local limit.
ns.Src = {
    PickTrainers = PickTrainers, ZoneName = ZoneName, Money = Money, SetWaypoint = SetWaypoint,
    ClearWaypoint = ClearWaypoint, Known = Known, SeenAtTrainers = SeenAtTrainers, RecipeName = RecipeName,
    ProfIcon = ProfIcon, Faction = Faction, VendorWay = VendorWay, CreatureWay = CreatureWay,
    WayScore = WayScore, Chance = Chance, SpellName = SpellName, Print = Print,
    Char = function() return char end,
    -- skill a trainer really showed for this recipe (by its localized name), if any
    SeenSkill = function(key, name) return (SeenAtTrainers(key, name)) end,
    -- 11 Dec 2026: what the old "Useful" tab had, for the new list
    TrackRecipe = TrackRecipe,
    TrackedSet = TrackedSet,
    IsPinned = function(key, name) return char and IsPinned(key, name) or false end,
    RatedList = function(key) return char and RatedList(key) end,
    MyProducts = function() return char and MyProducts() or {} end,
    LinkID = LinkID,
    PinHint = function() return ns.L and ns.L.PIN_HINT end,
    ListMark = LIST_MARK,
}

------------------------------------------------------------
-- Profit box at the profession window (7 Dec 2026, Andreas): for the selected recipe
-- sells for, materials, profit and stack, right where you craft: a drawer under the recipe
-- page, so it never covers materials of big recipes.
------------------------------------------------------------
local box
-- money with Blizzard's coin icons (falls back to 1g 2s 3c)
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
    local x = CalcProfit(r)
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
        local seen = key and r.name and SeenAtTrainers(key, r.name)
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
        local make = Craftable(r) or 0
        local parts = {}
        if chance <= 0 then
            parts[1] = "|cff808080" .. T("BOX_NOSKILL", "No more skill points") .. "|r"
        else
            local gatherView = Flt("skView") == "gather"
            local cost, unknown = SkillBuy(r, gatherView)
            local color = D.DIFF_COLOR[r.kind] or "ffffff"
            parts[#parts + 1] = T("BOX_SKILL", "Skill point") .. " |cff" .. color .. math.floor(chance * 100 + 0.5) .. " %|r"
            local per = (cost == 0 and not unknown) and ("|cff40ff40" .. T("SK_FREE", "free") .. "|r")
                or (Coins(cost / chance) .. (unknown and "|cffff8040+|r" or ""))
            parts[#parts + 1] = (gatherView and T("BOX_PERPOINT_G", "Per point (gathered)") or T("BOX_PERPOINT", "Per point")) .. " " .. per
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
        local ok, err = pcall(ShowBox, id)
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
ns.ProfitBox = { Hook = HookProfitBox, Show = ShowBox }

-- At a trainer: remember what this trainer really teaches (name, skill, level, cost)
local function RecordTrainer()
    if not (GetNumTrainerServices and GetTrainerServiceInfo) then return end
    local guid = UnitGUID and UnitGUID("npc")
    local id = guid and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if not id then return end
    -- Blizzard's trainer window hides recipes you cannot learn yet. Show all of them for
    -- the moment we read the list, then put the filter back (5 Dec 2026: "Einfache
    -- Schlammpackung" needs more skill in Forever than ForeverDB says, and was never read).
    local filters = {}
    if GetTrainerServiceTypeFilter and SetTrainerServiceTypeFilter then
        for _, kind in ipairs({ "available", "unavailable", "used" }) do
            local okF, on = pcall(GetTrainerServiceTypeFilter, kind)
            if okF then
                filters[kind] = on
                if not on then pcall(SetTrainerServiceTypeFilter, kind, 1) end
            end
        end
    end
    local function Restore()
        for kind, on in pairs(filters) do
            if not on then pcall(SetTrainerServiceTypeFilter, kind, 0) end
        end
    end
    local ok, n = pcall(GetNumTrainerServices)
    if not ok or not n or n == 0 then Restore() return end
    FieldkitDB.trainerSeen = FieldkitDB.trainerSeen or {}
    local t = FieldkitDB.trainerSeen[id] or {}
    t.name = UnitName("npc") or t.name
    t.map = PlayerMap() or t.map
    if t.map and C_Map and C_Map.GetPlayerMapPosition then
        local okP, pos = pcall(C_Map.GetPlayerMapPosition, t.map, "player")
        if okP and pos and pos.GetXY then
            local x, y = pos:GetXY()
            if x and y then t.x, t.y = x * 100, y * 100 end
        end
    end
    t.time = time()
    t.services = t.services or {}
    for i = 1, n do
        local okI, name, _, kind = pcall(GetTrainerServiceInfo, i)
        if okI and name and kind ~= "header" then
            local s = {}
            if GetTrainerServiceSkillReq then
                local okS, skillName, skillLevel = pcall(GetTrainerServiceSkillReq, i)
                if okS then
                    s.skill = tonumber(skillLevel)
                    s.prof = KeyFor(skillName)
                end
            end
            if GetTrainerServiceLevelReq then
                local okL, lvl = pcall(GetTrainerServiceLevelReq, i)
                if okL then s.level = tonumber(lvl) end
            end
            if GetTrainerServiceCost then
                local okC, cost = pcall(GetTrainerServiceCost, i)
                if okC then s.cost = tonumber(cost) end
            end
            t.services[name:lower()] = s
        end
    end
    Restore()
    FieldkitDB.trainerSeen[id] = t
end

-- What trainers really showed goes straight into Fieldkit's data (11 Dec 2026, Andreas):
-- at every start and after every trainer visit, the learn skill of each recipe a trainer
-- listed replaces ForeverDB's value, for learned and not learned recipes alike. Found by the
-- recipe's name in the game's language. Orange starts there too.
local function ApplyTrainerSeen()
    -- 13 Dec 2026: first the corrections every player gets (Fixes.lua, from earlier trainer
    -- visits); until now they were loaded but never used. The own sightings below come after.
    for key, list in pairs(ns.Fixes or {}) do
        local dat = RDP[key]
        for id, fx in pairs(list) do
            local e = dat and dat[id]
            if e then
                if fx.learn then
                    e[9] = fx.learn
                    if not e[5] or e[5] > fx.learn then e[5] = fx.learn end
                end
                if fx.y then e[6] = fx.y end
                if fx.g then e[7] = fx.g end
                if fx.gr then e[8] = fx.gr end
                if e[5] and e[6] and e[6] < e[5] then e[6] = e[5] end
                if e[7] and e[6] and e[7] < e[6] then e[7] = e[6] end
                if e[8] and e[7] and e[8] < e[7] then e[8] = e[7] end
            end
            if fx.learn and TD and TD.profs[key] then
                for _, r in ipairs(TD.profs[key].recipes or {}) do
                    if r[1] == id then r[2] = fx.learn; r[10] = nil end
                end
            end
        end
    end
    local seen = {}
    for _, t in pairs(FieldkitDB and FieldkitDB.trainerSeen or {}) do
        for name, sv in pairs(t.services or {}) do
            if sv.prof and sv.skill and sv.skill > 0 then
                local k = sv.prof .. "|" .. name
                if not seen[k] or sv.skill < seen[k] then seen[k] = sv.skill end
            end
        end
    end
    if not next(seen) then
        if ns.RecipeList and ns.RecipeList.Invalidate then ns.RecipeList.Invalidate() end
        return 0
    end
    local n = 0
    for key, list in pairs(RDP) do
        for id, e in pairs(list) do
            local nm = SpellName(id)
            local sk = nm and seen[key .. "|" .. nm:lower()]
            if sk then
                -- by recipe ID too, for tools/build_fixes.py (Fixes.lua for every player)
                FieldkitDB.learnSeen = FieldkitDB.learnSeen or {}
                FieldkitDB.learnSeen[key] = FieldkitDB.learnSeen[key] or {}
                FieldkitDB.learnSeen[key][id] = sk
            end
            if sk and e[9] ~= sk then
                e[9] = sk
                if not e[5] or e[5] > sk then e[5] = sk end
                if e[6] and e[6] < e[5] then e[6] = e[5] end
                if e[7] and e[6] and e[7] < e[6] then e[7] = e[6] end
                if e[8] and e[7] and e[8] < e[7] then e[8] = e[7] end
                n = n + 1
            end
        end
    end
    for key, p in pairs(TD and TD.profs or {}) do
        for _, r in ipairs(p.recipes or {}) do
            local nm = SpellName(r[1])
            local sk = nm and seen[key .. "|" .. nm:lower()]
            if sk then r[2] = sk; r[10] = nil end
        end
    end
    if ns.RecipeList and ns.RecipeList.Invalidate then ns.RecipeList.Invalidate() end
    return n
end
ns.ApplyTrainerSeen = ApplyTrainerSeen
ns.RecordTrainer = RecordTrainer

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
        local guid = UnitGUID and UnitGUID(unit)
        local id = type(guid) == "string" and tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if not id then return end
        local t = TD and TD.trainers and TD.trainers[id]
        local n = RDN and RDN[id]
        if not (Unnamed(t) or Unnamed(n)) then return end
        local name = UnitName(unit)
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
            Learn("mouseover")
        elseif event == "PLAYER_TARGET_CHANGED" then
            Learn("target")
        else
            Learn("npc")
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

-- Is a single profession's recipe page open? The professions window in Forever also has a
-- "Berufe" tab at the top that lists every profession: then the recipe page is hidden.
local function ProfPageOpen()
    local h = GetHost()
    if not h then return false end
    local page = h.CraftingPage
    if page and not page:IsShown() then return false end
    return true
end
ns.HasProfHost = ProfPageOpen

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
        -- 13 Dec 2026: the new overview replaces the old window
        if ns.Overview then ns.Overview.Toggle(); return end
        if f:IsShown() then f:Hide() else Dock(true) end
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

Dock = function(force)
    if InCombatLockdown() then return end
    local host = GetHost()
    if host then
        EnsureToggleButton(host)
        UpdateToggleButton()
    else
        -- only the professions tab of the spell book is open: overview of all professions
        host = GetBook()
        if not host then return end
        f.selected = nil
        f.tab = "overview"
    end
    if not force and not db.settings.autoOpen then return end
    f.docked = true
    -- 13 Dec 2026: the overview opens in place of the old window (old one: /fk alt)
    if ns.Overview and not f.wantOld then
        if f:IsShown() then f:Hide() end
        ns.Overview.ShowDocked(host)
        return
    end
    f.wantOld = nil
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", host, "TOPRIGHT", DockOffsetX(host), 0)
    -- as tall as the profession window (8 Dec 2026)
    local hh = host:GetHeight()
    f:SetHeight((hh and hh > 300) and hh or FK_H)
    if f:IsShown() then Refresh() else f:Show() end
end

local function Undock()
    if InCombatLockdown() then return end
    if f.docked then
        -- the spell book's professions tab is still open: go back beside it (overview)
        if GetBook() and not GetHost() and db.settings.autoOpen then Dock(true); return end
        f.docked = false
        f:Hide()
        if ns.Overview then ns.Overview.HideDocked() end
    end
end

local function ShowStandalone()
    if InCombatLockdown() then return end
    f.docked = false
    f:ClearAllPoints()
    f:SetHeight(FK_H)
    local pos = db.settings.pos
    if pos then
        f:SetPoint(pos[1], UIParent, pos[1], pos[2], pos[3])
    else
        f:SetPoint("CENTER")
    end
    f:Show()
end

------------------------------------------------------------
-- Events
------------------------------------------------------------
local ev = CreateFrame("Frame")
local missingEvents = {}

-- Register safely: the Forever client does not know every Classic event
-- Refresh at most a few times per second (item data arrives in bursts)
local refreshPending = false
local function SoonRefresh()
    if refreshPending then return end
    refreshPending = true
    C_Timer.After(0.3, function()
        refreshPending = false
        if f:IsShown() then Refresh() end
    end)
end

local function SafeRegister(name)
    local ok = pcall(ev.RegisterEvent, ev, name)
    if not ok then missingEvents[#missingEvents + 1] = name end
end

for _, name in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "SKILL_LINES_CHANGED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE",
    "TRADE_SKILL_UPDATE",                -- old Classic
    "TRADE_SKILL_LIST_UPDATE",           -- newer client
    "TRADE_SKILL_DATA_SOURCE_CHANGED",   -- newer client
    "CRAFT_SHOW", "CRAFT_UPDATE", "CRAFT_CLOSE", -- old Classic Enchanting window
    "GET_ITEM_INFO_RECEIVED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "BAG_UPDATE_DELAYED",
    "TRAINER_SHOW", "TRAINER_UPDATE", "TRACKED_RECIPE_UPDATE",
    "LEARNED_SPELL_IN_TAB", "NEW_RECIPE_LEARNED", -- a recipe learned from a trainer or a recipe item
}) do
    SafeRegister(name)
end

-- Follow the profession that is open in the Blizzard window
local function SelectOpenProf()
    if not ProfPageOpen() then
        f.blizzKey = nil
        if f.selected then f.selected = nil; return true end
        return
    end
    local key = OpenProfKey()
    -- compared with the profession last seen in Blizzard's window, not with Fieldkit's own
    -- choice: a jump from a material to another profession's recipe stays put
    if key and key ~= f.blizzKey then
        f.blizzKey = key
        if f.back then wipe(f.back) end
        f.selected = key
        -- a profession was clicked: show what to learn in it ("Useful" is gone since 11 Dec 2026)
        f.tab = "learn"
        FieldkitScroll:SetVerticalScroll(0)
        return true
    end
end

-- the game names the new profession a moment after the switch: look again briefly after
local function FollowProf()
    for _, d in ipairs({ 0, 0.15, 0.5 }) do
        C_Timer.After(d, function()
            if SelectOpenProf() and f:IsShown() then Refresh() end
        end)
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
                f.blizzKey = nil
                -- opening a profession window starts on "Learn", the "Berufe" tab on the overview
                f.tab = ProfPageOpen() and "learn" or "overview"
                SelectOpenProf()
                C_Timer.After(0, function() Dock(false) end)
                FollowProf()
            end)
            h:HookScript("OnHide", function()
                C_Timer.After(0, function() if db and not GetHost() then Undock() end end)
            end)
            if n == "ProfessionsFrame" and h.SetProfessionInfo then
                hooksecurefunc(h, "SetProfessionInfo", function() FollowProf() end)
            end
            -- switching between the "Berufe" tab and a profession inside the same window
            local page = h.CraftingPage
            if page and page.HookScript then
                page:HookScript("OnShow", function()
                    if not db then return end
                    f.tab = "learn"
                    f.blizzKey = nil
                    SelectOpenProf()
                    FollowProf()
                    if f:IsShown() then Refresh() end
                end)
                page:HookScript("OnHide", function()
                    C_Timer.After(0, function()
                        if not db or not h:IsShown() or page:IsShown() then return end
                        f.selected = nil
                        f.tab = "overview"
                        FieldkitScroll:SetVerticalScroll(0)
                        if f:IsShown() then Refresh() end
                    end)
                end)
            end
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
                C_Timer.After(0, function() if db and f.docked and not GetHost() and not GetBook() then Undock() end end)
            end)
        end
    end
end

local function AfterShow(scanFn)
    HookHosts()
    HookOpen()
    scanFn()
    SelectOpenProf()
    C_Timer.After(0, function() Dock(false) end)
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
        C_Timer.After(3, function()
            pcall(ApplyTrainerSeen)
            pcall(ApplyColors)
            ns.FillFromData()
            if f:IsShown() then Refresh() end
        end)
    elseif event == "SKILL_LINES_CHANGED" then
        if not char then return end
        ScanSkills()
        ns.FillFromData()
        if f:IsShown() then Refresh() end
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Runs just before combat lockdown starts, so hiding is still allowed
        if f:IsShown() then
            f.wasShown = true
            f:Hide()
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if f.wasShown then
            f.wasShown = nil
            if f.docked then
                if GetHost() then Dock(true) else f.docked = false end
            else
                ShowStandalone()
            end
        end
    elseif event == "TRADE_SKILL_SHOW" then
        AfterShow(ScanTrade)
    elseif event == "CRAFT_SHOW" then
        AfterShow(ScanCraft)
    elseif event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE"
        or event == "TRADE_SKILL_DATA_SOURCE_CHANGED" then
        ScanTrade()
        SelectOpenProf()
        FollowProf()
        if f:IsShown() then Refresh() end
    elseif event == "CRAFT_UPDATE" then
        ScanCraft()
        if f:IsShown() then Refresh() end
    elseif event == "LEARNED_SPELL_IN_TAB" or event == "NEW_RECIPE_LEARNED" then
        if not char then return end
        C_Timer.After(0.5, function() ns.FillFromData(); if f:IsShown() then Refresh() end end)
    elseif event == "TRACKED_RECIPE_UPDATE" then
        SoonRefresh()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if f:IsShown() and f.loading then SoonRefresh() end
    elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_LEVEL_UP" then
        if f:IsShown() then SoonRefresh() end
    elseif event == "BAG_UPDATE_DELAYED" then
        -- Bags changed: update the counts while a profession window is open
        if GetHost() then ScanTrade() end
        if f:IsShown() then SoonRefresh() end
    elseif event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
        -- remember what this trainer teaches (used by "Learn next")
        local ok, err = pcall(RecordTrainer)
        if not ok then Print("trainer scan failed: " .. tostring(err)) end
        pcall(ApplyTrainerSeen)
        if f:IsShown() then SoonRefresh() end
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
    if msg == "config" or msg == "settings" or msg == "setup" then
        if ns.ToggleSettings then ns.ToggleSettings() end
    elseif msg == "list" or msg == "liste" then
        if ns.Gather then ns.Gather.Toggle() end
    elseif msg == "kraut" or msg == "herbs" or msg == "herb" then
        local on = not (char.herbArrow == true)
        if ns.Arrow then ns.Arrow.HerbMode(on) else char.herbArrow = on end
        Print(on and "Herb arrow on." or "Herb arrow off.")
    elseif msg == "erz" or msg == "ore" then
        local on = not (char.oreArrow == true)
        if ns.Arrow then ns.Arrow.HerbMode(on, "oreArrow") else char.oreArrow = on end
        Print(on and "Ore arrow on." or "Ore arrow off.")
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
        Print("Open with the profession window: " .. (db.settings.autoOpen and "on" or "off"))
    elseif msg == "reset" then
        db.settings.pos = nil
        Print("Window position reset.")
        if f:IsShown() and not f.docked then ShowStandalone() end
    elseif msg:match("^x%s+%-?%d+$") then
        db.settings.dockX = tonumber(msg:match("(%-?%d+)"))
        Print("Extra distance to the profession window: " .. db.settings.dockX .. " pixels.")
        if f:IsShown() and f.docked then Dock(true) end
    elseif msg == "food" or msg == "foodraw" then
        -- Test: how Fieldkit reads food, potions and bandages of the selected profession
        local key = f.selected or "cooking"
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
    elseif msg == "help" then
        Print("/fk  show or hide the window")
        Print("/fk config  settings")
        Print("/fk list  show or hide the gathering list")
        Print("/fk kraut  herb arrow on/off (arrow to the nearest herb you can gather)")
        Print("/fk erz  ore arrow on/off (arrow to the nearest ore vein you can mine)")
        Print("/fk auto  open with the profession window on/off")
        Print("/fk reset  reset the window position")
        Print("/fk x 10  move the docked window 10 pixels further right (negative = left)")
        Print("/fk api  show which profession functions this client has")
    elseif msg ~= "alt" and ns.Overview then
        -- 13 Dec 2026: /fk opens the new overview, /fk alt the old window
        ns.Overview.Toggle()
    else
        if msg == "alt" then f.wantOld = true end
        if InCombatLockdown() then
            Print("Not available in combat.")
        elseif f:IsShown() then
            f:Hide()
        elseif GetHost() then
            Dock(true)
        else
            ShowStandalone()
            f.wantOld = nil
        end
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
    Craftable = function(r) return (Craftable(r)) end,
    IsPinned = IsPinned,
    SetWaypoint = SetWaypoint,
    ClearWaypoint = ClearWaypoint,
    MainFrame = f,
    RefreshMain = function() if f:IsShown() then Refresh() end end,
    UpdateToggleButton = UpdateToggleButton,
    ToggleMain = function() SlashCmdList.FIELDKIT("") end,
    ResetMain = function()
        db.settings.pos = nil
        if f:IsShown() and not f.docked then ShowStandalone() end
    end,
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
        for bag = 0, 4 do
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
            local pick, total = PickTrainers(ids, 4)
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
    -- skill a trainer really showed for this recipe (by its localized name), if any
    SeenSkill = function(key, name) return (SeenAtTrainers(key, name)) end,
    -- 11 Dec 2026: what the old "Useful" tab had, for the new list
    TrackRecipe = TrackRecipe,
    TrackedSet = TrackedSet,
    IsPinned = function(key, name) return char and IsPinned(key, name) or false end,
    RatedList = function(key) return char and RatedList(key) end,
    MyProducts = function() return char and MyProducts() or {} end,
    LinkID = LinkID,
    PinHint = function() return ns.L and ns.L.PIN_HINT end,
    ListMark = LIST_MARK,
    -- 13 Dec 2026: for the workbench (Workbench.lua)
    SkillChance = function(d, rank, kind) return SkillChance(d, rank, kind) end,
    CalcProfit = function(r) return CalcProfit(r) end,
    AuctionPrice = AuctionPrice,
    VendorPrice = VendorPrice,
    PriceAge = function(id) return PriceAge(id, AuctionAge(id)) end,
    PricesAvailable = PricesAvailable,
    Money = function(c) return GoldMoney(c):sub(2) end,
    Craftable = function(r) return (Craftable(r)) end,
    OpenWorkbench = function() if ns.Workbench then ns.Workbench.Toggle() end end,
    -- same place as the docked Fieldkit window: right of the profession window, past its side tabs
    DockX = function(host) return DockOffsetX(host) end,
    -- 13 Dec 2026: for the overview window (Overview.lua)
    OvStats = function(key)
        local pr = char and char.profs[key]
        return pr and f.OvStats(key, pr) or {}
    end,
    -- the old "Learn" tab for one profession, as its list of lines
    LearnLinesFor = function(key)
        if not char then return {} end
        local sel, srch = f.selected, f.search
        char.foldProf = char.foldProf or {}
        local fold = char.foldProf[key]
        f.selected, f.search, char.foldProf[key] = key, nil, nil
        f.hidden = f.hidden or 0
        local ok, lines = pcall(LearnLines)
        f.selected, f.search, char.foldProf[key] = sel, srch, fold
        return ok and lines or {}
    end,
    -- next rank of a profession: the lines of the old Learn tab (text, then trainers with a way)
    RankInfo = function(key)
        local pr = char and char.profs[key]
        local out = {}
        if pr and TD then pcall(RankLines, out, key, pr) end
        return out
    end,
    Soon = function() return Soon() end,
    ToggleLearnFold = function(k)
        f.openOther = f.openOther or {}
        f.openOther[k] = not f.openOther[k]
    end,
    ClearWaypoint = ClearWaypoint,
}
