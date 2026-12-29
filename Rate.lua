-- Fieldkit [Forever] - rating: does a crafted item make this character stronger right now?
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end

local GREEN = { 0.25, 1, 0.25 }
local RED   = { 1, 0.3, 0.3 }
local GREY  = { 0.7, 0.7, 0.7 }
local ORANGE = { 1, 0.6, 0.2 }

local function GetInfo(item)
    if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(item) end
    return GetItemInfo(item)
end

local function Stats(link)
    local s
    if C_Item and C_Item.GetItemStats then s = C_Item.GetItemStats(link) end
    if not s and GetItemStats then s = GetItemStats(link) end
    return s or {}
end

local function Score(stats, w)
    local sum = 0
    for k, v in pairs(stats) do
        if w[k] then sum = sum + w[k] * v end
    end
    return sum
end

local function Num(v)
    if math.abs(v - math.floor(v + 0.5)) < 0.05 then
        return string.format("%+d", math.floor(v + 0.5))
    end
    return string.format("%+.1f", v)
end

local function Line(text, color)
    return { text, color[1], color[2], color[3] }
end

-- Can this class and level wear or wield the item?
local function CanUse(cls, level, classID, subID, equipLoc, subType)
    if classID == 4 then
        if subID == 6 then
            if D.SHIELD[cls] then return true end
            return false, TX("Your class cannot use shields.", "Deine Klasse kann keine Schilde tragen.")
        end
        if subID >= 1 and subID <= 4 and equipLoc ~= "INVTYPE_CLOAK" then
            local a = D.ARMOR_CLASS[cls] or { base = 4 }
            if subID <= a.base then return true end
            if a.up and subID <= a.up then
                if level >= a.at then return true end
                return false, TX("You can wear %s from level %d.", "%s kannst du ab Stufe %d tragen."):format(subType or TX("this armor", "Diese Rüstung"), a.at)
            end
            return false, TX("Your class cannot wear this: %s.", "Deine Klasse kann das nicht tragen: %s."):format(subType or TX("armor", "Rüstung"))
        end
        return true
    elseif classID == 2 then
        local w = D.WEAPONS[cls]
        if not w or w[subID] then return true end
        return false, TX("Your class cannot use this: %s.", "Deine Klasse kann das nicht benutzen: %s."):format(subType or TX("weapon", "Waffe"))
    end
    return true
end

-- 29 Dec 2026 (Andreas): a hunter can wield a thrown weapon, but shots need a bow, crossbow or gun
function ns.NoThrow(cls, classID, subID) return cls == "HUNTER" and classID == 2 and subID == 16 end

local function RateGear(link, minLevel, equipLoc, classID, subID, subType)
    local _, cls = UnitClass("player")
    local level = UnitLevel("player")
    local slots = D.SLOTS[equipLoc]
    if not slots then
        return { state = "no", lines = { Line(TX("No bonus for your character (cosmetic item).", "Kein Vorteil für deinen Charakter (nur Aussehen)."), RED) } }
    end
    local ok, why = CanUse(cls, level, classID, subID, equipLoc, subType)
    if ok and ns.NoThrow(cls, classID, subID) then
        ok, why = false, TX("Thrown weapon: no replacement for a hunter's bow or gun.", "Wurfwaffe: für Jäger kein Ersatz für Bogen oder Schusswaffe.")
    end
    if not ok then
        return { state = "no", lines = { Line(why, RED) } }
    end

    local w = D.WEIGHTS[cls] or D.WEIGHTS.DEFAULT
    local new = Stats(link)
    local newScore = Score(new, w)

    -- Compare with the weaker of the possible slots (rings, trinkets)
    local cmpLink, cmpStats, cmpScore
    for _, s in ipairs(slots) do
        local eq = GetInventoryItemLink("player", s)
        local st = eq and Stats(eq) or {}
        local sc = Score(st, w)
        if cmpScore == nil or sc < cmpScore then
            cmpScore, cmpLink, cmpStats = sc, eq, st
        end
    end

    local lines = {}
    if cmpLink then
        lines[#lines + 1] = Line(TX("Compared with what you wear: ", "Verglichen mit dem, was du trägst: ") .. cmpLink, GREY)
    else
        lines[#lines + 1] = Line(TX("This slot is empty right now.", "Dieser Platz ist gerade leer."), GREY)
    end

    -- Stat differences, most important first
    local keys, seen = {}, {}
    for k in pairs(new) do if not seen[k] then seen[k] = true; keys[#keys + 1] = k end end
    for k in pairs(cmpStats) do if not seen[k] then seen[k] = true; keys[#keys + 1] = k end end
    local diffs = {}
    for _, k in ipairs(keys) do
        local d = (new[k] or 0) - (cmpStats[k] or 0)
        if math.abs(d) > 0.001 then
            diffs[#diffs + 1] = { key = k, d = d, weight = (w[k] or 0) * math.abs(d) }
        end
    end
    table.sort(diffs, function(a, b) return a.weight > b.weight end)
    for _, x in ipairs(diffs) do
        local label = _G[x.key] or x.key
        lines[#lines + 1] = Line(Num(x.d) .. " " .. label, x.d > 0 and GREEN or RED)
    end
    if #diffs == 0 then
        lines[#lines + 1] = Line(TX("Same stats as what you wear.", "Gleiche Werte wie das, was du trägst."), GREY)
    end

    -- 23 Dec 2026: a weapon skill still to be learned from a weapon master
    if ns.Upgrades and ns.Upgrades.Unlearned(ns.FK.Char(), link) == true then
        lines[#lines + 1] = Line(TX("Learn this first (weapon master): %s", "Das musst du erst lernen (Waffenmeister): %s"):format((ns.Upgrades.ArmName(link))), ORANGE)
        return { state = "no", lines = lines }
    end
    if (minLevel or 0) > level then
        lines[#lines + 1] = Line(TX("Requires level %d. Check again then.", "Braucht Stufe %d. Dann noch einmal nachsehen."):format(minLevel), ORANGE)
        return { state = "no", lines = lines }
    end
    -- 23 Dec 2026: the same judgement as the window "Upgrades" (talents, two-handed weapons), so the
    -- green + and Upgrades never contradict each other
    local gain = newScore - cmpScore
    local better = gain > 0.001
    local own = ns.Upgrades and ns.Upgrades.Gain(ns.FK.Char(), link)
    if own then gain, better = own, own >= ns.Upgrades.MIN_GAIN end
    if better then
        lines[#lines + 1] = Line(TX("Upgrade for you right now.", "Jetzt eine Verbesserung für dich."), GREEN)
        return { state = "up", lines = lines, gain = gain }
    end
    lines[#lines + 1] = Line(TX("Not better than what you wear.", "Nicht besser als das, was du trägst."), RED)
    return { state = "no", lines = lines }
end

------------------------------------------------------------
-- Consumables: read the effect from the tooltip so food can be compared with food
------------------------------------------------------------
-- Consumable subclasses that are ranked against each other
local RANKED = { [1] = "potion", [5] = "food", [7] = "bandage" }

local HEALTH_WORDS = { "health", "gesundheit", "leben" }
local MANA_WORDS = { "mana" }
local TIME_WORDS = { "sec", "sek", "min", "std", "hour", "stunde" }
local WELLFED_WORDS = { "well fed", "satt" }

local scanTip
local function TooltipText(link)
    if not scanTip then
        scanTip = CreateFrame("GameTooltip", "FieldkitScanTip", nil, "GameTooltipTemplate")
        scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
    end
    scanTip:ClearLines()
    scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
    local ok = pcall(scanTip.SetHyperlink, scanTip, link)
    if not ok then return nil end
    local parts = {}
    for i = 2, scanTip:NumLines() do
        local fs = _G["FieldkitScanTipTextLeft" .. i]
        local t = fs and fs:GetText()
        if t and t ~= "" then parts[#parts + 1] = t end
    end
    if #parts == 0 then return nil end
    return table.concat(parts, " "):lower()
end

local function StartsWithAny(word, list)
    for _, w in ipairs(list) do
        if word:sub(1, #w) == w then return true end
    end
    return false
end

local function FindAny(text, list)
    for _, w in ipairs(list) do
        local p = text:find(w, 1, true)
        if p then return p end
    end
end

local consumeCache = {}

-- Stat words in English and German (tooltip text is lower-cased)
local STAT_WORDS = {
    { label = TX("Strength", "Stärke"),  words = { "strength", "stärke" } },
    { label = TX("Agility", "Beweglichkeit"),   words = { "agility", "beweglichkeit" } },
    { label = TX("Stamina", "Ausdauer"),   words = { "stamina", "ausdauer" } },
    { label = TX("Intellect", "Intelligenz"), words = { "intellect", "intelligenz" } },
    { label = TX("Spirit", "Willenskraft"),    words = { "spirit", "willenskraft" } },
    { label = TX("Armor", "Rüstung"),     words = { "armor", "rüstung" } },
    { label = TX("Attack Power", "Angriffskraft"), words = { "attack power", "angriffskraft" } },
    { label = TX("Spell Power", "Zaubermacht"),  words = { "spell power", "zaubermacht", "zauberschaden" } },
}
local XP_WORDS = { "experience", "erfahrung" }

-- Returns { group, score, hp, mp, stats = {label = n}, statSum, xp, buff } or nil if not readable yet
function ns.ConsumableInfo(link)
    if consumeCache[link] then return consumeCache[link] end
    local _, _, _, _, _, _, _, _, _, _, _, classID, subID = GetInfo(link)
    if classID ~= 0 or not RANKED[subID] then return nil end
    local text = TooltipText(link)
    if not text then return nil end

    -- Restored health and mana: number directly followed by the word
    local hp, mp = 0, 0
    for num, word in text:gmatch("(%d+)%s*([^%s%d%.,:]*)") do
        local n = tonumber(num) or 0
        if StartsWithAny(word, HEALTH_WORDS) then hp = math.max(hp, n) end
        if StartsWithAny(word, MANA_WORDS) then mp = math.max(mp, n) end
    end

    -- Buff stats: a number followed by a phrase that names one or more stats,
    -- e.g. "1 stärke" or "2 ausdauer und willenskraft" (= 2 of each)
    local stats, statSum = {}, 0
    for num, phrase in text:gmatch("(%d+)%s+([^%.,;:%d%%]+)") do
        if not StartsWithAny(phrase, TIME_WORDS) and not StartsWithAny(phrase, HEALTH_WORDS)
            and not StartsWithAny(phrase, MANA_WORDS) then
            local n = tonumber(num) or 0
            for _, st in ipairs(STAT_WORDS) do
                if FindAny(phrase, st.words) then
                    stats[st.label] = math.max(stats[st.label] or 0, n)
                end
            end
        end
    end
    for _, v in pairs(stats) do statSum = statSum + v end

    -- Experience bonus, usually given in percent
    local xp = 0
    if FindAny(text, XP_WORDS) then
        for num in text:gmatch("(%d+)%s*%%") do xp = math.max(xp, tonumber(num) or 0) end
        if xp == 0 then xp = 1 end
    end

    local buff = statSum > 0 or xp > 0 or FindAny(text, WELLFED_WORDS) ~= nil
    local info = {
        group = RANKED[subID], hp = hp, mp = mp, stats = stats, statSum = statSum, xp = xp, buff = buff,
        score = hp + mp + (buff and 500 or 0) + 100 * statSum + 20 * xp,
    }
    consumeCache[link] = info
    return info
end

function ns.DescribeConsumable(c)
    local parts = {}
    if c.hp > 0 then parts[#parts + 1] = c.hp .. TX(" health", " Gesundheit") end
    if c.mp > 0 then parts[#parts + 1] = c.mp .. " mana" end
    for label, n in pairs(c.stats) do parts[#parts + 1] = "+" .. n .. " " .. label end
    if c.xp > 1 then
        parts[#parts + 1] = "+" .. c.xp .. TX("% experience", "% Erfahrung")
    elseif c.xp == 1 then
        parts[#parts + 1] = TX("experience bonus", "Erfahrungsbonus")
    end
    if c.buff and c.statSum == 0 and c.xp == 0 then parts[#parts + 1] = "buff" end
    if #parts == 0 then return TX("no readable effect", "keine lesbare Wirkung") end
    return table.concat(parts, ", ")
end

-- For /fk food: the raw tooltip text Fieldkit reads
function ns.DebugTooltipText(link)
    return TooltipText(link)
end

-- "Classes: Rogue" in the tooltip (29 Dec 2026, Andreas: rogue bracers for his hunter): the game has
-- no function for it, so the line is read once for each item. link -> { CLASS = true } or false (all)
local onlyFor = {}
local function AllowedFor(cls, link)
    local set = onlyFor[link]
    if set == nil then
        local get = C_TooltipInfo and C_TooltipInfo.GetHyperlink
        if not get then return true end
        local ok, data = pcall(get, link)
        if not (ok and data and data.lines and #data.lines > 1) then return true end -- not loaded yet: ask again
        set = false
        local head = (ITEM_CLASSES_ALLOWED or (DE and "Klassen: %s" or "Classes: %s")):match("^(.-)%%") or ""
        for _, l in ipairs(data.lines) do
            local t = l.leftText
            if type(t) == "string" and not (issecretvalue and issecretvalue(t)) then
                t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                if head ~= "" and t:sub(1, #head) == head then
                    set = {}
                    for name in t:sub(#head + 1):gmatch("[^,]+") do
                        name = name:match("^%s*(.-)%s*$")
                        for _, names in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
                            for token, n in pairs(names) do if n == name then set[token] = true end end
                        end
                    end
                    if not next(set) then set = false end -- names not understood: rather allow it
                end
            end
        end
        onlyFor[link] = set
    end
    return not set or set[cls] == true
end

-- For other characters (11 Dec 2026, Chars.lua): can a class use it, and its value for a class
ns.GearCanUse = function(cls, level, link)
    local _, _, _, _, _, _, subType, _, equipLoc, _, _, classID, subID = GetInfo(link)
    if not equipLoc or not D.SLOTS[equipLoc] then return false end
    if not CanUse(cls, level or 60, classID, subID, equipLoc, subType) or ns.NoThrow(cls, classID, subID) then return false end
    return AllowedFor(cls, link)
end
ns.GearScore = function(link, cls)
    return Score(Stats(link), D.WEIGHTS[cls] or D.WEIGHTS.DEFAULT)
end

-- Returns { state = "up" | "no" | "unknown", lines = { {text, r, g, b}, ... }, loading = bool }
function ns.Rate(link)
    if type(link) ~= "string" or link == "" then
        return { state = "unknown", lines = { Line(TX("No item information for this recipe.", "Keine Angaben zum Gegenstand dieses Rezepts."), GREY) } }
    end
    if not link:find("item:", 1, true) then
        return { state = "unknown", lines = { Line(TX("Enchantment: Fieldkit cannot rate this yet.", "Verzauberung: Das kann Fieldkit noch nicht bewerten."), GREY) } }
    end
    local name, _, _, _, minLevel, _, subType, _, equipLoc, _, _, classID, subID = GetInfo(link)
    if not name then
        return { state = "unknown", loading = true, lines = { Line(TX("Item data is still loading...", "Die Daten werden noch geladen ..."), GREY) } }
    end
    local level = UnitLevel("player")
    minLevel = minLevel or 0

    if classID == 2 or classID == 4 then
        return RateGear(link, minLevel, equipLoc, classID, subID, subType)
    elseif classID == 0 then
        if minLevel > level then
            return { state = "no", lines = { Line(TX("Requires level %d.", "Braucht Stufe %d."):format(minLevel), ORANGE) } }
        end
        return { state = "up", lines = { Line(TX("Consumable you can use now.", "Verbrauchbar, kannst du jetzt benutzen."), GREEN) } }
    elseif classID == 6 then
        local _, cls = UnitClass("player")
        if cls == "HUNTER" and minLevel <= level then
            return { state = "up", lines = { Line(TX("Ammunition you can use now.", "Munition, die du jetzt benutzen kannst."), GREEN) } }
        end
        return { state = "no", lines = { Line(TX("Ammunition, only useful for hunters.", "Munition, nur für Jäger nützlich."), RED) } }
    elseif classID == 7 or classID == 5 then
        return { state = "no", lines = { Line(TX("Material: used to make other items, no direct bonus.", "Material für andere Gegenstände, kein direkter Vorteil."), RED) } }
    end
    return { state = "no", lines = { Line(TX("No direct bonus for your character.", "Kein direkter Vorteil für deinen Charakter."), RED) } }
end
