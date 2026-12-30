-- Fieldkit [Forever] - upgrades (23 Dec 2026, Andreas)
-- What this character can craft (learned recipes only) that makes one of my characters stronger.
-- Page 1: every character with what helps right now (green) and, for a chosen number of levels
-- ahead, what comes later (orange); with a switch also recipes to learn from trainers or vendors
-- (blue) and ready-made things to buy from vendors (gold, 29 Dec 2026). Page 2: one character with
-- every slot, worn against craftable.
-- Judged by talent tree, not by class alone. Every character saves what it wears, its talents and
-- its experience, so the others can be judged while they are logged out.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local UP = {}
ns.Upgrades = UP

local W, H = 820, 642
local GOLD, GREY, GREEN, ORANGE, BLUE = "|cffffd100", "|cff9d9d9d", "|cff40ff40", "|cffffb84d", "|cff7cc0ff"
local DE = GetLocale() == "deDE"
local TX = ns.TX
local function FK() return ns.FK end
local function S()
    FieldkitDB = FieldkitDB or {}
    FieldkitDB.settings = FieldkitDB.settings or {}
    return FieldkitDB.settings
end
local function Chars() return (FieldkitDB and FieldkitDB.chars) or {} end
local MyKey = ns.MyKey
local ShortName = ns.ShortName
local function Num(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return type(v) == "number" and v or nil
end

------------------------------------------------------------
-- Talent trees: names and stat weights, in the order of the game's talent window
------------------------------------------------------------
local TREES = {
    WARRIOR = { { "Arms", "Waffen" }, { "Fury", "Furor" }, { "Protection", "Schutz" } },
    PALADIN = { { "Holy", "Heilig" }, { "Protection", "Schutz" }, { "Retribution", "Vergeltung" } },
    HUNTER  = { { "Beast Mastery", "Tierherrschaft" }, { "Marksmanship", "Treffsicherheit" }, { "Survival", "Überleben" } },
    ROGUE   = { { "Assassination", "Meucheln" }, { "Combat", "Kampf" }, { "Subtlety", "Täuschung" } },
    PRIEST  = { { "Discipline", "Disziplin" }, { "Holy", "Heilig" }, { "Shadow", "Schatten" } },
    SHAMAN  = { { "Elemental", "Elementar" }, { "Enhancement", "Verstärkung" }, { "Restoration", "Wiederherstellung" } },
    MAGE    = { { "Arcane", "Arkan" }, { "Fire", "Feuer" }, { "Frost", "Frost" } },
    WARLOCK = { { "Affliction", "Gebrechen" }, { "Demonology", "Dämonologie" }, { "Destruction", "Zerstörung" } },
    DRUID   = { { "Balance", "Gleichgewicht" }, { "Feral Combat", "Wilder Kampf" }, { "Restoration", "Wiederherstellung" } },
}

local K = {
    STR = "ITEM_MOD_STRENGTH_SHORT", AGI = "ITEM_MOD_AGILITY_SHORT", STA = "ITEM_MOD_STAMINA_SHORT",
    INT = "ITEM_MOD_INTELLECT_SHORT", SPI = "ITEM_MOD_SPIRIT_SHORT", ARMOR = "RESISTANCE0_NAME",
    DPS = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", AP = "ITEM_MOD_ATTACK_POWER_SHORT",
    RAP = "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", SP = "ITEM_MOD_SPELL_POWER_SHORT",
    HEAL = "ITEM_MOD_SPELL_HEALING_DONE_SHORT", DEF = "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT",
    BLOCK = "ITEM_MOD_BLOCK_VALUE_SHORT", CRIT = "ITEM_MOD_CRIT_RATING_SHORT",
    HIT = "ITEM_MOD_HIT_RATING_SHORT", MP5 = "ITEM_MOD_MANA_REGENERATION_SHORT",
}
-- What one point is worth. DPS = damage per second of a melee weapon, RDPS = of a bow, gun or wand.
local STRMELEE = { STR = 1, AGI = 0.6, STA = 0.7, SPI = 0.05, ARMOR = 0.02, DPS = 3, RDPS = 0.3, AP = 0.5, CRIT = 9, HIT = 9, DEF = 0.1 }
local TANK     = { STR = 0.7, AGI = 0.6, STA = 1.2, INT = 0.1, SPI = 0.05, ARMOR = 0.05, DPS = 1.5, RDPS = 0.2, AP = 0.3, CRIT = 4, HIT = 6, DEF = 1.2, BLOCK = 0.5 }
local AGIMELEE = { STR = 0.5, AGI = 1, STA = 0.6, SPI = 0.05, ARMOR = 0.015, DPS = 3, RDPS = 0.2, AP = 0.45, CRIT = 10, HIT = 10 }
local RANGED   = { STR = 0.05, AGI = 1, STA = 0.5, INT = 0.25, SPI = 0.1, ARMOR = 0.01, DPS = 0.3, RDPS = 3, AP = 0.05, RAP = 0.45, CRIT = 9, HIT = 9, MP5 = 0.4 }
local NUKE     = { INT = 1, SPI = 0.4, STA = 0.6, ARMOR = 0.01, DPS = 0.05, RDPS = 0.6, SP = 1.1, CRIT = 7, HIT = 8, MP5 = 0.8 }
local HEALER   = { INT = 1, SPI = 0.7, STA = 0.5, ARMOR = 0.01, DPS = 0.05, RDPS = 0.4, SP = 0.6, HEAL = 0.9, CRIT = 5, MP5 = 1.5 }
local function With(base, t)
    local o = {}
    for k, v in pairs(base) do o[k] = v end
    for k, v in pairs(t) do o[k] = v end
    return o
end
local WEIGHTS = {
    WARRIOR = { STRMELEE, With(STRMELEE, { AGI = 0.7, CRIT = 10 }), TANK },
    PALADIN = { With(HEALER, { ARMOR = 0.015 }), With(TANK, { INT = 0.3, SP = 0.3 }), With(STRMELEE, { INT = 0.2, SP = 0.2 }) },
    HUNTER  = { RANGED, RANGED, With(RANGED, { STA = 0.65, DPS = 0.5 }) },
    ROGUE   = { AGIMELEE, AGIMELEE, AGIMELEE },
    PRIEST  = { HEALER, HEALER, With(NUKE, { SPI = 0.6 }) },
    SHAMAN  = { With(NUKE, { MP5 = 1 }), With(STRMELEE, { INT = 0.25, SP = 0.15 }), HEALER },
    MAGE    = { NUKE, NUKE, NUKE },
    WARLOCK = { With(NUKE, { STA = 0.8 }), With(NUKE, { STA = 1 }), NUKE },
    DRUID   = { NUKE, With(AGIMELEE, { STR = 0.9, AGI = 0.9, STA = 0.8, ARMOR = 0.03, DPS = 1 }), HEALER },
}
-- the older weights per class stay for a character without talents
local function WeightsFor(cls, tree)
    local w = tree and WEIGHTS[cls] and WEIGHTS[cls][tree]
    if w then return w, true end
    return D.WEIGHTS[cls] or D.WEIGHTS.DEFAULT, false
end

------------------------------------------------------------
-- Items
------------------------------------------------------------
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local RANGED_LOC = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }
local pending = false   -- an item was not in the game's memory yet: look again when it arrives

-- "item:2304::::" without color and name: those are in the client language of the day it was saved
local function Bare(link) return type(link) == "string" and link:match("item:[%-%d:]+") or nil end
local function Info(link)
    local name, _, q, ilvl, minLevel, _, _, _, loc, icon, _, classID, _, bind = GII(link)
    if not name then
        pending = true
        local id = tonumber(link:match("item:(%d+)"))
        if id and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        return nil
    end
    return { name = name, q = q or 1, min = minLevel or 0, ilvl = ilvl or 0, loc = loc, icon = icon, class = classID, bind = bind }
end
local statCache = {}
local function Stats(link)
    if statCache[link] then return statCache[link] end
    local s
    if C_Item and C_Item.GetItemStats then s = C_Item.GetItemStats(link) end
    if not s and GetItemStats then s = GetItemStats(link) end
    if s and next(s) then statCache[link] = s end
    return s or {}
end
local function Score(link, cls, tree)
    if not link then return 0 end
    local w, own = WeightsFor(cls, tree)
    local s, sum = Stats(link), 0
    local ranged = own and s[K.DPS] and RANGED_LOC[(select(9, GII(link)))]
    for k, v in pairs(s) do
        local f
        if own then
            for short, key in pairs(K) do
                if key == k then f = w[(ranged and short == "DPS") and "RDPS" or short]; break end
            end
        else
            f = w[k]
        end
        if f then sum = sum + f * v end
    end
    return sum
end
local function TwoHand(link) return link and select(9, GII(link)) == "INVTYPE_2HWEAPON" end

-- what a new item replaces: the worn links, and the slot it goes to
local function Replaces(c, loc, cls, tree)
    local wear, slots = c.wear, D.SLOTS[loc]
    if loc == "INVTYPE_2HWEAPON" then return { wear[16], wear[17] }, 16 end
    -- a shield or off-hand next to a two-handed weapon would cost that weapon
    if slots[1] == 17 and TwoHand(wear[16]) then return { wear[16] }, 17 end
    local best, bestV
    for _, s in ipairs(slots) do
        local v = wear[s] and Score(wear[s], cls, tree) or -1
        if not bestV or v < bestV then best, bestV = s, v end
    end
    return { wear[best] }, best
end

-- the talent tree a character is judged by: chosen by hand, else the one with the most points
local function TreeOf(c)
    if c.upTree then return c.upTree, false end
    local best, n = nil, 0
    for i = 1, 3 do
        local p = c.talents and c.talents[i] or 0
        if p > n then best, n = i, p end
    end
    return best, true
end

-- Weapon skills (23 Dec 2026, Andreas: a two-handed mace was green for a shaman who may not have
-- learned them). A class can use a weapon only once a weapon master has taught it.
-- weapon subclass -> { skill line, spell, name, who teaches it: Alliance, Horde { map, name } }
local BULIWYF, BIXI, WOO, ILYENIA = { 1455, "Buliwyf Stonehand" }, { 1455, "Bixi Wobblebonk" }, { 1453, "Woo Ping" }, { 1457, "Ilyenia Moonfire" }
local HANASHI, SAYOC, ANSEKHWA, ARCHIBALD = { 1454, "Hanashi" }, { 1454, "Sayoc" }, { 1456, "Ansekhwa" }, { 1458, "Archibald" }
local ARMS = {
    [0]  = { 44, 196, BULIWYF, HANASHI },    [1]  = { 172, 197, BULIWYF, HANASHI },
    [2]  = { 45, 264, ILYENIA, HANASHI },    [3]  = { 46, 266, BULIWYF, ANSEKHWA },
    [4]  = { 54, 198, BULIWYF, ANSEKHWA },   [5]  = { 160, 199, BULIWYF, ANSEKHWA },
    [6]  = { 229, 200, WOO, ARCHIBALD },     [7]  = { 43, 201, WOO, ARCHIBALD },
    [8]  = { 55, 202, WOO, ARCHIBALD },      [10] = { 136, 227, WOO, HANASHI },
    [13] = { 473, 15590, BULIWYF, SAYOC },   [15] = { 173, 1180, BIXI, SAYOC },
    [16] = { 176, 2567, BIXI, HANASHI },     [18] = { 226, 5011, BIXI, ARCHIBALD },
    [19] = { 228, 5009 },
}
local function WeaponSub(link)
    local _, _, _, _, _, _, _, _, _, _, _, class, sub = GII(link)
    return class == 2 and sub or nil
end
local function KnowsArm(a)
    if (IsPlayerSpell and IsPlayerSpell(a[2])) or (IsSpellKnown and IsSpellKnown(a[2])) then return true end
    local fn = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID
    if not fn then return false end
    local ok, x, rank = pcall(fn, a[1])
    if not ok then return false end
    if type(x) == "table" then rank = x.skillRank or x.rank end
    return (Num(rank) or 0) > 0
end
local function SaveArms()
    local c = FK() and FK().Char()
    if not c then return end
    local t, any = {}, false
    for sub, a in pairs(ARMS) do
        if KnowsArm(a) then t[sub], any = true, true end
    end
    -- what is in the hands can be used for sure: if the game does not name it, its answer is no good
    for _, slot in ipairs({ 16, 18 }) do
        local link = Bare(GetInventoryItemLink("player", slot))
        local sub = link and WeaponSub(link)
        if sub and ARMS[sub] and not t[sub] then any = false end
    end
    if any then c.arms = t end
end
-- true: not learned yet, "?": not known (log in once), nil: fine, or no weapon of that kind
function UP.Unlearned(c, link)
    link = Bare(link)
    local sub = link and WeaponSub(link)
    if not (c and sub and ARMS[sub]) then return nil end
    if c.arms then return not c.arms[sub] or nil end
    for _, slot in ipairs({ 16, 18 }) do
        local w = c.wear and c.wear[slot]
        if w and WeaponSub(w) == sub then return nil end
    end
    return "?"
end
-- "Two-Handed Maces", and who teaches it
function UP.ArmName(link)
    local sub = WeaponSub(Bare(link))
    local a = ARMS[sub]
    local fn = (C_Item and C_Item.GetItemSubClassInfo) or GetItemSubClassInfo
    local name = fn and fn(2, sub) or TX("this weapon", "diese Waffe")
    local m = a and a[UnitFactionGroup("player") == "Horde" and 4 or 3]
    local where = m and (m[2] .. " (" .. tostring(FK().ZoneName(m[1]) or "?") .. ")") or nil
    return name, where
end

-- gain of an item for a character; nil = unknown (never logged in since this window exists)
function UP.Gain(c, link)
    local cls = c and c.info and c.info.class
    link = Bare(link)
    if not (cls and c.wear and link) then return nil end
    local i = Info(link)
    if not (i and D.SLOTS[i.loc]) then return nil end
    -- Worn things the game has not loaded yet would count as nothing, and everything would look better
    -- (29 Dec 2026, Andreas: a worse robe for Wilhelm). Ask for them and judge when they are there.
    if i.loc == "INVTYPE_2HWEAPON" or D.SLOTS[i.loc][1] == 17 then
        if c.wear[16] and not Info(c.wear[16]) or c.wear[17] and not Info(c.wear[17]) then return nil end
    end
    for _, s in ipairs(D.SLOTS[i.loc]) do
        if c.wear[s] and not Info(c.wear[s]) then return nil end
    end
    local tree = TreeOf(c)
    local olds, slot = Replaces(c, i.loc, cls, tree)
    local old = 0
    for _, l in pairs(olds) do old = old + Score(l, cls, tree) end
    return Score(link, cls, tree) - old, slot, olds
end

------------------------------------------------------------
-- What this character can craft for whom
------------------------------------------------------------
local MIN_GAIN = 0.25    -- less is no real advantage
UP.MIN_GAIN = MIN_GAIN
local function Candidates()
    local out, profs = {}, {}
    local me = FK().Char()
    for _, key in ipairs(D.ORDER) do
        local rec = me and me.recipes and me.recipes[key]
        local any = false
        for _, r in ipairs(rec and me.profs and me.profs[key] and rec.list or {}) do
            local link = Bare(r.link)
            local i = link and Info(link)
            if i and (i.class == 2 or i.class == 4) and D.SLOTS[i.loc] then
                any = true
                out[#out + 1] = { key = key, r = r, link = link, i = i }
            end
        end
        if any then profs[#profs + 1] = key end
    end
    return out, profs
end

-- Recipes this character could learn (23 Dec 2026, Andreas): from a trainer or a vendor of my faction,
-- at most REACH skill points away. Drops and quests stay out.
local REACH = 10
local studyList, studySig
local function LearnAt(id, e) return FK().SeenSkill(id) or e[9] or 1 end
local function Studies(out)
    local me = FK().Char()
    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not (me and me.profs and ns.RecipeData and ns.Sources and instant) then return {} end
    local sig = ""
    for _, key in ipairs(D.ORDER) do
        local pr = me.profs[key]
        if pr then sig = sig .. key .. (pr.rank or 0) .. "/" .. #(me.recipes and me.recipes[key] and me.recipes[key].list or {}) .. " " end
    end
    if sig ~= studySig then
        studySig, studyList = sig, {}
        for _, key in ipairs(D.ORDER) do
            local pr = me.profs[key]
            for id, e in pairs(pr and ns.RecipeData.profs[key] or {}) do
                local ways = e[14] or ""
                if e[2] and e[2] > 0 and (e[25] or ways:find("T", 1, true) or ways:find("V", 1, true))
                    and LearnAt(id, e) <= (pr.rank or 0) + REACH then
                    local _, _, _, loc, _, class = instant(e[2])
                    if (class == 2 or class == 4) and D.SLOTS[loc] and not FK().Known(key, id) then
                        local ok, src = pcall(ns.Sources.Collect, key, id, e[1])
                        if ok and src and (src.T or src.V) then
                            local reagents = {}
                            for i = 1, #(e[11] or {}), 2 do reagents[#reagents + 1] = { ids = { e[11][i] }, need = e[11][i + 1] } end
                            studyList[#studyList + 1] = { key = key, link = "item:" .. e[2], study = LearnAt(id, e), e = e, sold = not src.T,
                                r = { recipeID = id, name = FK().SpellName(id) or e[1], link = "item:" .. e[2], reagents = reagents } }
                        end
                    end
                end
            end
        end
    end
    local profs = {}
    -- 26 Dec 2026 (Andreas): recipes for Favor crowded out all others. Left out here, before the best
    -- one per slot is picked, so the next best recipe takes the place.
    local noFavor = S().upNoFavor and ns.Vendors and ns.Vendors.FavorOnly
    for _, x in ipairs(studyList) do
        x.i = Info(x.link)
        if noFavor and x.favor == nil then x.favor = x.sold and noFavor(x.e[12]) or false end -- asks every vendor, so only once
        if x.i and not (noFavor and x.favor) then
            local pr = me.profs[x.key]
            x.miss = math.max(0, x.study - (pr.rank or 0))
            x.rank, x.cap = pr.rank or 0, (pr.max or 0) > 0 and pr.max or 300
            out[#out + 1] = x
            profs[x.key] = true
        end
    end
    return profs
end
-- Ready-made armor and weapons from vendors (29 Dec 2026, Andreas). The game loads what it does not
-- know yet, BATCH at a time; goodsN goes up when more is known, then the characters are judged anew.
do -- a file can only have 200 locals
local BATCH = 80
local goods, goodsFrom, goodsN, goodsTimer = {}, nil, 0, nil
function UP.Goods()
    if S().upNoBuy or not (ns.Vendors and ns.Vendors.Gear) then return nil end
    local list = ns.Vendors.Gear()
    if list ~= goodsFrom then
        local old = {}
        for _, x in ipairs(goods) do old[x.id] = x end
        goodsFrom, goods, goodsN = list, {}, goodsN + 1
        for _, e in ipairs(list) do
            local x = old[e.id] or { id = e.id, link = "item:" .. e.id, r = {}, buy = true }
            x.price = e.price
            goods[#goods + 1] = x
        end
    end
    local now, asked, open = GetTime(), 0, false
    for _, x in ipairs(goods) do
        if not x.i and (x.tries or 0) <= 3 then
            if GII(x.link) then
                x.i, goodsN = Info(x.link), goodsN + 1
                -- no level on it, but far too good: made for the level that such items normally need
                if x.i.min == 0 and x.i.ilvl > 10 then x.i.min = math.min(60, x.i.ilvl - 5) end
            elseif not x.askT or now - x.askT > 5 then
                if asked < BATCH then
                    asked, x.askT, x.tries = asked + 1, now, (x.tries or 0) + 1
                    if x.tries <= 3 then Info(x.link) end -- asks the game for it
                end
                open = true
            else
                open = true
            end
        end
    end
    -- more to ask for: come back, also when the game does not answer
    if open and not goodsTimer then
        goodsTimer = C_Timer.NewTimer(0.6, function() goodsTimer = nil; if UP.Refresh then UP.Refresh() end end)
    end
    return goods
end
-- the best thing to buy for every slot: wearable now, else within the levels looked ahead.
-- Kept until the character, the switches or the list of goods change.
local buyCache = {}
function UP.BestBuys(ck, c, cls, level, tree, ahead, list)
    local sig = { cls, level, tree or 0, ahead, goodsN, c.arms and 1 or 0 }
    for slot = 1, 18 do
        local w = c.wear[slot]
        sig[#sig + 1] = w and (w .. (Info(w) and "" or "?")) or "-" -- "?": not loaded yet, judge again later
    end
    for sub in pairs(ARMS) do if c.arms and c.arms[sub] then sig[6] = sig[6] + 2 ^ sub end end
    sig = table.concat(sig, "/")
    local b = buyCache[ck]
    if b and b.sig == sig then return b end
    b = { sig = sig, now = {}, later = {}, any = false }
    for _, x in ipairs(list) do
        if x.i and x.i.min - level <= ahead and ns.GearCanUse(cls, 60, x.link) then
            b.any = true
            local need = x.i.min
            if not ns.GearCanUse(cls, level, x.link) then need = math.max(need, 40) end -- mail or plate
            local learn = UP.Unlearned(c, x.link)
            if learn == true and WeaponSub(x.link) == 6 then need = math.max(need, 20) end
            if learn ~= "?" and need - level <= ahead then
                local gain, slot, olds = UP.Gain(c, x.link)
                -- it costs money: at least a tenth better than what is worn
                if gain and gain >= MIN_GAIN and gain >= 0.1 * (Score(x.link, cls, tree) - gain) then
                    local two = x.i.loc == "INVTYPE_2HWEAPON" and c.wear[17] and true or nil
                    local t = need <= level and not learn and not two and b.now or b.later
                    local u = t[slot]
                    -- as good but cheaper wins too
                    if not u or gain > u.gain or (gain == u.gain and x.price < u.x.price) then
                        t[slot] = { x = x, ck = ck, gain = gain, slot = slot, olds = olds, need = need, lv = need - level, learn = learn, two = two }
                    end
                end
            end
        end
    end
    buyCache[ck] = b
    return b
end

end
-- "59s 6c": the two biggest coins, short enough to stand under an icon
function UP.ShortPrice(c)
    c = math.floor((c or 0) + 0.5)
    local g, si, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local function coin(n, tex) return n .. "|TInterface\\MoneyFrame\\UI-" .. tex .. "Icon:11:11|t" end
    if g > 0 then return coin(g, "Gold") .. (si > 0 and g < 100 and (" " .. coin(si, "Silver")) or "") end
    if si > 0 then return coin(si, "Silver") .. (k > 0 and (" " .. coin(k, "Copper")) or "") end
    return coin(k, "Copper")
end

-- what else it takes to get the recipe: reputation, a quest
local function Condition(x)
    local e, out = x.e, {}
    if e[20] then
        local rank = e[21] and ns.L and ns.L.REP_RANK and ns.L.REP_RANK[e[21]]
        out[#out + 1] = TX("reputation: ", "Ruf: ") .. (ns.FactionName(e[20]) or "?") .. (rank and (" " .. rank) or "")
    end
    if e[24] then out[#out + 1] = "Quest: " .. ns.QuestTitle(e[24][1], e[24][2]) end
    return #out > 0 and table.concat(out, ", ") or nil
end
-- the nearest trainer or vendor for a recipe: { kind, name, zone, price, way }
local function SourceOf(x)
    local ok, src = pcall(ns.Sources.Collect, x.key, x.r.recipeID, x.r.name)
    if not (ok and src) then return nil end
    local best, d
    for _, kind in ipairs({ "T", "V" }) do
        for _, e in ipairs(src[kind] or {}) do
            local v = e.way and ns.Src.WayScore(e.way) or 1e9
            if not d or v < d then
                d = v
                best = { kind = kind, name = e.short, zone = e.zone, way = e.way,
                    price = kind == "T" and src.cost and ns.Src.Money(src.cost) or kind == "V" and e.right ~= ns.Src.Money(0) and e.right or nil }
            end
        end
    end
    if best and best.kind == "V" and not best.price then best.price = UP.OtherCost(x) end
    return best
end
-- "Favor" when the recipe is not sold for gold (24 Dec 2026, Andreas); nil: gold, or a trainer has it
function UP.OtherCost(x)
    if x.other == nil then
        local e = x.e or {}
        local pattern = not e[25] and e[12]
        local cost = pattern and pattern > 0 and ns.Vendors and ns.Vendors.OtherCost and ns.Vendors.OtherCost(pattern)
        if cost then return cost end -- not kept: the vendor may show the real price any time
        x.other = false
    end
    return nil
end

local function Check(ck, c, cands, ahead, shop)
    local res = { ck = ck, c = c, now = {}, later = {}, study = {}, buy = {}, nNow = 0, nLater = 0, nBuy = 0, any = false, noData = not c.wear }
    local cls, level = c.info and c.info.class, c.info and c.info.level or 1
    local me = ck == MyKey()
    if me then level = UnitLevel("player") or level end
    res.level, res.cls, res.me = level, cls, me
    res.tree, res.auto = TreeOf(c)
    if not cls then return res end
    for _, x in ipairs(cands) do
        -- soulbound when made: only for the one who makes it
        if (me or x.i.bind ~= 1) and ns.GearCanUse(cls, 60, x.link) then
            res.any = true
            local need = x.i.min
            if not ns.GearCanUse(cls, level, x.link) then need = math.max(need, 40) end -- mail or plate
            local learn = UP.Unlearned(c, x.link)
            if learn == true and WeaponSub(x.link) == 6 then need = math.max(need, 20) end -- polearms are taught from 20
            if c.wear and learn ~= "?" and need - level <= ahead then
                local gain, slot, olds = UP.Gain(c, x.link)
                if gain and gain >= MIN_GAIN then
                    -- 23 Dec 2026 (Andreas, Haldor with hammer and shield): a two-handed weapon costs the
                    -- off-hand. That is another way to fight, not simply a better weapon: orange.
                    local two = x.i.loc == "INVTYPE_2HWEAPON" and c.wear[17] and true or nil
                    local t = x.study and res.study or need <= level and not learn and not two and res.now or res.later
                    if not t[slot] or gain > t[slot].gain then
                        t[slot] = { x = x, gain = gain, slot = slot, olds = olds, need = need, lv = need - level, learn = learn, two = two }
                    end
                end
            end
        end
    end
    -- later only counts when it beats what is possible now
    for slot, u in pairs(res.later) do
        local n = res.now[slot]
        if n and u.gain < n.gain + MIN_GAIN then res.later[slot] = nil end
    end
    -- a recipe to learn must beat everything that can be made already
    for slot, u in pairs(res.study) do
        local n, l = res.now[slot], res.later[slot]
        if (n and u.gain < n.gain + MIN_GAIN) or (l and u.gain < l.gain + MIN_GAIN) then res.study[slot] = nil end
    end
    -- to buy: only what beats everything that can be made by then
    if shop and c.wear then
        local b = UP.BestBuys(ck, c, cls, level, res.tree, ahead, shop)
        res.any = res.any or b.any
        for slot, u in pairs(b.now) do
            local n = res.now[slot]
            if not n or u.gain >= n.gain + MIN_GAIN then res.buy[slot] = u end
        end
        for slot, u in pairs(b.later) do
            local n, l = res.now[slot], res.later[slot]
            if not res.buy[slot] and (not n or u.gain >= n.gain + MIN_GAIN) and (not l or u.gain >= l.gain + MIN_GAIN) then res.buy[slot] = u end
        end
    end
    for _ in pairs(res.buy) do res.nBuy = res.nBuy + 1 end
    for _ in pairs(res.now) do res.nNow = res.nNow + 1 end
    for _ in pairs(res.later) do res.nLater = res.nLater + 1 end
    return res
end

local function Ahead() return S().upAhead or 0 end

function UP.Results()
    pending = false
    local cands, profs = Candidates()
    if S().upStudy then
        local more, have = Studies(cands), {}
        for _, key in ipairs(profs) do have[key] = true end
        for _, key in ipairs(D.ORDER) do if more[key] and not have[key] then profs[#profs + 1] = key end end
    end
    local list, fac = {}, UnitFactionGroup("player")
    local shop = UP.Goods()
    for ck, c in pairs(Chars()) do
        local f = c.info and c.info.faction
        if ck == MyKey() or (not c.hidden and (not f or f == fac)) then
            local res = Check(ck, c, cands, Ahead(), shop)
            -- who can never wear any of it is not in the list
            if res.any then list[#list + 1] = res end
        end
    end
    table.sort(list, function(a, b)
        if a.me ~= b.me then return a.me end
        if a.noData ~= b.noData then return b.noData end
        if a.nNow ~= b.nNow then return a.nNow > b.nNow end
        if a.nLater ~= b.nLater then return a.nLater > b.nLater end
        if a.nBuy ~= b.nBuy then return a.nBuy > b.nBuy end
        return a.ck < b.ck
    end)
    return list, profs, #cands
end

------------------------------------------------------------
-- Saving: what this character wears, its talents, its experience
------------------------------------------------------------
local function ReadTalents()
    -- the talent window of Classic
    if GetNumTalentTabs and GetTalentTabInfo and GetNumTalents and GetTalentInfo then
        local n = Num(GetNumTalentTabs())
        if n and n > 0 then
            local out = {}
            for tab = 1, n do
                local a, b = GetTalentTabInfo(tab)
                local p = 0
                for i = 1, Num(GetNumTalents(tab)) or 0 do p = p + (Num((select(5, GetTalentInfo(tab, i)))) or 0) end
                out[tab] = { name = type(a) == "string" and a or b, p = p }
            end
            return out
        end
    end
    -- the newer talent system: one tree whose groups are the three columns
    local T, SI = C_Traits, C_SpecializationInfo
    if not (T and T.GetConfigInfo and T.GetTreeNodes and T.GetNodeInfo and T.GetGroupDisplayInfoByTreeID) then return nil end
    local id = C_ClassTalents and C_ClassTalents.GetActiveConfigID and Num(C_ClassTalents.GetActiveConfigID())
    if not id and SI and SI.GetActiveSpecGroup and SI.GetCombatConfigIDForSpecGroup then
        local g = Num(SI.GetActiveSpecGroup())
        id = g and Num(SI.GetCombatConfigIDForSpecGroup(g))
    end
    local cfg = id and T.GetConfigInfo(id)
    local tree = cfg and cfg.treeIDs and Num(cfg.treeIDs[1])
    if not tree then return nil end
    local out, at = {}, {}
    for _, d in ipairs(T.GetGroupDisplayInfoByTreeID(tree) or {}) do
        if Num(d.groupID) then out[#out + 1] = { id = d.groupID, o = Num(d.orderIndex) or #out, name = d.displayName, p = 0 } end
    end
    if #out == 0 then return nil end
    table.sort(out, function(a, b) return a.o < b.o end)
    for _, g in ipairs(out) do at[g.id] = g end
    for _, node in ipairs(T.GetTreeNodes(tree) or {}) do
        local n = T.GetNodeInfo(id, node)
        if n and n.isVisible ~= false then
            local rank = Num(n.ranksPurchased) or 0
            if rank <= 0 then rank = Num(n.activeRank) or 0 end
            for _, gid in ipairs(n.groupIDs or {}) do
                if at[gid] then at[gid].p = at[gid].p + rank; break end
            end
        end
    end
    return out
end
local function SaveTalents()
    local c = FK() and FK().Char()
    local _, cls = UnitClass("player")
    local names = TREES[cls]
    if not (c and names) then return end
    local ok, list = pcall(ReadTalents)
    if not (ok and list) then return end
    local out = { 0, 0, 0 }
    for i, t in ipairs(list) do
        local at = i
        for j, n in ipairs(names) do
            if t.name == n[1] or t.name == n[2] then at = j end
        end
        if out[at] then out[at] = t.p end
    end
    c.talents = out
end

local function SaveWear()
    local c = FK() and FK().Char()
    if not (c and GetInventoryItemLink) then return end
    local t = {}
    for slot = 1, 18 do
        if slot ~= 4 then
            t[slot] = Bare(GetInventoryItemLink("player", slot))
            -- worn, but the game does not know the link yet: keep the old state, look again
            if not t[slot] and GetInventoryItemID and GetInventoryItemID("player", slot) then
                C_Timer.After(3, UP.SaveAll)
                return
            end
        end
    end
    c.wear, c.wearT = t, time()
end

-- Experience: where the bar stands, rested bonus, and how much this character makes per hour of
-- play. A pause longer than five minutes counts as five.
local lastXP, lastMax, lastT
local function SaveXP()
    local c = FK() and FK().Char()
    if not c then return end
    local cur, max = Num(UnitXP("player")), Num(UnitXPMax("player"))
    local level = Num(UnitLevel("player"))
    -- while logging out the game already answers 0 of 0: never save that
    if not (cur and max and level) or max <= 0 then return end
    local x = c.xp or {}
    -- saved that way by the first version (23 Dec 2026): its count per hour is wrong too
    if x.max == 0 then x = {} end
    c.xp = x
    local now = GetTime()
    if lastXP then
        local gained = cur - lastXP
        if gained < 0 then gained = gained + (lastMax or 0) end -- a new level
        if gained > 0 then
            x.gain = (x.gain or 0) + gained
            x.sec = (x.sec or 0) + math.min(300, now - lastT)
            -- the last hours count more than the first ones
            if x.sec > 7200 then x.gain, x.sec = x.gain / 2, x.sec / 2 end
            lastT = now
        end
    else
        lastT = now
    end
    lastXP, lastMax = cur, max
    x.cur, x.max, x.level = cur, max, level
    x.rest = GetXPExhaustion and Num(GetXPExhaustion()) or 0
    x.inn = IsResting and IsResting() and true or false
    x.t = time()
    local cap = GetMaxPlayerLevel and Num(GetMaxPlayerLevel()) or 60
    x.full = level >= cap or nil
end

function UP.SaveAll()
    pcall(SaveWear); pcall(SaveArms); pcall(SaveTalents); pcall(SaveXP)
end

-- rested bonus now: grows 5 % of a level in 8 hours at an inn, a quarter of that elsewhere,
-- up to one and a half levels
local function RestNow(x, me)
    if me or not (x.t and x.max and x.max > 0) then return x.rest or 0 end
    local hours = math.max(0, time() - x.t) / 3600
    return math.min(1.5 * x.max, (x.rest or 0) + x.max * 0.05 * hours / 8 * (x.inn and 1 or 0.25))
end
local function Duration(min)
    if min < 60 then return TX("about %d min", "ca. %d Min."):format(math.max(5, math.floor(min / 5 + 0.5) * 5)) end
    local t = math.floor(min / 10 + 0.5) * 10
    local h, m = math.floor(t / 60), t % 60
    if m == 0 then return TX("about %d h", "ca. %d Std."):format(h) end
    return TX("about %d h %d min", "ca. %d Std. %d Min."):format(h, m)
end
-- share of the level, text, time text, rested or not
local function XPInfo(c, level, me)
    local x = c.xp
    if not x or not x.max or x.max <= 0 then return nil end
    if x.full then return 1, TX("highest level", "höchste Stufe"), "", false end
    local p = math.min(1, x.cur / math.max(1, x.max))
    local rest = RestNow(x, me)
    local text = TX("%d%% to level %d", "%d %% bis Stufe %d"):format(math.floor(p * 100), level + 1)
    local t = ""
    if (x.sec or 0) >= 600 and (x.gain or 0) > 0 then
        t = Duration((x.max - x.cur) / (x.gain / x.sec) / 60)
    end
    return p, text, t, rest > 0, rest / math.max(1, x.max)
end

------------------------------------------------------------
-- Window
------------------------------------------------------------
local state = { page = 1, ck = nil, slot = nil, show = nil, offset = 0 }
local Refresh

local f = CreateFrame("Frame", "FieldkitUpgrades", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
f:SetSize(W, H)
f:SetPoint("CENTER")
f:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 24,
    insets = { left = 6, right = 6, top = 6, bottom = 6 },
})
local solid = f:CreateTexture(nil, "BACKGROUND", nil, -8)
solid:SetPoint("TOPLEFT", 6, -6); solid:SetPoint("BOTTOMRIGHT", -6, 6)
solid:SetColorTexture(0.05, 0.05, 0.05, 0.97)
f:SetFrameStrata("HIGH")
f:SetToplevel(true)
f:SetMovable(true)
f:EnableMouse(true)
f:EnableMouseWheel(true)
f:RegisterForDrag("LeftButton")
f:SetClampedToScreen(true)
f:SetScript("OnDragStart", function(self) if not self.docked then self:StartMoving() end end)
f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if self.docked then return end
    local p, _, rp, x, y = self:GetPoint()
    S().upPos = { p, rp, x, y }
end)
f:Hide()
tinsert(UISpecialFrames, "FieldkitUpgrades")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
title:SetText("Fieldkit: Upgrades")
local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)
if ns.HelpButton then ns.HelpButton(f, "upgrades"):SetPoint("RIGHT", close, "LEFT", -2, 0) end
if ns.HomeButton then ns.HomeButton(f):SetPoint("RIGHT", close, "LEFT", -24, 0) end

local function Text(parent, font, justify)
    local t = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    t:SetJustifyH(justify or "LEFT")
    t:SetWordWrap(false)
    return t
end
local FLAT = { bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 }
local function Flat(parent, kind)
    local b = CreateFrame(kind or "Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if b.SetBackdrop then b:SetBackdrop(FLAT) end
    return b
end
local function Chosen(b, on)
    if b.SetBackdropColor then
        b:SetBackdropColor(on and 0.23 or 0.1, on and 0.18 or 0.09, on and 0.08 or 0.07, 0.95)
        b:SetBackdropBorderColor(on and 1 or 0.35, on and 0.82 or 0.3, on and 0 or 0.2, 1)
    end
    if b.text then b.text:SetTextColor(on and 1 or 0.8, on and 0.82 or 0.75, on and 0 or 0.65) end
end
local function ClassColor(cls)
    local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end
local function SetClassIcon(tex, cls)
    local atlas = "classicon-" .. (cls or ""):lower()
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        tex:SetAtlas(atlas)
    elseif CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[cls] then
        tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        tex:SetTexCoord(unpack(CLASS_ICON_TCOORDS[cls]))
    end
end
local function QColor(q)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    return 0.6, 0.6, 0.6
end
local function SlotName(slot)
    local L = { [1] = "HEADSLOT", [2] = "NECKSLOT", [3] = "SHOULDERSLOT", [5] = "CHESTSLOT", [6] = "WAISTSLOT", [7] = "LEGSSLOT",
        [8] = "FEETSLOT", [9] = "WRISTSLOT", [10] = "HANDSSLOT", [11] = "FINGER0SLOT", [12] = "FINGER1SLOT",
        [13] = "TRINKET0SLOT", [14] = "TRINKET1SLOT", [15] = "BACKSLOT", [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT", [18] = "RANGEDSLOT" }
    return _G[L[slot]] or L[slot]
end
local SLOT_ART = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet",
    [9] = "Wrists", [10] = "Hands", [11] = "Finger", [12] = "Finger", [13] = "Trinket", [14] = "Trinket", [15] = "Chest",
    [16] = "MainHand", [17] = "SecondaryHand", [18] = "Ranged" }
local function InLevels(n)
    return n == 1 and TX("in 1 level", "in 1 Stufe") or TX("in %d levels", "in %d Stufen"):format(n)
end
-- why an upgrade is not for now: a weapon skill to learn, or levels
local function NotYet(u)
    if u.x.study then
        if u.x.miss > 0 then return u.x.miss == 1 and TX("1 skill point", "1 Skillpunkt") or TX("%d skill points", "%d Skillpunkte"):format(u.x.miss) end
        return u.lv > 0 and InLevels(u.lv) or UP.OtherCost(u.x) or TX("learn it", "lernen")
    end
    if u.learn then return TX("learn first", "erst lernen") end
    if u.two and u.lv <= 0 then return TX("two-handed", "Zweihand") end
    return InLevels(u.lv)
end
-- { key, diff } of two or more items, the most important for this character first
local function Diffs(u, res)
    local new, old = Stats(u.x.link), {}
    for _, l in pairs(u.olds) do
        for k, v in pairs(Stats(l)) do old[k] = (old[k] or 0) + v end
    end
    local w, own = WeightsFor(res.cls, res.tree)
    local short = {}
    for s, k in pairs(K) do short[k] = s end
    local out, seen = {}, {}
    local function add(k)
        if seen[k] then return end
        seen[k] = true
        local d = (new[k] or 0) - (old[k] or 0)
        if math.abs(d) >= 0.05 then
            out[#out + 1] = { k = k, d = d, w = math.abs(d) * ((own and w[short[k] or ""] or w[k]) or 0) }
        end
    end
    for k in pairs(new) do add(k) end
    for k in pairs(old) do add(k) end
    table.sort(out, function(a, b) if a.w ~= b.w then return a.w > b.w end return a.k < b.k end)
    return out
end
local function Signed(v)
    if math.abs(v - math.floor(v + 0.5)) < 0.05 then return ("%+d"):format(math.floor(v + 0.5)) end
    return (("%+.1f"):format(v):gsub("%.", DE and "," or "."))
end
local function StatName(k)
    if k == K.ARMOR then return _G.ARMOR or _G[k] or k end
    return _G[k] or k
end

-- for Better.lua (something better in the bags)
UP.Bare, UP.Score, UP.TreeOf, UP.Diffs, UP.Signed, UP.StatName = Bare, Score, TreeOf, Diffs, Signed, StatName

-- an item icon with a border
local function Cell(parent, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.border = b:CreateTexture(nil, "BACKGROUND")
    b.border:SetAllPoints()
    b.back = b:CreateTexture(nil, "BORDER")
    b.back:SetPoint("TOPLEFT", 2, -2); b.back:SetPoint("BOTTOMRIGHT", -2, 2)
    b.back:SetColorTexture(0.08, 0.07, 0.05, 1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 2, -2); b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    -- soft light around it: a real advantage right now
    b.glow = b:CreateTexture(nil, "OVERLAY")
    b.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    b.glow:SetBlendMode("ADD")
    b.glow:SetPoint("CENTER")
    b.glow:SetSize(size * 1.75, size * 1.75)
    b.glow:SetVertexColor(0.25, 1, 0.25, 0.6)
    b.glow:Hide()
    b.star = b:CreateTexture(nil, "OVERLAY", nil, 2)
    b.star:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1") -- as in the recipe list
    b.star:SetSize(size * 0.42, size * 0.42)
    b.star:SetPoint("TOPRIGHT", 3, 3)
    b.star:Hide()
    b.book = b:CreateTexture(nil, "OVERLAY", nil, 2)
    b.book:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
    b.book:SetSize(size * 0.42, size * 0.42)
    b.book:SetPoint("BOTTOMRIGHT", 3, -3)
    b.book:Hide()
    b.coin = b:CreateTexture(nil, "OVERLAY", nil, 3)
    b.coin:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
    b.coin:SetSize(size * 0.42, size * 0.42)
    b.coin:SetPoint("BOTTOMRIGHT", 3, -3)
    b.coin:Hide()
    return b
end
-- The game compares an item with what the logged-in character wears ("always compare items", or
-- Shift). For another character that is wrong and looks as if he wore it (24 Dec 2026, Andreas:
-- Thalandor's mail gloves next to Haldor's leather ones). The comparison goes away again there.
local other -- the button whose tooltip belongs to another character
local function NoCompare(tt)
    if other and tt == GameTooltip and tt:GetOwner() == other and TooltipComparisonManager then
        TooltipComparisonManager:Clear(tt)
    end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt) pcall(NoCompare, tt) end)
end
local function ItemTip(self, link, u, res)
    if not link then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    other = res and not res.me and self or nil
    if not pcall(GameTooltip.SetHyperlink, GameTooltip, link) then return end
    if u then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(TX("For %s instead of what is worn now:", "Für %s statt dem, was jetzt getragen wird:"):format(ShortName(res.ck)), 1, 0.82, 0)
        for _, x in ipairs(Diffs(u, res)) do
            GameTooltip:AddLine("  " .. Signed(x.d) .. " " .. StatName(x.k), x.d > 0 and 0.25 or 1, x.d > 0 and 1 or 0.45, x.d > 0 and 0.25 or 0.3)
        end
        if u.x.buy then
            local n = ns.Vendors.NearestFor(u.x.id, true)
            if n then
                GameTooltip:AddLine(TX("Vendor: ", "Händler: ") .. n.v.name .. " (" .. ns.Vendors.Util.ZoneName(n.v.map) .. ")", 1, 0.82, 0, true)
                GameTooltip:AddLine(TX("Costs: ", "Kostet: ") .. FK().Coins(n.price), 1, 0.82, 0, true)
                if n.gone then GameTooltip:AddLine(ns.Vendors.GoneText(n.gone), 1, 0.45, 0.3, true) end
                if n.flags % 2 == 1 then GameTooltip:AddLine(ns.Vendors.FEW, 1, 0.72, 0.3, true) end
            end
            if u.x.i.bind == 1 and not res.me then
                GameTooltip:AddLine(TX("Binds when picked up: %s has to buy it.", "Wird beim Aufheben gebunden: %s muss es selbst kaufen."):format(ShortName(res.ck)), 1, 0.72, 0.3, true)
            end
            GameTooltip:AddLine(TX("Click: arrow to the vendor and the list of all who have it. Right-click: gathering list, on or off.",
                "Klick: Richtungspfeil zum Händler und die Liste aller, die es haben. Rechtsklick: auf die Sammelliste oder herunter."), 0.5, 0.75, 1, true)
        elseif u.x.study then
            local src = SourceOf(u.x)
            GameTooltip:AddLine(TX("You have to learn this recipe first.", "Dieses Rezept musst du erst lernen."), 0.49, 0.75, 1, true)
            if src then GameTooltip:AddLine((src.kind == "T" and TX("Trainer: ", "Lehrer: ") or TX("Vendor: ", "Händler: ")) .. src.name .. " (" .. (src.zone or "?") .. ")", 0.49, 0.75, 1, true) end
            if src and src.price and src.price ~= "" then GameTooltip:AddLine(TX("Costs: ", "Kostet: ") .. src.price, 0.49, 0.75, 1, true) end
            if u.x.miss > 0 then GameTooltip:AddLine(TX("Skill %d needed, you have %d.", "Skill %d nötig, du hast %d."):format(u.x.study, u.x.rank), 1, 0.72, 0.3, true) end
            local cond = Condition(u.x)
            if cond then GameTooltip:AddLine(TX("Needs ", "Braucht ") .. cond, 1, 0.72, 0.3, true) end
            GameTooltip:AddLine(TX("Click: arrow to get there and the list of all who have it. Right-click: gathering list, on or off.",
                "Klick: Richtungspfeil dorthin und die Liste aller, die es haben. Rechtsklick: auf die Sammelliste oder herunter."), 0.5, 0.75, 1, true)
        else
            GameTooltip:AddLine(TX("Click: open the recipe. Right-click: gathering list, on or off.",
                "Klick: Rezept öffnen. Rechtsklick: auf die Sammelliste oder herunter."), 0.5, 0.75, 1, true)
        end
        if u.two then
            GameTooltip:AddLine(TX("Two-handed: the off-hand has to go. The numbers above include that.",
                "Zweihändig: Die Schildhand wird frei. Das ist in den Werten oben schon eingerechnet."), 1, 0.72, 0.3, true)
        end
        if u.learn then
            local name, where = UP.ArmName(link)
            GameTooltip:AddLine(TX("%s must learn this first: %s", "%s muss das erst lernen: %s"):format(ShortName(res.ck), name), 1, 0.72, 0.3, true)
            if where then GameTooltip:AddLine(TX("Weapon master: ", "Waffenmeister: ") .. where, 1, 0.72, 0.3, true) end
        end
        if u.lv > 0 then GameTooltip:AddLine(TX("Wearable from level %d", "Tragbar ab Stufe %d"):format(u.need), 1, 0.72, 0.3) end
    end
    GameTooltip:Show()
end

------------------------------------------------------------
-- An upgrade is a button (23 Dec 2026, Andreas): click opens its recipe, right-click puts it on the
-- gathering list. Another profession opens only through a real click on a secure button: an
-- invisible one lies over the upgrade while the mouse is on it. Never in combat.
------------------------------------------------------------
local waiting -- { x, t }: the profession window is switching, then the recipe opens
local function OnList(x, ck) -- ck: for whom, only for what is bought
    if x.buy then return ns.Gather and ck and ns.Gather.IsBuy(ck, x.id) or false end
    if x.study then return ns.Gather and ns.Gather.IsLearn(x.r.recipeID) or false end
    local T, id = C_TradeSkillUI, x.r.recipeID
    if id and T and T.IsRecipeTracked then
        local ok, on = pcall(T.IsRecipeTracked, id, false)
        if ok and on then return true end
    end
    return FK().IsPinned(x.key, x.r.name) and true or false
end
local function ToggleList(x, ck)
    if x.buy then -- 30 Dec 2026 (Andreas): so it is not forgotten until somebody gets to the vendor
        if not (ns.Gather and ck) then return end
        local was = OnList(x, ck)
        ns.Gather.ToggleBuy(ck, x.id, x.price)
        FK().Print((was and TX("%s for %s is off the gathering list.", "%s für %s ist nicht mehr auf der Sammelliste.")
            or TX("%s for %s is on the gathering list.", "%s für %s ist auf der Sammelliste.")):format(x.i.name, ShortName(ck)))
        if f:IsShown() then Refresh() end
        return
    end
    if not (ns.Gather and ns.Gather.TogglePin) then return end
    local was = OnList(x)
    if x.study then ns.Gather.ToggleLearn(x.key, x.r.recipeID, x.r.name) else ns.Gather.TogglePin(x.key, x.r.name) end
    FK().Print((was and TX("%s is off the gathering list.", "%s ist nicht mehr auf der Sammelliste.")
        or TX("%s is on the gathering list.", "%s ist auf der Sammelliste.")):format(x.i.name))
    C_Timer.After(0.25, function() if f:IsShown() then Refresh() end end)
end
-- never a click without an answer (23 Dec 2026, Andreas): in the chat and in the middle of the screen
local function Say(text)
    FK().Print(text)
    if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(text, 1, 0.82, 0) end
end
-- the recipe Blizzard's window shows right now
local function ShownRecipe()
    local PF = _G.ProfessionsFrame
    local form = PF and PF:IsShown() and PF.CraftingPage and PF.CraftingPage.SchematicForm
    if not (form and form.GetRecipeInfo) then return nil, false end
    local ok, info = pcall(form.GetRecipeInfo, form)
    return ok and info and info.recipeID or nil, ok
end
-- The list of a profession just opened may need a moment: look whether the recipe is really there,
-- otherwise try again, up to five times.
local openTry = 0
local function OpenNow(x, n, id)
    n = n or 1
    if n == 1 then openTry = openTry + 1; id = openTry elseif id ~= openTry then return end -- a newer click counts
    local done = FK().OpenRecipe(x.r.recipeID, x.r.name)
    C_Timer.After(0.25, function()
        if id ~= openTry or not f:IsShown() then return end
        local shown, known = ShownRecipe()
        if done and (not known or shown == x.r.recipeID) then return end
        if n < 5 then OpenNow(x, n + 1, id)
        else Say(TX("Could not open the recipe for %s. Please click again.", "Das Rezept für %s ließ sich nicht öffnen. Bitte noch einmal klicken."):format(x.i.name)) end
    end)
end
local function RightProf(key)
    local PF = _G.ProfessionsFrame
    return PF and PF:IsShown() and not (PF.BookPage and PF.BookPage:IsShown()) and FK().OpenProfKey() == key
end
local function ChatLink(link)
    if not (IsModifiedClick and IsModifiedClick("CHATLINK")) then return false end
    local _, full = GII(link)
    if full and ChatEdit_InsertLink then ChatEdit_InsertLink(full) end
    return true
end
-- the vendor or trainer window, searching for this recipe (nearest first, recipe unfolded)
local function ShowSource(x, kind)
    local win = kind == "V" and ns.Vendors or ns.Teachers
    local function Plain() -- the plain list of this recipe
        local w = _G.FieldkitSourceWindow
        if not (w and w:IsShown() and w.spell == x.r.recipeID and w.kind == kind) then ns.Sources.OpenNear(x.key, x.r.recipeID, kind, f) end
    end
    if not (win and win.Search) then Plain() return end
    win.Search(x.r.name)
    local w = _G[kind == "V" and "FieldkitVendors" or "FieldkitTeachers"]
    if w then w:Raise() end
    -- the game hands the search text over a moment later. A filter in that window may hide them all.
    C_Timer.After(0.3, function()
        if w and w:IsShown() and win._shown and #win._shown == 0 then w:Hide(); Plain() end
    end)
end
-- the arrow to the nearest trainer or vendor of a recipe to learn, and the list of them all
local function GoLearn(x)
    local src = SourceOf(x)
    if src then ShowSource(x, src.kind) end
    if not (src and src.way) then
        FK().Print(TX("No way known to learn %s.", "Kein Weg bekannt, um %s zu lernen."):format(x.i.name))
        return
    end
    FK().SetWaypoint(src.way)
    FK().Print(TX("Arrow to %s (%s) for %s.", "Richtungspfeil zu %s (%s) für %s."):format(src.name, src.zone or "?", x.i.name)
        .. (x.miss > 0 and " " .. ORANGE .. TX("You still need skill %d, you have %d.", "Du brauchst noch Skill %d, du hast %d."):format(x.study, x.rank) .. "|r" or ""))
end
-- something to buy: the arrow to the nearest vendor, and (all) the list of everyone who has it
function UP.GoBuy(x, all, noArrow)
    if all then
        ns.Vendors.Search(x.i.name)
        local w = _G.FieldkitVendors
        if w then w:Raise() end
    end
    if noArrow then return end
    local n = ns.Vendors.NearestFor(x.id, true)
    if not n then Say(TX("No vendor known for %s.", "Kein Händler für %s bekannt."):format(x.i.name)) return end
    ns.Vendors.ArrowToVendor(n.v, x.id)
    FK().Print(TX("Arrow to %s (%s) for %s.", "Richtungspfeil zu %s (%s) für %s."):format(n.v.name, ns.Vendors.Util.ZoneName(n.v.map), x.i.name))
    -- before you walk there
    if n.gone then Say(ns.Vendors.GoneText(n.gone)) elseif n.flags % 2 == 1 then Say(ns.Vendors.FEW) end
end
-- a click on an upgrade; switched = the secure button is opening its profession right now
local function Act(self, button, switched)
    local u = self.u
    if not u or ChatLink(u.x.link) then return end
    if self.select then self:select() end
    if button == "RightButton" then ToggleList(u.x, u.ck)
    elseif u.x.buy then UP.GoBuy(u.x, true)
    elseif u.x.study then GoLearn(u.x) -- 23 Dec 2026 (Andreas): straight to the trainer or vendor
    elseif switched then waiting = { x = u.x, t = GetTime() }
    elseif RightProf(u.x.key) then OpenNow(u.x)
    elseif InCombatLockdown() then Say(TX("Not possible in combat.", "Im Kampf nicht möglich."))
    else Say(TX("Open the profession window first.", "Öffne zuerst das Berufefenster.")) end
end
local cover = CreateFrame("Button", "FieldkitUpgradesOpen", UIParent, "SecureActionButtonTemplate")
cover:RegisterForClicks("AnyUp", "AnyDown")
cover:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
cover:SetFrameStrata("DIALOG")
cover:SetFrameLevel(50)
cover:Hide()
local function Uncover()
    if InCombatLockdown() or not cover:IsShown() then return end
    cover:SetAttribute("type1", nil)
    cover:Hide()
    cover:ClearAllPoints() -- still tied to it, the window could not be closed or moved in combat
end
local function Cover(b)
    if InCombatLockdown() then return end
    local p = b.u and b.u.x.key and not b.u.x.study and D.PROFS[b.u.x.key]
    local spell = p and p.opener and not RightProf(b.u.x.key) and not (ns.Covered and ns.Covered(f, b))
        and (FK().SpellName(p.opener) or p.opener)
    if not spell then Uncover() return end
    cover.b, cover.u, cover.pressed = b, b.u, nil
    -- only the plain left click casts; right-click and shift-click are handled below
    cover:SetAttribute("type1", "spell")
    cover:SetAttribute("spell", spell)
    cover:ClearAllPoints()
    cover:SetAllPoints(b)
    cover:Show()
end
cover:SetScript("OnEnter", function(self) if self.b then self.b.tip(self.b) end end)
cover:SetScript("OnLeave", function() GameTooltip_Hide(); Uncover() end)
cover:SetScript("PostClick", function(self, button, down)
    local b, u = self.b, self.u
    if not (b and u) then return end
    local plain = button == "LeftButton" and not (IsModifiedClick and IsModifiedClick("CHATLINK"))
    -- pressing and letting go both arrive. The left click counts when pressed: the profession may
    -- have switched (and this button be gone) before the mouse button is up again.
    if plain then
        if not down and self.pressed then self.pressed = nil return end
        self.pressed = down or nil
        -- the workbench must not take this for a choice of its own
        if ns.ProfSwitch then ns.ProfSwitch.hold, ns.ProfSwitch.key = GetTime() + 1.5, u.x.key end
    elseif down then
        return
    end
    Act(b, button, plain)
end)
-- make a cell or slot such a button; tip(self) shows its tooltip
local function UpgradeButton(b, tip)
    b.tip = tip
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnEnter", function(self) tip(self); if self.u then Cover(self) end end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnClick", Act)
end

local function XPBar(parent, w)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(w, 6)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(0.17, 0.14, 0.1, 1)
    b.fill = b:CreateTexture(nil, "ARTWORK")
    b.fill:SetPoint("TOPLEFT"); b.fill:SetPoint("BOTTOMLEFT")
    function b:Set(p, rested)
        self.fill:SetWidth(math.max(1, w * (p or 0)))
        -- the game's own colors: blue rested, purple not
        if rested then self.fill:SetColorTexture(0, 0.45, 0.95, 1) else self.fill:SetColorTexture(0.6, 0.2, 0.75, 1) end
    end
    return b
end
local function XPTip(self, res)
    local c = res.c
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
    local p, text, t, rested, share = XPInfo(c, res.level, res.me)
    if p then
        GameTooltip:AddLine(text, 1, 1, 1)
        if t ~= "" then
            GameTooltip:AddLine(TX("%s of play to the next level, estimated from what this character earned lately.",
                "%s Spielzeit bis zur nächsten Stufe, geschätzt aus dem, was dieser Charakter zuletzt verdient hat."):format(t), 1, 0.82, 0, true)
        elseif not c.xp.full then
            GameTooltip:AddLine(TX("The time shows after about ten minutes of play with this character.",
                "Die Zeit erscheint, wenn du etwa zehn Minuten mit diesem Charakter gespielt hast."), 0.7, 0.7, 0.7, true)
        end
        if rested then
            GameTooltip:AddLine(TX("Rested for about %d%% of a level.", "Ausgeruht für ungefähr %d %% einer Stufe."):format(math.floor((share or 0) * 100 + 0.5)), 0.4, 0.7, 1, true)
        end
        if c.xp.t and not res.me then GameTooltip:AddLine(TX("As of ", "Stand: ") .. date("%d/%m/%y %H:%M", c.xp.t), 0.6, 0.6, 0.6) end
    else
        GameTooltip:AddLine(TX("Log in once with this character.", "Logge dich einmal mit diesem Charakter ein."), 1, 1, 1, true)
    end
    GameTooltip:Show()
end

-- line under the title: who crafts, and how many levels to look ahead
local maker = Text(f, "GameFontHighlight")
maker:SetPoint("TOPLEFT", 22, -48)
local back = Flat(f)
back:SetSize(130, 22)
back:SetPoint("TOPLEFT", 18, -14)
back.text = Text(back, "GameFontHighlightSmall", "CENTER")
back.text:SetPoint("CENTER")
back.text:SetText(TX("< All characters", "< Alle Charaktere"))
Chosen(back, true)
back:SetScript("OnClick", function() state.page = 1; Refresh() end)

local aheadBtns = {}
do
    local prev
    for n = 5, 0, -1 do
        local b = Flat(f)
        b:SetSize(n == 0 and 48 or 30, 22)
        if prev then b:SetPoint("RIGHT", prev, "LEFT", -4, 0) else b:SetPoint("TOPRIGHT", -22, -44) end
        b.text = Text(b, "GameFontHighlightSmall", "CENTER")
        b.text:SetPoint("CENTER")
        b.text:SetText(n == 0 and TX("Now", "Jetzt") or "+" .. n)
        b:SetScript("OnClick", function() S().upAhead = n; Refresh() end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(n == 0 and TX("Only what can be worn right now", "Nur, was jetzt schon tragbar ist")
                or TX("Also what can be worn within %d levels", "Auch, was in bis zu %d Stufen tragbar ist"):format(n), 1, 1, 1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        aheadBtns[n], prev = b, b
    end
    local l = Text(f, "GameFontNormalSmall")
    l:SetPoint("RIGHT", prev, "LEFT", -8, 0)
    l:SetText(TX("Wearable", "Tragbar"))
end

------------------------------------------------------------
-- Page 1: every character, both pages: the switch for recipes to learn
------------------------------------------------------------
maker:SetWidth(262)
if ns.Switch then
    local favor
    local sw = ns.Switch(f, TX("Recipes I could learn", "Rezepte, die ich lernen könnte"), 292, -36,
        function() return S().upStudy end, function(v) S().upStudy = v and true or nil; favor.Dim(); Refresh() end,
        TX("Also shows in blue what trainers and vendors could teach you, up to 10 skill points away, if it beats everything you can make already.",
            "Zeigt in Blau auch, was du bei Lehrern und Händlern lernen könntest, bis zu 10 Skillpunkte voraus, wenn es besser ist als alles, was du schon herstellen kannst."))
    sw:SetSize(210, 18)
    -- below it, only of use while the first one is on
    favor = ns.Switch(f, TX("Also for Merchant's Favor", "Auch für Händlergunst"), 292, -54,
        function() return not S().upNoFavor end, function(v) S().upNoFavor = not v or nil; Refresh() end,
        TX("On: also shows recipes that vendors sell only for Merchant's Favor. Off: these stay out and the next best recipe takes their place. Recipes you already know always count.",
            "An: zeigt auch Rezepte, die es bei Händlern nur für Händlergunst gibt. Aus: Diese bleiben weg, dafür rückt das nächstbeste Rezept nach. Was du schon gelernt hast, zählt immer."))
    favor:SetSize(210, 18)
    function favor.Dim()
        local on = S().upStudy and true or false
        favor:SetAlpha(on and 1 or 0.4)
        favor:EnableMouse(on)
    end
    local buy = ns.Switch(f, TX("Buy from a vendor", "Beim Händler kaufen"), 292, -72,
        function() return not S().upNoBuy end, function(v) S().upNoBuy = not v or nil; Refresh() end,
        TX("Shows in gold with a coin what vendors sell ready-made for gold, if it is clearly better than what is worn and beats everything you can make. What needs reputation or another currency stays out.",
            "Zeigt in Gold mit Münze, was es bei Händlern fertig für Gold gibt, wenn es deutlich besser ist als das, was getragen wird, und besser als alles, was du herstellen kannst. Was Ruf oder eine andere Währung braucht, bleibt weg."))
    buy:SetSize(210, 18)
    f:HookScript("OnShow", function() sw.Update(); favor.Update(); favor.Dim(); buy.Update() end)
end
local p1 = CreateFrame("Frame", nil, f)
p1:SetPoint("TOPLEFT", 16, -92); p1:SetPoint("BOTTOMRIGHT", -16, 16)
local ROWS, ROW_H, CELLS, CELL_W = 6, 84, 9, 58
local rows = {}
local empty = Text(p1, "GameFontHighlight", "CENTER")
empty:SetPoint("CENTER", 0, 40); empty:SetWidth(560); empty:SetWordWrap(true)

local function OpenChar(ck, slot, show)
    state.page, state.ck, state.slot, state.show = 2, ck, slot, show
    Refresh()
end

for i = 1, ROWS do
    local r = Flat(p1, "Frame")
    r:SetSize(W - 46, ROW_H - 4)
    r:SetPoint("TOPLEFT", 4, -(i - 1) * ROW_H)
    if r.SetBackdropColor then r:SetBackdropColor(0.09, 0.075, 0.05, 1); r:SetBackdropBorderColor(0.23, 0.19, 0.11, 1) end
    local h = CreateFrame("Button", nil, r)
    h:SetPoint("TOPLEFT", 1, -1); h:SetPoint("BOTTOMLEFT", 1, 1); h:SetWidth(212)
    local bg = h:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(0.13, 0.105, 0.06, 1)
    h:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    h.icon = h:CreateTexture(nil, "ARTWORK")
    h.icon:SetSize(42, 42); h.icon:SetPoint("LEFT", 8, 0)
    h.name = Text(h, "GameFontNormal"); h.name:SetPoint("TOPLEFT", 58, -8); h.name:SetPoint("RIGHT", -4, 0)
    h.sub = Text(h); h.sub:SetPoint("TOPLEFT", h.name, "BOTTOMLEFT", 0, -2); h.sub:SetPoint("RIGHT", -4, 0)
    h.bar = XPBar(h, 144); h.bar:SetPoint("TOPLEFT", h.sub, "BOTTOMLEFT", 0, -4)
    h.xp = Text(h); h.xp:SetPoint("TOPLEFT", h.bar, "BOTTOMLEFT", 0, -3); h.xp:SetPoint("RIGHT", -4, 0)
    h.time = Text(h); h.time:SetPoint("TOPLEFT", h.xp, "BOTTOMLEFT", 0, -1); h.time:SetPoint("RIGHT", -4, 0)
    h:SetScript("OnClick", function() if r.res then OpenChar(r.res.ck) end end)
    h:SetScript("OnEnter", function(self) if r.res then XPTip(self, r.res) end end)
    h:SetScript("OnLeave", GameTooltip_Hide)
    r.head, r.cells = h, {}
    for n = 1, CELLS do
        local c = Cell(r, 38)
        c.t1 = Text(c, "GameFontHighlightSmall", "CENTER"); c.t1:SetPoint("TOP", c, "BOTTOM", 0, -3); c.t1:SetWidth(CELL_W)
        c.t2 = Text(c, "GameFontHighlightSmall", "CENTER"); c.t2:SetPoint("TOP", c.t1, "BOTTOM", 0, -1); c.t2:SetWidth(CELL_W)
        UpgradeButton(c, function(self) if self.u then ItemTip(self, self.u.x.link, self.u, r.res) end end)
        r.cells[n] = c
    end
    r.split = r:CreateTexture(nil, "ARTWORK")
    r.more = Text(r, "GameFontDisableSmall", "RIGHT"); r.more:SetPoint("RIGHT", -5, 8)
    r.split:SetSize(1, 58); r.split:SetColorTexture(0.4, 0.33, 0.19, 1)
    r.note = Text(r, "GameFontDisable"); r.note:SetPoint("LEFT", h, "RIGHT", 14, 0); r.note:SetPoint("RIGHT", -8, 0)
    r.note:SetWordWrap(true)
    rows[i] = r
end
local foot = Text(p1)
foot:SetPoint("BOTTOMLEFT", 6, 4)
foot:SetText("|cff40ff40" .. TX("Green", "Grün") .. "|r: " .. TX("wearable now", "jetzt tragbar") .. "    " .. ORANGE
    .. TX("Orange", "Orange") .. "|r: " .. TX("later, or with a condition", "später oder mit Bedingung")
    .. "    " .. BLUE .. TX("Blue", "Blau") .. "|r: " .. TX("recipe to learn", "Rezept lernen")
    .. "    " .. GOLD .. "Gold|r: " .. TX("buy from a vendor", "beim Händler kaufen")
)
local more = Text(p1, nil, "RIGHT")
more:SetPoint("BOTTOMRIGHT", -8, 4)

local ORDER = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
local function Sorted(t)
    local out = {}
    for _, s in ipairs(ORDER) do if t[s] then out[#out + 1] = t[s] end end
    return out
end
local function TreeName(res)
    local t = res.tree and TREES[res.cls] and TREES[res.cls][res.tree]
    return t and (DE and t[2] or t[1]) or nil
end
local function NameOf(res)
    return ShortName(res.ck) .. (res.me and TX(" (you)", " (du)") or "")
end
local NOTHING = TX("Nothing better right now.", "Gerade nichts Besseres.")
local LOGIN = TX("Log in once with this character, then Fieldkit knows what it wears.",
    "Logge dich einmal mit diesem Charakter ein, dann weiß Fieldkit, was er trägt.")

local function FillRow(r, res)
    r.res = res
    r:SetShown(res ~= nil)
    if not res then return end
    local h = r.head
    SetClassIcon(h.icon, res.cls)
    h.name:SetText(NameOf(res)); h.name:SetTextColor(ClassColor(res.cls))
    local tn = TreeName(res)
    h.sub:SetText(GREY .. (tn and (tn .. ", ") or "") .. TX("level ", "Stufe ") .. res.level .. "|r")
    local p, text, t, rested = XPInfo(res.c, res.level, res.me)
    h.bar:SetShown(p ~= nil)
    if p then h.bar:Set(p, rested) end
    h.xp:SetText(text or "")
    h.time:SetText(GREY .. (t or "") .. (rested and ((t ~= "" and ", " or "") .. TX("rested", "ausgeruht")) or "") .. "|r")
    local now, later, study = Sorted(res.now), Sorted(res.later), Sorted(res.study)
    local buy, buyLater, coin = {}, {}, {}
    for _, u in ipairs(Sorted(res.buy)) do
        local t = NotYet(u) and (u.lv > 0 or u.learn or u.two) and buyLater or buy
        t[#t + 1] = u
    end
    -- no room for all: a recipe to learn for a slot that is already there becomes the book on that icon
    local book = {}
    if #now + #later + #study + #buy + #buyLater > CELLS then
        for i = #study, 1, -1 do
            local s = study[i].slot
            if res.now[s] or res.later[s] then book[s] = true; table.remove(study, i) end
        end
        for _, t in ipairs({ buy, buyLater }) do
            for i = #t, 1, -1 do
                local s = t[i].slot
                if res.now[s] or res.later[s] then coin[s] = true; table.remove(t, i) end
            end
        end
    end
    local x, n = 224, 0
    r.split:Hide()
    local function put(u, isLater)
        n = n + 1
        local c = r.cells[n]
        if not c then return end
        c.u = u
        c:ClearAllPoints(); c:SetPoint("TOPLEFT", x + (CELL_W - 38) / 2, -8)
        x = x + CELL_W
        c.icon:SetTexture(u.x.i.icon)
        c.star:SetShown(OnList(u.x, u.ck))
        local blue = u.x.study ~= nil
        local gold = u.x.buy == true
        if gold then c.border:SetColorTexture(1, 0.82, 0, 1)
        elseif blue then c.border:SetColorTexture(0.49, 0.75, 1, 1)
        elseif isLater then c.border:SetColorTexture(1, 0.72, 0.3, 1) else c.border:SetColorTexture(0.25, 0.9, 0.25, 1) end
        c.book:SetShown(blue or book[u.slot] == true)
        c.coin:SetShown(gold or coin[u.slot] == true)
        c.icon:SetAlpha(isLater and not blue and 0.75 or 1)
        local col = gold and GOLD or blue and BLUE or isLater and ORANGE or GREEN
        c.t1:SetText(col .. SlotName(u.slot) .. "|r")
        c.t2:SetText(gold and not isLater and UP.ShortPrice(u.x.price) or (gold and ORANGE or col) .. (isLater and NotYet(u) or TX("now", "jetzt")) .. "|r")
        c:Show()
    end
    for _, u in ipairs(now) do put(u, false) end
    for _, u in ipairs(buy) do put(u, false) end
    if #now + #buy > 0 and #later + #study + #buyLater > 0 and #now + #buy < CELLS then
        r.split:ClearAllPoints(); r.split:SetPoint("LEFT", x + 3, 0); r.split:Show()
        x = x + 7
    end
    for _, u in ipairs(later) do put(u, true) end
    for _, u in ipairs(study) do put(u, true) end
    for _, u in ipairs(buyLater) do put(u, true) end
    r.more:SetText(n > CELLS and "+" .. (n - CELLS) or "")
    for i = n + 1, CELLS do r.cells[i].u = nil; r.cells[i]:Hide() end
    r.note:SetText(res.noData and LOGIN or (n == 0 and NOTHING) or "")
end

------------------------------------------------------------
-- Page 2: one character
------------------------------------------------------------
local p2 = CreateFrame("Frame", nil, f)
p2:SetPoint("TOPLEFT", 16, -92); p2:SetPoint("BOTTOMRIGHT", -16, 16)
p2:Hide()

local tabs = {}      -- the characters along the top
local function Tab(i)
    local b = tabs[i]
    if b then return b end
    b = Flat(p2)
    b:SetHeight(28)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(20, 20); b.icon:SetPoint("LEFT", 4, 0)
    b.n = Text(b, "GameFontHighlightSmall", "RIGHT"); b.n:SetPoint("RIGHT", -5, 0)
    b.name = Text(b); b.name:SetPoint("LEFT", b.icon, "RIGHT", 4, 0); b.name:SetPoint("RIGHT", b.n, "LEFT", -2, 0)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b:SetScript("OnClick", function(self) OpenChar(self.res.ck) end)
    b:SetScript("OnEnter", function(self) XPTip(self, self.res) end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    tabs[i] = b
    return b
end

local talLabel = Text(p2, "GameFontNormalSmall")
talLabel:SetPoint("TOPLEFT", 8, -41)
talLabel:SetText(TX("Talents", "Talente"))
local trees = {}
for i = 1, 3 do
    local b = Flat(p2)
    b:SetSize(132, 22)
    b:SetPoint("TOPLEFT", 60 + (i - 1) * 136, -36)
    b.text = Text(b, "GameFontHighlightSmall", "CENTER"); b.text:SetPoint("LEFT", 4, 0); b.text:SetPoint("RIGHT", -4, 0)
    b:SetScript("OnClick", function()
        local c = Chars()[state.ck]
        if not c then return end
        -- the tree with the most points is the normal case, no need to remember it
        c.upTree = nil
        if TreeOf(c) ~= i then c.upTree = i end
        Refresh()
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(TX("Judge the gear by this tree", "Ausrüstung nach diesem Baum bewerten"), 1, 1, 1)
        GameTooltip:AddLine(TX("Fieldkit takes the tree with the most points by itself.", "Von selbst nimmt Fieldkit den Baum mit den meisten Punkten."), 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    trees[i] = b
end
local general = Text(p2)
general:SetPoint("LEFT", trees[3], "RIGHT", 10, 0); general:SetPoint("RIGHT", -8, 0)

local bar2 = XPBar(p2, 200); bar2:SetPoint("TOPLEFT", 60, -68)
local lvl2 = Text(p2, "GameFontNormalSmall"); lvl2:SetPoint("RIGHT", bar2, "LEFT", -6, 0)
local xp2 = Text(p2); xp2:SetPoint("LEFT", bar2, "RIGHT", 10, 0)
local seen2 = Text(p2, nil, "RIGHT"); seen2:SetPoint("TOPRIGHT", -8, -65)

local doll = CreateFrame("Frame", nil, p2)
doll:SetPoint("TOPLEFT", 4, -86); doll:SetPoint("BOTTOMLEFT", 4, 0); doll:SetWidth(470)
local fig = doll:CreateTexture(nil, "BACKGROUND")
fig:SetTexture("Interface\\AddOns\\Fieldkit\\Fieldkit_figur")
fig:SetSize(150, 300); fig:SetPoint("TOP", 0, -8)
-- the logged-in character is the only one the game can show for real
local model
do
    local ok, m = pcall(CreateFrame, "PlayerModel", nil, doll)
    if ok and m and m.SetUnit then
        model = m
        model:SetSize(150, 310); model:SetPoint("TOP", 0, -4)
        model:Hide()
    end
end

local slotBtns = {}
local LEFT, RIGHT, BOTTOM = { 1, 2, 3, 15, 5, 9 }, { 10, 6, 7, 8, 11, 13 }, { 16, 17, 18 }
local function MakeSlot(slot, side, i)
    local b = CreateFrame("Button", nil, doll)
    b:SetSize(156, 48)
    b.sel = b:CreateTexture(nil, "BACKGROUND")
    b.sel:SetAllPoints(); b.sel:SetColorTexture(1, 0.82, 0, 0.13)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.cell = Cell(b, 42)
    b.cell:EnableMouse(false)
    b.t1 = Text(b, "GameFontHighlight"); b.t2 = Text(b)
    if side == "R" then
        b:SetPoint("TOPRIGHT", 0, -(i - 1) * 51)
        b.cell:SetPoint("RIGHT", -3, 0)
        b.t1:SetPoint("BOTTOMRIGHT", b.cell, "LEFT", -8, 1); b.t2:SetPoint("TOPRIGHT", b.cell, "LEFT", -8, -2)
        b.t1:SetPoint("LEFT", 2, 0); b.t2:SetPoint("LEFT", 2, 0)
        b.t1:SetJustifyH("RIGHT"); b.t2:SetJustifyH("RIGHT")
    else
        if side == "L" then b:SetPoint("TOPLEFT", 0, -(i - 1) * 51)
        else b:SetPoint("TOPLEFT", (i - 1) * 157, -6 * 51 - 14) end
        b.cell:SetPoint("LEFT", 3, 0)
        b.t1:SetPoint("BOTTOMLEFT", b.cell, "RIGHT", 8, 1); b.t2:SetPoint("TOPLEFT", b.cell, "RIGHT", 8, -2)
        b.t1:SetPoint("RIGHT", -2, 0); b.t2:SetPoint("RIGHT", -2, 0)
    end
    b.base = slot
    UpgradeButton(b, function(self) if self.link then ItemTip(self, self.link, self.u, self.res) end end)
    function b:select() state.slot, state.show = self.slot, nil; Refresh() end
    b:SetScript("OnClick", function(self, button)
        if self.u then Act(self, button) else self:select() end
    end)
    slotBtns[#slotBtns + 1] = b
end
for i, s in ipairs(LEFT) do MakeSlot(s, "L", i) end
for i, s in ipairs(RIGHT) do MakeSlot(s, "R", i) end
for i, s in ipairs(BOTTOM) do MakeSlot(s, "B", i) end
local dollFoot = Text(doll, "GameFontHighlightSmall", "CENTER")
dollFoot:SetPoint("BOTTOM", 0, 8)
dollFoot:SetText("|cff40ff40" .. TX("Green", "Grün") .. "|r: " .. TX("better now", "jetzt besser") .. "     " .. ORANGE
    .. TX("Orange", "Orange") .. "|r: " .. TX("later, or with a condition", "später oder mit Bedingung")
    .. "     " .. GOLD .. "Gold|r: " .. TX("buy", "kaufen"))

-- the right side: worn against craftable
local DW = 296
local panel = CreateFrame("Frame", nil, p2, BackdropTemplateMixin and "BackdropTemplate" or nil)
panel:SetPoint("TOPRIGHT", -4, -86); panel:SetPoint("BOTTOMRIGHT", -4, 4); panel:SetWidth(DW)
if panel.SetBackdrop then
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    panel:SetBackdropColor(0.07, 0.06, 0.04, 0.9)
    panel:SetBackdropBorderColor(0.5, 0.42, 0.25, 1)
end
local dSlot = Text(panel, "GameFontNormalLarge"); dSlot:SetPoint("TOPLEFT", 14, -12)
local dWhen = Text(panel, "GameFontHighlightSmall", "RIGHT"); dWhen:SetPoint("TOPRIGHT", -14, -15)
local function Side(x, label)
    local s = { cell = Cell(panel, 52) }
    s.cell:SetPoint("TOP", panel, "TOPLEFT", x, -54)
    s.head = Text(panel, "GameFontDisableSmall", "CENTER"); s.head:SetPoint("BOTTOM", s.cell, "TOP", 0, 3); s.head:SetText(label)
    s.name = Text(panel, "GameFontHighlightSmall", "CENTER"); s.name:SetPoint("TOP", s.cell, "BOTTOM", 0, -4)
    s.name:SetSize(124, 26); s.name:SetWordWrap(true); s.name:SetJustifyV("TOP")
    UpgradeButton(s.cell, function(self) ItemTip(self, self.link, self.u, self.res) end)
    s.cell:SetScript("OnClick", function(self, button)
        if self.u then Act(self, button) elseif self.link then ChatLink(self.link) end
    end)
    return s
end
local dOld = Side(76, TX("Wears now", "Trägt jetzt"))
local dNew = Side(DW - 76, TX("Craftable", "Herstellbar"))
local arrow = panel:CreateTexture(nil, "ARTWORK")
arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
arrow:SetSize(26, 26); arrow:SetPoint("TOP", 0, -67)
arrow:SetVertexColor(1, 0.82, 0)

local STATS, statRows = 6, {}
for i = 1, STATS do
    local r = CreateFrame("Frame", nil, panel)
    r:SetSize(DW - 28, 15); r:SetPoint("TOPLEFT", 14, -146 - (i - 1) * 16)
    r.name = Text(r); r.name:SetPoint("LEFT"); r.name:SetWidth(118)
    r.v = Text(r, "GameFontHighlightSmall", "RIGHT"); r.v:SetPoint("RIGHT")
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetSize(96, 6); r.bg:SetPoint("LEFT", 122, 0); r.bg:SetColorTexture(0.17, 0.14, 0.1, 1)
    r.fill = r:CreateTexture(nil, "ARTWORK")
    r.fill:SetHeight(6); r.fill:SetPoint("LEFT", r.bg, "LEFT")
    statRows[i] = r
end
local matHead = Text(panel, "GameFontNormalSmall"); matHead:SetPoint("TOPLEFT", 14, -248)
matHead:SetText(TX("Materials", "Materialien"))
local mats = {}
for i = 1, 6 do
    local c = Cell(panel, 34)
    c:SetPoint("TOPLEFT", 14 + (i - 1) * 45, -264)
    c.n = Text(c, "GameFontHighlightSmall", "CENTER"); c.n:SetPoint("TOP", c, "BOTTOM", 0, -2)
    c:SetScript("OnEnter", function(self)
        if not self.id then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetItemByID, GameTooltip, self.id)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddDoubleLine(TX("You have", "Du hast"), self.have .. " / " .. self.need, 1, 0.82, 0, 1, 1, 1)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", GameTooltip_Hide)
    mats[i] = c
end
local alt = Flat(panel)
alt:SetSize(DW - 28, 34); alt:SetPoint("BOTTOMLEFT", 14, 42)
alt.t1 = Text(alt); alt.t1:SetPoint("TOPLEFT", 8, -4); alt.t1:SetPoint("RIGHT", -8, 0)
alt.t2 = Text(alt); alt.t2:SetPoint("BOTTOMLEFT", 8, 4); alt.t2:SetPoint("RIGHT", -8, 0)
if alt.SetBackdropColor then alt:SetBackdropColor(0.1, 0.09, 0.07, 1) end
alt:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
alt:SetScript("OnClick", function(self) state.show = self.to; Refresh() end)
local none = Text(panel, "GameFontDisable", "CENTER")
none:SetPoint("TOP", 0, -168); none:SetWidth(DW - 40); none:SetWordWrap(true)

local function PanelButton(text)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(math.floor((DW - 32) / 2), 22)
    b:SetText(text)
    return b
end
local openBtn = PanelButton(TX("Open recipe", "Rezept öffnen")); openBtn:SetPoint("BOTTOMLEFT", 14, 12)
local pinBtn = PanelButton(TX("Gathering list", "Sammelliste")); pinBtn:SetPoint("BOTTOMRIGHT", -14, 12)

local cur
-- a recipe to learn: where, for how much, and the way there
local srcLines = {}
for i = 1, 3 do
    srcLines[i] = Text(panel)
    srcLines[i]:SetPoint("TOPLEFT", 14, -316 - (i - 1) * 15); srcLines[i]:SetPoint("RIGHT", -10, 0)
end
local learnBtn = PanelButton(""); learnBtn:SetPoint("BOTTOMLEFT", 14, 12)
learnBtn:SetScript("OnClick", function(self)
    if self.bench then
        if ns.Workbench and self.x then S().wbMode = "skill"; ns.Workbench.OpenFor(self.x.key) end
    elseif self.x then
        GoLearn(self.x)
    end
end)
learnBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(self.bench and TX("Opens the workbench with the cheapest skill points.", "Öffnet die Werkbank mit den billigsten Skillpunkten.")
        or TX("Fieldkit's arrow shows the way there.", "Der Richtungspfeil zeigt den Weg dorthin."), 1, 1, 1)
    GameTooltip:Show()
end)
learnBtn:SetScript("OnLeave", GameTooltip_Hide)
-- something to buy: vendor, place, price
do
local buyLines = {}
for i = 1, 5 do
    buyLines[i] = Text(panel)
    buyLines[i]:SetPoint("TOPLEFT", 14, -250 - (i - 1) * 17); buyLines[i]:SetPoint("RIGHT", -10, 0)
end
local buyBtn = PanelButton(TX("Arrow to vendor", "Zum Händler")); buyBtn:SetPoint("BOTTOMLEFT", 14, 12)
buyBtn:SetScript("OnClick", function(self) if self.x then UP.GoBuy(self.x) end end)
local buyAll = PanelButton(TX("All vendors", "Alle Händler")); buyAll:SetPoint("BOTTOMRIGHT", -14, 12)
buyAll:SetScript("OnClick", function() if buyBtn.x then UP.GoBuy(buyBtn.x, true, true) end end)
local buyPin = PanelButton(""); buyPin:SetPoint("TOPLEFT", 14, -342); buyPin:SetWidth(DW - 28)
buyPin:SetScript("OnClick", function(self) if self.u then ToggleList(self.u.x, self.u.ck) end end)
function UP.FillBuy(u, res)
    local on = u ~= nil and u.x.buy == true
    buyBtn.x, buyPin.u = on and u.x or nil, on and u or nil
    buyBtn:SetShown(on); buyAll:SetShown(on); buyPin:SetShown(on)
    if on then buyPin:SetText(OnList(u.x, u.ck) and TX("Off the gathering list", "Von der Sammelliste") or TX("On the gathering list", "Auf Sammelliste")) end
    for _, l in ipairs(buyLines) do l:SetShown(on); l:SetText("") end
    if not on then return end
    local n = ns.Vendors.NearestFor(u.x.id, true)
    buyBtn:SetEnabled(n ~= nil)
    if not n then buyLines[1]:SetText(GREY .. TX("No vendor known.", "Kein Händler bekannt.") .. "|r") return end
    local dist = ns.Vendors.DistText(n.dist)
    buyLines[1]:SetText(GOLD .. TX("Vendor: ", "Händler: ") .. "|r" .. n.v.name)
    buyLines[2]:SetText(GOLD .. TX("Place: ", "Ort: ") .. "|r" .. ns.Vendors.Util.ZoneName(n.v.map) .. (dist ~= "" and (", " .. dist) or ""))
    buyLines[3]:SetText(GOLD .. TX("Costs: ", "Kostet: ") .. "|r" .. FK().Coins(n.price))
    local i = 4
    if n.flags % 2 == 1 then
        buyLines[i]:SetText(ORANGE .. (n.gone and TX("Sold out when you were there.", "War bei deinem Besuch ausverkauft.") or TX("Limited, may be sold out.", "Begrenzt, kann ausverkauft sein.")) .. "|r")
        i = i + 1
    elseif n.more > 0 then
        buyLines[i]:SetText(GREY .. (n.more == 1 and TX("One other vendor has it too.", "Gibt es noch bei einem anderen Händler.")
            or TX("%d other vendors have it too.", "Gibt es noch bei %d anderen Händlern."):format(n.more)) .. "|r")
        i = i + 1
    end
    if u.x.i.bind == 1 and not res.me then
        buyLines[i]:SetText(ORANGE .. TX("%s has to buy it.", "%s muss es selbst kaufen."):format(ShortName(res.ck)) .. "|r")
    end
end
end
-- everything for a slot, in the order it is shown: wearable now, to buy now, later, to learn, to buy later
function UP.Choices(res, slot)
    local out, b = {}, res.buy[slot]
    local ready = b and b.lv <= 0 and not b.learn and not b.two
    if res.now[slot] then out[#out + 1] = { "now", res.now[slot] } end
    if b and ready then out[#out + 1] = { "buy", b } end
    if res.later[slot] then out[#out + 1] = { "later", res.later[slot] } end
    if res.study[slot] then out[#out + 1] = { "study", res.study[slot] } end
    if b and not ready then out[#out + 1] = { "buy", b } end
    return out
end
UpgradeButton(openBtn, function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(TX("Open recipe", "Rezept öffnen"), 1, 1, 1)
    GameTooltip:AddLine(TX("Shows the recipe in the profession window.", "Zeigt das Rezept im Berufefenster."), 1, 0.82, 0, true)
    GameTooltip:Show()
end)
pinBtn:SetScript("OnClick", function() if cur then ToggleList(cur.x) end end)
pinBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(TX("Gathering list", "Sammelliste"), 1, 1, 1)
    GameTooltip:AddLine(TX("Put the recipe on the gathering list or take it off.", "Setzt das Rezept auf die Sammelliste oder nimmt es herunter."), 1, 0.82, 0, true)
    GameTooltip:Show()
end)
pinBtn:SetScript("OnLeave", GameTooltip_Hide)

local function FillSide(s, link, u, res)
    s.cell.link, s.cell.u, s.cell.res = link, u, res
    local i = link and Info(link)
    s.cell.icon:SetTexture(i and i.icon or nil)
    local r, g, b = QColor(i and i.q)
    if i then s.cell.border:SetColorTexture(r, g, b, 1) else s.cell.border:SetColorTexture(0.25, 0.22, 0.15, 1) end
    s.name:SetText(i and i.name or (link and "...") or TX("nothing", "nichts"))
    s.name:SetTextColor(r, g, b)
end

local function FillDetail(res)
    local slot = state.slot
    local now, later, study = res.now[slot], res.later[slot], res.study[slot]
    -- up to four: now, to buy, later, to learn. The box below leads from one to the next.
    local all, at = UP.Choices(res, slot), 1
    for i, k in ipairs(all) do if state.show == k[1] then at = i end end
    local u = all[at] and all[at][2]
    local nxt = #all > 1 and all[at % #all + 1] or nil
    local other = nxt and nxt[2]
    alt.to = nxt and nxt[1]
    cur, openBtn.u = u, u
    dSlot:SetText(SlotName(slot))
    local olds = u and u.olds or { res.c.wear and res.c.wear[slot] }
    local main = olds[1] or olds[2]
    FillSide(dOld, main, nil, res)
    -- a two-handed weapon also replaces the off-hand
    if olds[1] and olds[2] then
        local i2 = Info(olds[2])
        dOld.name:SetText((dOld.name:GetText() or "") .. " + " .. (i2 and i2.name or "..."))
    end
    FillSide(dNew, u and u.x.link, u, res)
    dNew.cell.star:SetShown(u ~= nil and OnList(u.x, u.ck))
    dNew.cell.book:SetShown(u ~= nil and u == study)
    dNew.cell.coin:SetShown(u ~= nil and u.x.buy == true)
    dNew.head:SetText(u and u.x.buy and TX("To buy", "Zu kaufen") or TX("Craftable", "Herstellbar"))
    UP.FillBuy(u, res)
    dNew.cell.glow:SetShown(u ~= nil and u == now)
    if not u then dNew.name:SetText("") end
    dWhen:SetText(not u and "" or u.x.study and (BLUE .. TX("learn the recipe first", "erst Rezept lernen") .. "|r") or u.learn and (ORANGE .. TX("learn %s first", "erst lernen: %s"):format((UP.ArmName(u.x.link))) .. "|r") or u.two and u.lv <= 0 and (ORANGE .. TX("without off-hand", "ohne Schildhand") .. "|r")
        or u.lv > 0 and (ORANGE .. TX("from level %d (%s)", "ab Stufe %d (%s)"):format(u.need, InLevels(u.lv)) .. "|r")
        or u.x.buy and (GOLD .. TX("buy from a vendor", "beim Händler kaufen") .. "|r")
        or (GREEN .. TX("wearable now", "jetzt tragbar") .. "|r"))
    local diffs = u and Diffs(u, res) or {}
    local top = 0
    for _, x in ipairs(diffs) do if x.k ~= K.ARMOR then top = math.max(top, math.abs(x.d)) end end
    for i, r in ipairs(statRows) do
        local x = diffs[i]
        r:SetShown(x ~= nil)
        if x then
            local good = x.d > 0
            r.name:SetText(StatName(x.k))
            r.v:SetText(Signed(x.d)); r.v:SetTextColor(good and 0.25 or 1, good and 1 or 0.45, good and 0.25 or 0.3)
            local share = x.k == K.ARMOR and math.min(1, math.abs(x.d) / 60) or math.abs(x.d) / math.max(top, 1)
            r.fill:SetWidth(math.max(2, 96 * share))
            if good then r.fill:SetColorTexture(0.25, 0.85, 0.25, 1) else r.fill:SetColorTexture(1, 0.45, 0.3, 1) end
        end
    end
    matHead:SetShown(u ~= nil and not u.x.buy)
    for i, c in ipairs(mats) do
        local rg = u and u.x.r.reagents and u.x.r.reagents[i]
        c:SetShown(rg ~= nil and rg.ids ~= nil)
        if rg and rg.ids then
            local have = 0
            for _, id in ipairs(rg.ids) do have = have + (FK().BagCount(id) or 0) end
            c.id, c.have, c.need = rg.ids[1], have, rg.need
            local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(c.id) or (GetItemIcon and GetItemIcon(c.id))
            c.icon:SetTexture(icon)
            c.border:SetColorTexture(0.4, 0.35, 0.25, 1)
            c.n:SetText((have >= rg.need and GREEN or ORANGE) .. have .. "/" .. rg.need .. "|r")
        end
    end
    alt:SetShown(other ~= nil)
    if other then
        local r, g, b = 0.25, 0.9, 0.25
        if other == later then r, g, b = 1, 0.72, 0.3 elseif other == study then r, g, b = 0.49, 0.75, 1 elseif other.x.buy then r, g, b = 1, 0.82, 0 end
        if alt.SetBackdropBorderColor then alt:SetBackdropBorderColor(r, g, b, 1) end
        alt.t1:SetText(other == now and TX("Craftable already now:", "Schon jetzt herstellbar:")
            or other.x.buy and (other.lv > 0 and TX("From a vendor, %s:", "Beim Händler, %s:"):format(InLevels(other.lv)) or TX("Better, from a vendor:", "Besser, beim Händler:"))
            or other == study and TX("Better still, a recipe to learn:", "Noch besser, Rezept erst lernen:")
            or other.learn and TX("Even better, but learn %s first:", "Noch besser, aber erst lernen: %s"):format((UP.ArmName(other.x.link)))
            or other.two and other.lv <= 0 and TX("Or two-handed, without off-hand:", "Oder zweihändig, ohne Schildhand:")
            or TX("Even better %s:", "Noch besser %s:"):format(InLevels(other.lv)))
        alt.t1:SetTextColor(r, g, b)
        alt.t2:SetText(other.x.i.name)
    end
    local make = u ~= nil and not u.x.buy
    openBtn:SetShown(make); pinBtn:SetShown(make)
    if make then
        pinBtn:SetText(OnList(u.x) and TX("Off the list", "Von der Liste") or TX("Gathering list", "Sammelliste"))
    end
    -- where to learn it, what it costs, the skill
    local src = u and u.x.study and SourceOf(u.x)
    learnBtn.src, learnBtn.x = src, u and u.x
    for _, l in ipairs(srcLines) do l:SetShown(u ~= nil and u.x.study ~= nil) end
    learnBtn:SetShown(u ~= nil and u.x.study ~= nil)
    if u and u.x.study then
        openBtn:Hide()
        local x = u.x
        srcLines[1]:SetText(src and (GOLD .. (src.kind == "T" and TX("Trainer: ", "Lehrer: ") or TX("Vendor: ", "Händler: ")) .. "|r" .. src.name .. GREY .. "  " .. (src.zone or "") .. "|r") or "")
        local cond = Condition(x)
        srcLines[2]:SetText(GOLD .. TX("Costs: ", "Kostet: ") .. "|r" .. (src and src.price and src.price ~= "" and src.price or TX("not known yet", "noch nicht bekannt"))
            .. (cond and ("  " .. ORANGE .. cond .. "|r") or ""))
        srcLines[3]:SetText(GOLD .. "Skill: " .. "|r" .. (x.miss > 0 and ORANGE .. TX("%d needed, you have %d", "%d nötig, du hast %d"):format(x.study, x.rank) .. "|r"
            or GREEN .. TX("high enough (%d needed)", "hoch genug (%d nötig)"):format(x.study) .. "|r")
            .. (x.study > x.cap and ORANGE .. TX(", next rank first", ", erst nächster Rang") .. "|r" or ""))
        learnBtn.bench = x.miss > 0
        learnBtn:SetText(x.miss > 0 and TX("Skill up", "Skillen") or src and src.kind == "V" and TX("Arrow to vendor", "Zum Händler") or TX("Arrow to trainer", "Zum Lehrer"))
        learnBtn:SetEnabled(x.miss > 0 or (src and src.way) and true or false)
    end
    none:SetShown(u == nil)
    none:SetText(res.noData and LOGIN or TX("Nothing better for this slot right now.", "Für diesen Platz gibt es gerade nichts Besseres."))
end

local function FillChar(list)
    local res
    for _, x in ipairs(list) do if x.ck == state.ck then res = x end end
    if not res then return false end
    -- the characters along the top
    local n = #list
    local w = math.min(150, math.floor((W - 40 - (n - 1) * 4) / n))
    for i, x in ipairs(list) do
        local b = Tab(i)
        b.res = x
        b:SetWidth(w)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", 4 + (i - 1) * (w + 4), 0)
        SetClassIcon(b.icon, x.cls)
        b.name:SetText(ShortName(x.ck)); b.name:SetTextColor(ClassColor(x.cls))
        b.n:SetText(x.noData and (GREY .. "?|r") or (x.nNow > 0 and GREEN or GREY) .. x.nNow .. "|r")
        Chosen(b, x == res)
        b:Show()
    end
    for i = n + 1, #tabs do tabs[i]:Hide() end
    -- talents
    local names = TREES[res.cls] or {}
    for i, b in ipairs(trees) do
        local t = names[i]
        b:SetShown(t ~= nil)
        if t then
            local p = res.c.talents and res.c.talents[i]
            b.text:SetText((DE and t[2] or t[1]) .. (p and ("  " .. p) or ""))
            Chosen(b, res.tree == i)
        end
    end
    general:SetText(not res.tree and (GREY .. TX("No talents yet: judged by class. Pick a tree if you like.", "Noch keine Talente: nach Klasse bewertet. Wähle gern einen Baum.") .. "|r")
        or (not res.auto and (GREY .. TX("chosen by you", "von dir gewählt") .. "|r")) or "")
    -- experience
    local p, text, t, rested = XPInfo(res.c, res.level, res.me)
    lvl2:SetText(TX("Level ", "Stufe ") .. res.level)
    bar2:SetShown(p ~= nil); lvl2:SetShown(p ~= nil)
    if p then bar2:Set(p, rested) end
    xp2:SetText((text or "") .. ((t and t ~= "") and ("   " .. GREY .. t .. TX(" of play", " Spielzeit") .. "|r") or "") .. (rested and ("   |cff66b3ff" .. TX("rested", "ausgeruht") .. "|r") or ""))
    seen2:SetText(res.me and "" or res.c.wearT and (GREY .. TX("As of ", "Stand: ") .. date("%d/%m/%y %H:%M", res.c.wearT) .. "|r") or "")
    -- figure
    local r, g, bl = ClassColor(res.cls)
    fig:SetVertexColor(r, g, bl, 0.75)
    local real = res.me and model ~= nil
    if real then real = pcall(model.SetUnit, model, "player") end
    if model then model:SetShown(real) end
    fig:SetShown(not real)
    -- slots; of two rings or trinkets the one with an upgrade, else the first
    local first
    for _, b in ipairs(slotBtns) do
        local s = b.base
        if (s == 11 or s == 13) and not (res.now[s] or res.later[s] or res.study[s] or res.buy[s]) and (res.now[s + 1] or res.later[s + 1] or res.study[s + 1] or res.buy[s + 1]) then s = s + 1 end
        local a, z = res.now[s], res.later[s]
        local y = res.study[s]
        local pick = UP.Choices(res, s)[1]
        local u = pick and pick[2]
        local w = u and u.x.buy and u -- nothing to make that is wearable now, but something to buy
        local worn = res.c.wear and res.c.wear[s]
        local i = worn and Info(worn)
        b.slot, b.u, b.res = s, u, res
        b.link = u and u.x.link or worn
        b.t1:SetText(SlotName(s))
        b.cell.glow:SetShown(a ~= nil)
        b.cell.star:SetShown(u ~= nil and OnList(u.x, u.ck))
        b.cell.book:SetShown(y ~= nil and not w) -- also beside green or orange: there is something better to learn
        -- 27 Dec 2026 (Andreas): with an upgrade its icon (like the tooltip), else what is worn
        local icon = u and u.x.i and u.x.i.icon or i and i.icon
        b.cell.icon:SetTexture(icon or (SLOT_ART[s] and "Interface\\PaperDoll\\UI-PaperDoll-Slot-" .. SLOT_ART[s]))
        b.cell.icon:SetDesaturated(not u and i ~= nil)
        b.cell.icon:SetAlpha(u and 1 or i and 0.6 or 0.4)
        b.cell.coin:SetShown(res.buy[s] ~= nil and (w ~= nil and w ~= false or not y)) -- the book has the same corner
        if w then b.cell.border:SetColorTexture(1, 0.82, 0, 1)
        elseif a then b.cell.border:SetColorTexture(0.25, 0.9, 0.25, 1)
        elseif z then b.cell.border:SetColorTexture(1, 0.72, 0.3, 1)
        elseif y then b.cell.border:SetColorTexture(0.49, 0.75, 1, 1)
        else b.cell.border:SetColorTexture(0.35, 0.3, 0.2, 1) end
        if w then b.t2:SetText((w.lv > 0 or w.learn or w.two) and (ORANGE .. NotYet(w) .. "|r") or UP.ShortPrice(w.x.price))
        elseif a then
            local d = Diffs(a, res)
            local x = d[1]
            for _, y in ipairs(d) do if y.d > 0 then x = y; break end end
            b.t2:SetText(x and (GREEN .. Signed(x.d) .. " " .. (x.k == K.DPS and "DPS" or StatName(x.k)) .. "|r") or "")
        elseif z then b.t2:SetText(ORANGE .. NotYet(z) .. "|r")
        elseif y then b.t2:SetText(BLUE .. NotYet(y) .. "|r")
        else b.t2:SetText(GREY .. (worn and TX("keep", "bleibt") or res.noData and "?" or TX("empty", "leer")) .. "|r") end
        b.t1:SetTextColor(u and 1 or 0.65, u and 1 or 0.62, u and 1 or 0.55)
        if u and not first then first = s end
    end
    if not state.slot then state.slot = first or 5 end
    for _, b in ipairs(slotBtns) do b.sel:SetShown(b.slot == state.slot) end
    FillDetail(res)
    return true
end

------------------------------------------------------------
-- build everything
------------------------------------------------------------
Refresh = function()
    if not f:IsShown() then return end
    local list, profs = UP.Results()
    local names = {}
    for _, key in ipairs(profs) do
        local p = D.PROFS[key]
        names[#names + 1] = p and p.spell and FK().SpellName(p.spell) or key
    end
    maker:SetText(#names > 0 and (TX("%s makes: ", "%s stellt her: "):format(UnitName("player") or "?") .. GOLD .. table.concat(names, ", ") .. "|r") or "")
    for k, b in pairs(aheadBtns) do Chosen(b, k == Ahead()) end
    if state.page == 2 and not FillChar(list) then state.page = 1 end
    p1:SetShown(state.page == 1); p2:SetShown(state.page == 2); back:SetShown(state.page == 2)
    if state.page == 1 then
        cur = nil
        local max = math.max(0, #list - ROWS)
        state.offset = math.max(0, math.min(state.offset, max))
        for i, r in ipairs(rows) do FillRow(r, list[i + state.offset]) end
        more:SetText(max > 0 and (GREY .. TX("%d to %d of %d (mouse wheel)", "%d bis %d von %d (Mausrad)"):format(
            state.offset + 1, math.min(#list, state.offset + ROWS), #list) .. "|r") or "")
        empty:SetShown(#list == 0)
        empty:SetText(pending and TX("Loading items ...", "Gegenstände werden geladen ...")
            or S().upNoBuy and TX("This character knows no recipe for armor or weapons yet. Log in with your leatherworker, tailor or blacksmith.",
                "Dieser Charakter kennt noch kein Rezept für Rüstung oder Waffen. Logge dich mit deinem Lederer, Schneider oder Schmied ein.")
            or NOTHING)
        foot:SetShown(#list > 0)
    end
    -- the upgrade under the mouse may be another one now
    if cover:IsShown() then
        local b = cover.b
        if b:IsVisible() and b.u and b.u.x.r.recipeID == cover.u.x.r.recipeID and not RightProf(b.u.x.key) then cover.u = b.u else Uncover() end
    end
end
UP.Refresh = function() Refresh() end

local soon
local function Soon()
    if soon or not f:IsShown() then return end
    soon = C_Timer.NewTimer(0.3, function() soon = nil; Refresh() end)
end

f:SetScript("OnMouseWheel", function(_, delta)
    if state.page ~= 1 then return end
    state.offset = state.offset - delta
    Refresh()
end)
-- after "Open recipe" switched the profession: open the recipe as soon as it is there
local tick = 0
f:SetScript("OnUpdate", function(_, el)
    if not waiting then return end
    tick = tick + el
    if tick < 0.2 then return end
    tick = 0
    if GetTime() - waiting.t > 3 then
        waiting = nil
        Say(TX("The profession window did not open. Please click again.", "Das Berufefenster ging nicht auf. Bitte noch einmal klicken."))
        return
    end
    if RightProf(waiting.x.key) then
        local x = waiting.x
        waiting = nil
        C_Timer.After(0.3, function() OpenNow(x) end)
    end
end)

f:SetScript("OnShow", function()
    f:Raise()
    state.page, state.offset = 1, 0
    UP.SaveAll()
    -- same place as the workbench: right of the profession window
    local PF = _G.ProfessionsFrame
    if ns.Cascade and ns.Cascade(f) then
        f.docked = false
    elseif PF and PF:IsShown() then
        f:ClearAllPoints()
        f.docked = true
        local ok, dx = pcall(FK().DockX, PF)
        f:SetPoint("TOPLEFT", PF, "TOPRIGHT", ok and dx or 0, 0)
    else
        f:ClearAllPoints()
        f.docked = false
        local pos = S().upPos
        if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER") end
    end
    Refresh()
end)
f:SetScript("OnHide", function()
    waiting = nil
    Uncover()
end)

function UP.Toggle()
    if f:IsShown() then f:Hide() else f:Show() end
end

------------------------------------------------------------
-- events, /fk upgrades
------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_LEVEL_UP", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING",
    "PLAYER_EQUIPMENT_CHANGED", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED",
    "SKILL_LINES_CHANGED", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "NEW_RECIPE_LEARNED", "TRADE_SKILL_LIST_UPDATE", "TRACKED_RECIPE_UPDATE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local XP_EVENTS = { PLAYER_XP_UPDATE = true, UPDATE_EXHAUSTION = true, PLAYER_UPDATE_RESTING = true }
local TALENT_EVENTS = { CHARACTER_POINTS_CHANGED = true, PLAYER_TALENT_UPDATE = true, TRAIT_CONFIG_UPDATED = true, ACTIVE_TALENT_GROUP_CHANGED = true }
local ready = false
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        C_Timer.After(4, function() ready = true; UP.SaveAll() end)
        return
    end
    if event == "PLAYER_REGEN_DISABLED" then Uncover() return end -- last moment before combat locks it
    if not ready then return end
    if XP_EVENTS[event] then
        pcall(SaveXP)
    elseif event == "PLAYER_LEVEL_UP" then
        C_Timer.After(1, function() pcall(SaveXP) end)
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        C_Timer.After(0.5, function() pcall(SaveWear); Soon() end)
        return
    elseif event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED" then
        pcall(SaveArms)
        if ns.Gather and ns.Gather.SettleLearn then pcall(ns.Gather.SettleLearn) end
    elseif event == "NEW_RECIPE_LEARNED" then
        studySig = nil
        C_Timer.After(1, function() if ns.Gather and ns.Gather.SettleLearn then pcall(ns.Gather.SettleLearn) end; Soon() end)
    elseif TALENT_EVENTS[event] then
        C_Timer.After(0.5, function() pcall(SaveTalents); Soon() end)
        return
    elseif event == "GET_ITEM_INFO_RECEIVED" and not pending then
        return
    end
    Soon()
end)
ns.Cmd.upgrades, ns.Cmd.upgrade, ns.Cmd.up = UP.Toggle, UP.Toggle, UP.Toggle
