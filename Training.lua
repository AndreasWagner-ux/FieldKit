-- Fieldkit [Forever] - training (24 Dec 2026, Andreas)
-- The way of a profession from the skill you have to a goal: what to make, how many, what to learn
-- from whom, and one shopping list for all of it. Tailoring first, since 25 Dec 2026 also Alchemy and
-- Blacksmithing (TRAIN below); the window shows one of them at a time.
-- Only recipes from trainers and vendors (or known ones). What is made now is always a recipe the
-- character knows; learning a better one is a step of its own, then the plan is made anew.
-- "Useful" (what is worth having first, see TRAIN) or "Cheap" (fewest costs).
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local TR = {}
ns.Training = TR

local W, H = 820, 624
local KEY = "tailoring" -- the profession shown right now
local GOLD, GREY, GREEN, ORANGE, BLUE = "|cffffd100", "|cff9d9d9d", "|cff40ff40", "|cffffb84d", "|cff7cc0ff"
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end
local function FK() return ns.FK end
local function S()
    FieldkitDB = FieldkitDB or {}
    FieldkitDB.settings = FieldkitDB.settings or {}
    return FieldkitDB.settings
end
local function Chars() return (FieldkitDB and FieldkitDB.chars) or {} end
local function MyKey() return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?") end
local function ShortName(k) return (k:match("^(.-)%-") or k) end
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo

------------------------------------------------------------
-- The professions with a training. tier(x): how useful a product is, 1 to 5; factor: what that is
-- worth in "Useful" (small = preferred); free: things for later steps may be made for the points alone
------------------------------------------------------------
local KEYS = { "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring", "cooking", "firstaid" }
-- buff food by class: what helps it first (Cooking)
local FOOD = {
    WARRIOR = "Strength Stamina Attack Armor", PALADIN = "Strength Stamina Attack Intellect Armor",
    HUNTER = "Agility Stamina Attack", ROGUE = "Agility Stamina Attack Strength",
    SHAMAN = "Strength Agility Stamina Attack Intellect Spell", DRUID = "Strength Agility Stamina Attack Intellect Spell",
    MAGE = "Intellect Spell Stamina", PRIEST = "Intellect Spell Stamina", WARLOCK = "Intellect Spell Stamina",
}
-- never a way to train: camp objects (a point at most) and what is sold at Winter Veil only
local function Camp(e) return e[23] == "Camping" or e[23] == "Winter Veil Treats" end
-- Leatherworking patterns of its three specializations that vendors and trainers of others list too
local SPECIAL = {}
for _, id in ipairs({ 10619, 10621, 10630, 10632, 10647, 10650, 24655, 19050, 19077, 19061, 19062, 19067, 19068, 19080 }) do SPECIAL[id] = true end
-- small leather sewn to bigger one: skinning and the auction house give it for far less
local SEWN = { [2881] = true, [20648] = true, [20649] = true, [20650] = true, [22331] = true }
-- no trainer: the book for Expert and the quest for Artisan, by side (names and places: NexusDB)
local BOOK = {
    firstaid = { Expert = { skill = 125, level = 0, item = 16084, A = 2805, H = 13476 },
        Artisan = { skill = 225, level = 35, A = 12939, H = 12920 } },
    cooking = { Expert = { skill = 125, level = 20, item = 16072, A = 3955, H = 12033 },
        Artisan = { skill = 225, level = 35, A = 8125, H = 8125, bring = { 12207, 12, 7974, 10, 8932, 20 } } },
}
local TRAIN = {
    tailoring = {
        -- 1 bag, 2 good gear, 3 sells for more than it costs, 4 other gear, 5 shirts and the like
        factor = { 0.4, 0.6, 0.7, 1.6, 2.5 },
        label = { TX("bag", "Tasche"), TX("good gear", "gute Rüstung"), TX("sells well", "verkauft sich"), "", "" },
        tip = TX("Bags first, then good cloth gear, then what sells for more than it costs. Shirts come last.",
            "Zuerst Taschen, dann gute Stoffsachen, dann was mehr bringt, als es kostet. Hemden kommen zuletzt."),
        tier = function(x)
            if x.cat == "Bags" or x.cat == "Specialty Bags" or x.class == 1 then return 1
            elseif x.q and x.q >= 2 and x.class == 4 and x.loc ~= "INVTYPE_BODY" then return 2
            elseif x.sells then return 3
            elseif x.cat == "Shirts" or x.cat == "Dressed for the Occasion" or x.loc == "INVTYPE_BODY" then return 5 end
            return 4
        end,
    },
    alchemy = {
        free = true,
        -- 1 mana potions, 2 elixirs and other potions, 3 sells, 4 the rest, 5 oils and dyes left over.
        -- Plain healing potions belong to First Aid in Forever; the discolored ones hurt you afterwards.
        factor = { 0.5, 0.7, 0.7, 1.6, 2.5 },
        label = { TX("mana", "Mana"), TX("elixir, potion", "Elixier, Trank"), TX("sells well", "verkauft sich"), "", "" },
        tip = TX("Mana potions first, then elixirs and other potions, then what sells for more than it costs. Healing potions belong to First Aid in Forever.",
            "Zuerst Manatränke, dann Elixiere und andere Tränke, dann was mehr bringt, als es kostet. Heiltränke gehören in Forever zu Erste Hilfe."),
        tier = function(x)
            if x.cat == "Recovery Potions" and not x.name:find("Discolored") then return 1
            elseif x.cat == "Elixirs" or x.cat == "Potions" then return 2
            elseif x.sells then return 3
            elseif x.cat == "Reagents" then return 5 end
            return 4
        end,
        -- transmuting has to cool down for a day or longer, and a stone is made once: no way to train
        leave = function(e) return e[23] == "Miscellaneous" or (e[23] or ""):find("Transmut") ~= nil end,
    },
    blacksmithing = {
        free = true,
        -- 1 good armor and weapons, 2 stones for weapons, 3 sells, 4 the rest, 5 grinding stones left over
        factor = { 0.6, 0.7, 0.7, 1.6, 2.5 },
        label = { TX("good gear", "gute Ausrüstung"), TX("for weapons", "für Waffen"), TX("sells well", "verkauft sich"), "", "" },
        tip = TX("Good armor and weapons first, then stones for weapons, then what sells for more than it costs.",
            "Zuerst gute Rüstung und Waffen, dann Steine für Waffen, dann was mehr bringt, als es kostet."),
        tier = function(x)
            if x.q and x.q >= 2 and (x.class == 4 or x.class == 2) then return 1
            elseif x.cat == "Weapon Stones" then return 2
            elseif x.sells then return 3
            elseif x.cat == "Reagents" then return 5 end
            return 4
        end,
    },
    -- 25 Dec 2026 (Andreas): the other five. chain: whatever another recipe needs is made on the way.
    leatherworking = {
        free = true, chain = true,
        -- 1 good armor and bags, 2 armor kits, 3 sells, 4 the rest, 5 cured hides left over
        factor = { 0.6, 0.7, 0.7, 1.6, 2.5 },
        label = { TX("good gear", "gute Ausrüstung"), TX("armor kit", "Rüstungsset"), TX("sells well", "verkauft sich"), "", "" },
        tip = TX("Good leather and mail armor first, then armor kits, then what sells for more than it costs.",
            "Zuerst gute Leder- und schwere Rüstung, dann Rüstungssets, dann was mehr bringt, als es kostet."),
        tier = function(x)
            if (x.q and x.q >= 2 and x.class == 4) or x.class == 1 or x.cat == "Bags" then return 1
            elseif x.cat == "Armor Kits" then return 2
            elseif x.sells then return 3
            elseif x.cat == "Reagents" then return 5 end
            return 4
        end,
        leave = function(e, id) return Camp(e) or SEWN[id] end,
    },
    engineering = {
        free = true, chain = true, once = { 7430, 12590 },
        -- 1 good gear, 2 bombs, ammunition, scopes and gadgets, 3 sells, 4 the rest, 5 parts left over
        factor = { 0.6, 0.7, 0.7, 1.6, 2.5 },
        label = { TX("good gear", "gute Ausrüstung"), TX("to use", "zum Benutzen"), TX("sells well", "verkauft sich"), "", "" },
        tip = TX("Good gear first, then bombs, ammunition, scopes and gadgets, then what sells for more than it costs.",
            "Zuerst gute Ausrüstung, dann Bomben, Munition, Zielfernrohre und Geräte, dann was mehr bringt, als es kostet."),
        tier = function(x)
            if x.q and x.q >= 2 and (x.class == 4 or x.class == 2) then return 1
            elseif x.cat == "Explosives" or x.cat == "Ammunition" or x.cat == "Scopes" or x.cat == "Gadgets" or x.cat == "Devices" then return 2
            elseif x.sells then return 3
            elseif x.cat == "Parts" then return 5 end
            return 4
        end,
        leave = Camp,
    },
    enchanting = {
        free = true, chain = true, noItem = true,
        once = { 7421, 7795, 13628, 13702 }, best = true, -- the rods: only the highest one is needed
        -- 1 wands and oils, 3 sells, 4 enchants (they go on your own things), 5 dust left over
        factor = { 0.6, 0.7, 0.7, 1, 2.5 },
        label = { TX("wand, oil", "Zauberstab, Öl"), "", TX("sells well", "verkauft sich"), TX("enchant", "Verzauberung"), "" },
        tip = TX("Wands and oils first, then the cheapest enchants. The same enchant can go on the same piece again and again.",
            "Zuerst Zauberstäbe und Öle, dann die billigsten Verzauberungen. Dieselbe Verzauberung kann immer wieder auf dasselbe Teil."),
        tier = function(x)
            if x.cat == "Wands" or x.cat == "Wizard Oils" then return 1
            elseif x.sells then return 3
            elseif x.cat == "Reagents" then return 5 end
            return 4
        end,
        leave = Camp,
    },
    firstaid = {
        free = true,
        -- 1 healing potions, 2 bandages, 3 sells, 4 the rest
        factor = { 0.5, 0.6, 0.7, 1.4, 2.5 },
        label = { TX("healing potion", "Heiltrank"), TX("bandage", "Verband"), TX("sells well", "verkauft sich"), "", "" },
        tip = TX("Healing potions first, then bandages, then what sells for more than it costs.",
            "Zuerst Heiltränke, dann Verbände, dann was mehr bringt, als es kostet."),
        tier = function(x)
            if x.cat == "Healing Potions" then return 1
            elseif x.cat == "Bandages" then return 2
            elseif x.sells then return 3 end
            return 4
        end,
        leave = Camp,
    },
    cooking = {
        free = true,
        -- 1 buff food for your class, 2 other buff food, 3 sells, 4 the rest
        factor = { 0.5, 0.8, 0.7, 1.6, 2.5 },
        label = { TX("good for you", "gut für dich"), TX("buff food", "Essen mit Buff"), TX("sells well", "verkauft sich"), "", "" },
        tip = TX("Food with a buff for your class first, then other buff food, then what sells for more than it costs.",
            "Zuerst Essen mit einem Buff für deine Klasse, dann anderes Essen mit Buff, dann was mehr bringt, als es kostet."),
        tier = function(x)
            local stat = x.cat and x.cat:match("^(%a+).* Food$")
            if stat then
                local good = FOOD[select(2, UnitClass("player")) or ""] or ""
                return good:find(stat, 1, true) and 1 or 2
            end
            return x.sells and 3 or 4
        end,
        leave = Camp,
    },
}
function TR.Has(key) return TRAIN[key] ~= nil and ns.RecipeData.profs[key] ~= nil end

-- what a character has set and done per profession: { goal, log, pins, on }. Version 0.6.15 kept
-- Tailoring alone in fields of its own, they move over.
local function Mine(c, key)
    c.training = c.training or {}
    if c.trainGoal or c.trainLog or c.trainPins or c.trainOn then
        c.training.tailoring = c.training.tailoring or { goal = c.trainGoal, log = c.trainLog, pins = c.trainPins, on = c.trainOn }
        c.trainGoal, c.trainLog, c.trainPins, c.trainOn = nil, nil, nil, nil
    end
    local t = c.training[key or KEY]
    if not t then t = {}; c.training[key or KEY] = t end
    return t
end

local function ProfName(key)
    local c = FK().Char()
    local pr = c and c.profs and c.profs[key]
    if pr and pr.name then return pr.name end
    local p = D.PROFS[key]
    return p and p.spell and FK().SpellName(p.spell) or (p and p.names and TX(p.names[1], p.names[2])) or key
end
local function RecipeName(o) return FK().SpellName(o.id) or o.e[1] end
local function ItemName(id)
    local n = FK().ItemName(id)
    if not n and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return n or ("item " .. id)
end
local function ItemIcon(id)
    local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
    return fn and fn(id) or "Interface\\Icons\\INV_Misc_QuestionMark"
end
local function Count(id, bank)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    local n = fn and fn(id, bank or false) or 0
    if issecretvalue and issecretvalue(n) then return 0 end
    return n or 0
end

------------------------------------------------------------
-- What the recipes cost and what they are good for
------------------------------------------------------------
local CLOTH = { [2589] = true, [2592] = true, [4306] = true, [4338] = true, [14047] = true, [14256] = true }
-- Mooncloth: once every few days, no way to train. Winter clothes: their vendors come only at Winter Veil
-- (what a whole profession leaves out: TRAIN.leave)
local LEAVE = { [18560] = true, [44950] = true, [44958] = true }

-- bars and the like: what Mining makes (they come first in the shopping list, as cloth does)
local LEATHER, DISENCHANT = {}, {}
for _, id in ipairs({ 2934, 2318, 2319, 4234, 4304, 8170, 783, 4232, 4235, 8169, 8171 }) do LEATHER[id] = true end
for _, id in ipairs({ 10940, 11083, 11137, 11176, 16204, 10938, 10939, 10998, 11082, 11134, 11135, 11174, 11175, 16202, 16203,
    10978, 11084, 11138, 11139, 11177, 11178, 14343, 14344 }) do DISENCHANT[id] = true end
local smelted
local function Smelted(id)
    if not smelted then
        smelted = {}
        for _, e in pairs(ns.RecipeData.profs.mining or {}) do if e[2] and e[2] > 0 then smelted[e[2]] = true end end
    end
    return smelted[id]
end

local function Main(id) return CLOTH[id] or LEATHER[id] or DISENCHANT[id] or Smelted(id) end

-- one piece: vendor or auction price, else a guess from what a vendor pays; true = guessed
local function Price(id)
    local p = FK().Price(id)
    if p and p > 0 then return p, false end
    local sell = select(11, GII(id))
    if not sell and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    if sell and sell > 0 then return sell * (CLOTH[id] and 4 or 6), true end
    return 200, true
end

-- every recipe that can be on the way: known, from a trainer of my side, or bought with money only
local function Options(key)
    local all, fac = ns.RecipeData.profs[key] or {}, FK().Faction()
    local teach = {}
    local TD = ns.TrainerData and ns.TrainerData.profs[key]
    for _, r in ipairs(TD and TD.recipes or {}) do
        if #(fac == "H" and r[8] or r[7]) > 0 then teach[r[1]] = r end
    end
    local c = FK().Char()
    local has = c and c.profs and c.profs[key]
    local out, byItem = {}, {}
    local T = TRAIN[key]
    local leave, second = T.leave, D.PROFS[key].secondary
    -- 25 Dec 2026: trainers of a specialization (gnomes, weaponsmiths, dragonscale ...) teach a handful of
    -- recipes and only to their own people; the ordinary ones of a main profession teach many more
    local size = {}
    for _, t in pairs(teach) do
        for _, n in ipairs(fac == "H" and t[8] or t[7]) do size[math.abs(n)] = (size[math.abs(n)] or 0) + 1 end
    end
    local function Closed(id, skill)
        if SPECIAL[id] then return true end
        if second or key == "alchemy" or not teach[id] or skill < 200 then return false end
        for _, n in ipairs(fac == "H" and teach[id][8] or teach[id][7]) do if size[math.abs(n)] >= 20 then return false end end
        return true
    end
    for id, e in pairs(all) do
        local o
        local y, g = e[6], e[8]
        if y and g and e[2] and (e[2] > 0 or T.noItem) and e[11] and not LEAVE[id] and not (leave and leave(e, id)) then
            local ways = e[14] or ""
            if has and FK().Known(key, id) then
                o = { known = true, learn = 1, cost = 0 }
            elseif ways == "A" then
                o = { known = true, learn = e[9] or 1, cost = 0 }
            elseif Closed(id, e[9] or 1) then
                o = nil
            elseif teach[id] then
                o = { how = "T", learn = FK().SeenSkill(id) or teach[id][2] or e[9] or 1, cost = teach[id][3] or 0 }
            elseif ways:find("V", 1, true) and e[15] and not e[20] and not e[24]
                and e[23] ~= "Shirts" and e[23] ~= "Dressed for the Occasion" then -- costumes only at festivals
                -- without a price it is paid with something else than money
                local best, plenty
                for i = 1, #e[15], 4 do
                    local n = ns.RecipeData.npcs[e[15][i]]
                    local side, price = n and n[5] or "B", e[15][i + 1] or 0
                    if n and n[2] and n[2] > 0 and (side == fac or side == "B") and price > 0 then
                        best = math.min(best or price, price)
                        if e[15][i + 2] == 0 then plenty = true end
                    end
                end
                if best then o = { how = "V", learn = e[9] or 1, cost = best, few = not plenty } end
            end
        end
        if o then
            o.id, o.e, o.pid, o.y, o.g, o.mats, o.out = id, e, e[2] > 0 and e[2] or nil, y, g, {}, math.max(1, e[3] or 1)
            for i = 1, #e[11], 2 do o.mats[#o.mats + 1] = { id = e[11][i], n = e[11][i + 1] } end
            out[#out + 1] = o
            if e[23] == "Reagents" and not T.chain and o.pid then byItem[o.pid] = o; o.inter = true end
        end
    end
    if T.chain then
        local made, used = {}, {}
        for _, o in ipairs(out) do
            for _, m in ipairs(o.mats) do used[m.id] = true end
            local b = o.pid and made[o.pid]
            if o.pid and (not b or o.learn < b.learn or (o.learn == b.learn and o.id < b.id)) then made[o.pid] = o end
        end
        for item, o in pairs(made) do if used[item] then byItem[item] = o; o.inter = true end end
    end
    for i, id in ipairs(T.once or {}) do
        for _, o in ipairs(out) do if o.id == id then o.once = i end end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out, byItem
end

local function Rate(o, byItem, useful, T)
    if o.raw then return end
    local raw = 0
    o.raw, o.depth = 1, 0 -- (for now, should two recipes need each other)
    for _, m in ipairs(o.mats) do
        local i = byItem[m.id]
        if i and i ~= o then
            Rate(i, byItem, useful, T)
            raw = raw + i.raw * m.n / i.out
            o.after = math.max(o.after or 0, i.learn, i.after or 0) -- its cloth must be there first
            o.depth = math.max(o.depth, (i.depth or 0) + 1)
        else
            raw = raw + Price(m.id) * m.n
        end
    end
    o.raw = math.max(1, raw)
    local cat = o.e[23]
    local _, q, loc, class
    if o.pid then _, _, q, _, _, _, _, _, loc, _, _, class = GII(o.pid) end
    local sale = o.pid and FK().AuctionPrice and FK().AuctionPrice(o.pid)
    o.tier = T.tier({ name = o.e[1], cat = cat, q = q, class = class, loc = loc, sells = sale and sale * 0.95 * o.out > o.raw })
    o.eff = o.raw * (useful and T.factor[o.tier] or 1)
    -- trainers are the plain way (Andreas); a vendor somewhere in the world must be worth it
    o.trip = o.how == "V" and (o.few and 10000 or 3000) or 0
    if o.how == "V" then o.eff = o.eff * 1.4 end
end

local function Chance(o, skill)
    if skill < o.y then return 1 end
    if skill >= o.g then return 0 end
    return (o.g - skill) / math.max(1, o.g - o.y)
end

------------------------------------------------------------
-- The best recipe for every skill point (backwards from the goal, so that a recipe is only worth
-- learning when it is used long enough)
------------------------------------------------------------
local function Policy(opts, from, goal, free)
    local pick = {}               -- pick[skill] = { best = o, stay = { [o] = true } }
    local nextBest, nextOf = 0, {} -- cost from the next skill point to the goal
    for s = goal - 1, from, -1 do
        local best, bestO, of, stay = nil, nil, {}, {}
        for _, o in ipairs(opts) do
            if (free or not o.inter) and not o.once and s >= o.learn and s >= (o.after or 0) then
                local ch = Chance(o, s)
                if ch > 0 then
                    -- 60 pieces for the last few points of a recipe: cheap, but nobody wants to stand there for it
                    local dull = free and ch < 0.3 and 0.3 / ch or 1
                    local craft = o.eff * dull / ch + math.min(nextOf[o] or math.huge, nextBest)
                    of[o] = craft
                    -- a change costs a way and is one more thing to do
                    local start = craft + (o.known and 0 or o.cost + o.trip) + o.eff * 3
                    if not best or start < best then best, bestO = start, o end
                end
            end
        end
        if not best then best = nextBest + 1e7 end
        for o, v in pairs(of) do
            if v <= best then stay[o] = true end
            of[o] = math.min(v, best)
        end
        pick[s] = { best = bestO, stay = stay }
        nextBest, nextOf = best, of
    end
    return pick
end

------------------------------------------------------------
-- Walk the way once. bolts = how often to make each intermediate item (bolts of cloth, grinding stones, oils) (they come first, because
-- they give skill points and are needed later anyway)
------------------------------------------------------------
local function Walk(p, bolts)
    local steps, s, cap = {}, p.rank, p.cap
    local know, rem, later, tool = {}, {}, {}, {}
    for o, n in pairs(bolts) do rem[o] = n end
    local cur
    local function Add(st) steps[#steps + 1] = st return st end
    local function Skill() return math.floor(s + 1e-6) end
    local level = p.level
    local function NextRank() for _, r in ipairs(p.ranks) do if r.max > cap then return r end end end
    local function TakeRank(r)
        if (r.level or 0) > level then
            Add({ kind = "level", from = Skill(), level = r.level, rank = r })
            level = r.level
        end
        Add({ kind = "rank", from = Skill(), rank = r, cost = r.cost or 0 })
        cap = r.max
    end
    if not p.has then
        local r = p.ranks[1]
        if (r.level or 0) > level then Add({ kind = "level", from = 0, level = r.level, rank = r }); level = r.level end
        Add({ kind = "prof", from = 0, rank = r, cost = r.cost or 0 })
        cap, s = r.max, math.max(1, s)
    end
    local function Learn(o)
        if o.known or know[o] then return end
        know[o] = true
        Add({ kind = "learn", from = Skill(), o = o, cost = o.cost })
        -- already at a trainer: take the next rank along
        local r = NextRank()
        if o.how == "T" and r and cap < p.goal and Skill() >= (r.skill or 0) and (r.level or 0) <= level and not r.special then TakeRank(r) end
    end
    local function Make(o, batch)
        local st = steps[#steps]
        if not (st and st.kind == "make" and st.o == o) then
            st = Add({ kind = "make", o = o, from = Skill(), n = 0, waste = 0, batch = batch })
        end
        return st
    end
    local guard = 0
    while s < p.goal - 1e-6 and guard < 2000 do
        guard = guard + 1
        if Skill() >= cap then
            local r = NextRank()
            if not r then break end
            TakeRank(r)
        end
        -- cloth first
        local bolt
        for _, o in ipairs(p.inter) do
            if (rem[o] or 0) > 0 and not later[o] and Skill() >= o.learn then
                -- a great many without a point: only when they are needed
                -- and what is in the bags is used up first (24 Dec 2026, Andreas: "1 bolt" at skill 53)
                if Chance(o, Skill()) <= 0 and (rem[o] > 60 or p.have(o.pid) > 0) then later[o] = true
                else bolt = o break end
            end
        end
        -- a tool of the trade, once, as soon as it can be made (of the rods only the highest one)
        local one
        if not bolt then
            for i = #p.once, 1, -1 do
                local o = p.once[i]
                if not tool[o] and Skill() >= math.max(o.learn, o.after or 0) then
                    tool[o] = true
                    if p.have(o.pid) <= 0 then one = o end
                    if p.best then for j = 1, i do tool[p.once[j]] = true end end
                    if one or p.best then break end
                end
            end
        end
        if one then
            Learn(one)
            local st = Add({ kind = "make", o = one, from = Skill(), n = 1, waste = 0, tool = true })
            s = math.min(p.goal, s + (Skill() < cap and Chance(one, Skill()) or 0))
            st.to = Skill()
        elseif bolt then
            Learn(bolt)
            local st = Make(bolt, true)
            while rem[bolt] > 1e-6 and not later[bolt] and s < p.goal - 1e-6 do
                local ch = Skill() < cap and Chance(bolt, Skill()) or 0
                if ch <= 0 then
                    -- at the cap of a rank the points would be lost: first the rank
                    if Skill() >= cap and Chance(bolt, Skill()) > 0 and NextRank() then break end
                    if rem[bolt] > 60 then later[bolt] = true break end
                    st.n, st.waste, rem[bolt] = st.n + rem[bolt], st.waste + rem[bolt], 0
                else
                    local todo = (Skill() + 1 - s) / ch
                    local n = math.min(todo, rem[bolt])
                    st.n, rem[bolt], s = st.n + n, rem[bolt] - n, s + n * ch
                end
            end
            st.to = Skill()
        else
            local at = p.pick[Skill()]
            local o = at and (cur and at.stay[cur] and cur or at.best)
            if not o then
                -- no recipe gives a point here
                Add({ kind = "gap", from = Skill() })
                break
            end
            cur = o
            Learn(o)
            local st = Make(o)
            st.n = st.n + (Skill() + 1 - s) / Chance(o, Skill())
            s = Skill() + 1
            st.to = Skill()
        end
    end
    -- what was put off comes right before the step that needs it
    -- (what is made of other parts first, so that those find it there)
    local put = {}
    for o in pairs(later) do put[#put + 1] = o end
    table.sort(put, function(a, b) if a.depth ~= b.depth then return a.depth > b.depth end return a.id < b.id end)
    for _, o in ipairs(put) do
        local stock, i = p.have(o.pid), 1
        while i <= #steps do
            local st = steps[i]
            if st.kind == "make" and st.o == o then stock = stock + math.ceil(st.n - 1e-4) * o.out
            elseif st.kind == "make" then
                for _, m in ipairs(st.o.mats) do
                    if m.id == o.pid then
                        local n = math.ceil(st.n - 1e-4) * m.n
                        local can = math.floor(stock / m.n)
                        if n > stock and can > 0 then
                            -- first the pieces there is cloth for, the rest after the next batch
                            -- (with parts of parts the numbers are exact: every piece counts)
                            local all, sk = math.ceil(st.n - 1e-4), st.from
                            for _ = 1, can do sk = sk + Chance(st.o, math.floor(sk + 1e-6)) end
                            local mid = math.max(st.from, math.min(st.to, math.floor(sk + 1e-6)))
                            -- enough on average already: no extra batch for a last piece or two
                            if mid < st.to or (p.exact and all > can) then
                                table.insert(steps, i + 1, { kind = "make", o = st.o, from = mid, to = st.to, n = all - can, waste = 0, batch = st.batch })
                            end
                            st.n, st.to = can, mid
                            stock = stock - can * m.n
                        elseif n > stock then
                            if not o.known and not know[o] then
                                know[o] = true
                                table.insert(steps, i, { kind = "learn", from = st.from, o = o, cost = o.cost })
                                i = i + 1
                            end
                            local make = math.ceil((n - stock) / o.out)
                            table.insert(steps, i, { kind = "make", o = o, from = st.from, to = st.from, n = make, waste = make, batch = true })
                            stock, i = stock + make * o.out - n, i + 1
                        else
                            stock = stock - n
                        end
                    end
                end
            end
            i = i + 1
        end
    end
    local need = {}
    for _, st in ipairs(steps) do
        if st.kind == "make" then
            st.n = math.ceil(st.n - 1e-4)
            st.waste = math.floor(st.waste + 1e-4)
            for _, m in ipairs(st.o.mats) do need[m.id] = (need[m.id] or 0) + m.n * st.n end
        end
    end
    return steps, need
end

-- Is an intermediate item there whenever a step needs it? How many are missing at the worst moment, and
-- how many come from steps made for their skill points alone (not from the batches for later).
local function Shortage(p, steps, o)
    local stock, worst, free = p.have(o.pid), 0, 0
    for _, st in ipairs(steps) do
        if st.kind == "make" then
            for _, m in ipairs(st.o.mats) do if m.id == o.pid then stock = stock - m.n * st.n end end
            worst = math.min(worst, stock)
            if st.o == o then
                stock = stock + st.n * o.out
                if not st.batch then free = free + st.n * o.out end
            end
        end
    end
    return -worst, free
end

-- p = { key, has, rank, cap, level, goal, useful, have = function(item) }
function TR.Plan(p)
    local opts, byItem = Options(p.key)
    local T = TRAIN[p.key]
    p.ranks = ns.DB.ProfessionRanks(p.key)
    -- the data says level 5 for beginners, but Andreas' Gildenmagd learned Tailoring at level 1
    if p.ranks[1] then p.ranks[1].level = 0 end
    p.rank = p.has and math.max(1, p.rank) or 1
    -- no trainer for the higher ranks: a book, a quest
    for _, k in ipairs(p.ranks) do
        local b = BOOK[p.key] and BOOK[p.key][k.name]
        if b then
            k.special, k.skill, k.level, k.cost = b, b.skill, b.level, 0
            local stock = b.item and ns.VendorData.stock[b[FK().Faction()]]
            for i = 1, #(stock or {}), 4 do if stock[i] == b.item then k.cost = stock[i + 1] end end
        end
    end
    p.inter, p.once, p.best, p.exact = {}, {}, T.best, T.chain
    for _, o in ipairs(opts) do Rate(o, byItem, p.useful, T) end
    for _, o in ipairs(opts) do if o.inter then p.inter[#p.inter + 1] = o end; if o.once then p.once[#p.once + 1] = o end end
    table.sort(p.once, function(a, b) return a.once < b.once end)
    table.sort(p.inter, function(a, b)
        if a.learn ~= b.learn then return a.learn < b.learn end
        if a.depth ~= b.depth then return a.depth < b.depth end
        return a.id < b.id
    end)
    p.pick = Policy(opts, p.rank, p.goal, T.free)
    local bolts, steps, need = {}, nil, nil
    for _, o in ipairs(p.inter) do bolts[o] = 0 end
    for round = 1, 40 do
        steps, need = Walk(p, bolts)
        local ok = true
        for _, o in ipairs(p.inter) do
            local want = math.max(0, (need[o.pid] or 0) - p.have(o.pid))
            if T.free then
                local short, free = Shortage(p, steps, o)
                want = math.ceil(math.max(0, want - free) / o.out)
                if short > 0 then want = math.max(want, bolts[o] + math.ceil(short / o.out)) end
            end
            -- fewer bolts mean more pieces and more pieces need more bolts: meet in the middle
            if want > bolts[o] then
                ok = false
                bolts[o] = round > 25 and want or math.max(bolts[o] + 1, math.ceil((bolts[o] + want) / 2))
            elseif want < bolts[o] - 2 and round <= 25 then
                ok = false
                bolts[o] = math.floor((bolts[o] + want) / 2)
            end
        end
        if ok then break end
    end
    -- the shopping list: everything that is not made on the way
    local list = {}
    for id, n in pairs(need) do
        if not byItem[id] then list[#list + 1] = { id = id, need = n } end
    end
    local learnCost = 0
    for _, st in ipairs(steps) do learnCost = learnCost + (st.cost or 0) end
    return steps, list, learnCost, byItem
end

------------------------------------------------------------
-- What my other characters have: every character remembers its cloth, thread and so on
------------------------------------------------------------
local matIds
local function MatIds()
    if matIds then return matIds end
    local set = {}
    for _, key in ipairs(KEYS) do
        for _, e in pairs(ns.RecipeData.profs[key] or {}) do
            for i = 1, #(e[11] or {}), 2 do set[e[11][i]] = true end
        end
    end
    matIds = set
    return set
end
local function SaveMats()
    local c = FK() and FK().Char()
    if not c then return end
    local t = {}
    for id in pairs(MatIds()) do
        local n = Count(id, true)
        if n > 0 then t[id] = n end
    end
    c.mats = t
end
-- bags, bank, others { { name, n }, ... }, the sum of all
local function Stock(id)
    local bags, all = Count(id), Count(id, true)
    local others, sum = {}, math.max(bags, all)
    local fac = UnitFactionGroup("player")
    for ck, c in pairs(Chars()) do
        local n = c.mats and c.mats[id]
        local f = c.info and c.info.faction
        if n and n > 0 and ck ~= MyKey() and not c.hidden and (not f or f == fac) then
            others[#others + 1] = { ShortName(ck), n }
            sum = sum + n
        end
    end
    table.sort(others, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    return bags, math.max(0, all - bags), others, sum
end
TR.Stock = Stock

------------------------------------------------------------
-- What is done already: skill points and the recipe that brought them
------------------------------------------------------------
local lastCast, lastRank = {}, {} -- per profession
local function LogSkill()
    local c = FK() and FK().Char()
    for _, key in ipairs(KEYS) do
        local pr = c and c.profs and c.profs[key]
        local rank, was, cast = pr and pr.rank, lastRank[key], lastCast[key]
        if rank and was and rank > was and cast then
            local t = Mine(c, key)
            t.log = t.log or {}
            local log = t.log
            local l = log[#log]
            if l and l.id == cast and l.to == was then l.to = rank
            else log[#log + 1] = { id = cast, from = was, to = rank } end
            while #log > 10 do table.remove(log, 1) end
        end
        lastRank[key] = rank
    end
end

------------------------------------------------------------
-- Ways: trainers and vendors
------------------------------------------------------------
local function RankWay(r)
    local TD, fac = ns.TrainerData, FK().Faction()
    if r.special then
        local id = r.special[fac]
        local v = ns.VendorData.npcs[id]
        local map, x, y, name
        if v then name, map, x, y = v[1], v[2], v[3], v[4]
        elseif TD.trainers[id] then name, map, x, y = unpack(TD.trainers[id], 1, 4) end
        if not map then return nil end
        name = ns.VendorData.names[id] or name
        return { map = map, x = x, y = y, name = name, icon = FK().ProfIcon(KEY) }, name, FK().ZoneName(map)
    end
    local ids = {}
    local c = FK().Char()
    for _, id in ipairs(ns.RankTrainers[KEY] and ns.RankTrainers[KEY][r.name] or {}) do
        local t = TD.trainers[id]
        if t and (t[5] == fac or t[5] == "B") then ids[#ids + 1] = t[6] and id or -id end
    end
    if #ids == 0 then return nil end
    -- the data says that higher trainers teach beginners too, but Sellandus (up to 150) did not
    -- (24 Dec 2026, Andreas): for the first rank only those who teach up to 75, if there are any
    if r.max <= 75 then
        local first = {}
        for _, x in ipairs(TD.profs[KEY].trainers or {}) do
            for _, id in ipairs(ids) do
                if math.abs(id) == x[1] and (x[2] or 0) > 0 and x[2] <= 75 then first[#first + 1] = id end
            end
        end
        if #first > 0 then ids = first end
    end
    local pr = c and c.profs and c.profs[KEY]
    local pick = ns.Src.PickTrainers(ids, 1, KEY, pr and pr.rank or 0)
    local w = pick[1] and pick[1].way
    if not w then return nil end
    w.prof, w.icon = ProfName(KEY), FK().ProfIcon(KEY)
    return w, w.name, FK().ZoneName(w.map)
end
local function StepWay(st)
    if st.kind == "learn" then
        local ok, src = pcall(ns.Sources.Collect, KEY, st.o.id, RecipeName(st.o))
        for _, e in ipairs(ok and src and src[st.o.how] or {}) do
            if e.way then return e.way, e.short, e.zone end
        end
    elseif st.kind == "rank" or st.kind == "prof" then
        return RankWay(st.rank)
    end
end

------------------------------------------------------------
-- Window
------------------------------------------------------------
local Refresh
local steps, mats, learnCost, goal = {}, {}, 0, 75
local offS, offM = 0, 0

local f = CreateFrame("Frame", "FieldkitTraining", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
f:RegisterForDrag("LeftButton")
f:SetClampedToScreen(true)
f:SetScript("OnDragStart", function(self) if not self.docked then self:StartMoving() end end)
f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if self.docked then return end
    local p, _, rp, x, y = self:GetPoint()
    S().trPos = { p, rp, x, y }
end)
f:Hide()
tinsert(UISpecialFrames, "FieldkitTraining")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
title:SetText(TX("Fieldkit: Training", "Fieldkit: Ausbildung"))
local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)
if ns.HelpButton then ns.HelpButton(f, "training"):SetPoint("RIGHT", close, "LEFT", -2, 0) end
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
    b.text:SetTextColor(on and 1 or 0.8, on and 0.82 or 0.75, on and 0 or 0.65)
end
local function Tip(b, head, text)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(head, 1, 1, 1)
        GameTooltip:AddLine(type(text) == "function" and text() or text, 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
end

-- head: profession, bar, goal, way
local pIcon = f:CreateTexture(nil, "ARTWORK")
pIcon:SetSize(34, 34)
pIcon:SetPoint("TOPLEFT", 22, -46)
local pName = Text(f, "GameFontNormalLarge")
pName:SetPoint("TOPLEFT", 64, -46)
local pRank = Text(f, "GameFontHighlight")
pRank:SetPoint("LEFT", pName, "RIGHT", 10, 0)
local barBg = f:CreateTexture(nil, "ARTWORK")
barBg:SetPoint("TOPLEFT", 64, -68)
barBg:SetSize(312, 10)
barBg:SetColorTexture(0.17, 0.15, 0.1, 1)
local bar = f:CreateTexture(nil, "OVERLAY")
bar:SetPoint("TOPLEFT", barBg, "TOPLEFT")
bar:SetHeight(10)
bar:SetColorTexture(0.25, 0.8, 0.25, 1)

local goalLabel = Text(f, "GameFontNormal")
goalLabel:SetPoint("TOPLEFT", 396, -58)
goalLabel:SetText(TX("Goal", "Ziel"))
local goals = {}
for i, g in ipairs({ 75, 150, 225, 300 }) do
    local b = Flat(f)
    b:SetSize(42, 26)
    b:SetPoint("TOPLEFT", 432 + (i - 1) * 46, -52)
    b.text = Text(b, "GameFontHighlight", "CENTER")
    b.text:SetPoint("CENTER")
    b.text:SetText(tostring(g))
    b.goal = g
    b:SetScript("OnClick", function()
        local c = FK().Char()
        if c then Mine(c).goal = g end
        offS, offM = 0, 0
        Refresh()
    end)
    goals[i] = b
end
local modes = {}
for i, m in ipairs({
    { "useful", TX("Useful", "Nützlich"), function() return TRAIN[KEY].tip end },
    { "cheap", TX("Cheap", "Billig"), TX("As little money for materials as possible, whatever comes out of it.",
        "Möglichst wenig Geld für Materialien, egal, was dabei herauskommt.") } }) do
    local b = Flat(f)
    b:SetSize(84, 26)
    b:SetPoint("TOPLEFT", 628 + (i - 1) * 88, -52)
    b.text = Text(b, "GameFontHighlight", "CENTER")
    b.text:SetPoint("CENTER")
    b.text:SetText(m[2])
    b.mode = m[1]
    b:SetScript("OnClick", function()
        S().trMode = m[1]
        offS, offM = 0, 0
        Refresh()
    end)
    Tip(b, m[2], m[3])
    modes[i] = b
end

-- which profession: one icon each at the top left (25 Dec 2026, Andreas: Alchemy and Blacksmithing too).
-- As in the workbench, a click also switches Blizzard's profession window if you have the profession.
local picks = {}
for i, key in ipairs(KEYS) do
    local b = CreateFrame("Button", nil, f)
    b:SetSize(24, 24)
    b:SetPoint("TOPLEFT", 22 + (i - 1) * 30, -13)
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetPoint("TOPLEFT", -2, 2); b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
    b.edge:SetColorTexture(1, 0.82, 0, 1)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b.key = key
    b:SetScript("OnClick", function() TR.Open(key) end)
    b:SetScript("OnEnter", function(self)
        local c = FK().Char()
        local pr = c and c.profs and c.profs[key]
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ProfName(key), 1, 1, 1)
        GameTooltip:AddLine(pr and ((pr.rank or 0) .. " / " .. (pr.max or 0))
            or TX("Not learned. The training begins at the trainer.", "Noch nicht gelernt. Die Ausbildung beginnt beim Lehrer."), 1, 0.82, 0, true)
        GameTooltip:Show()
        if pr and key ~= KEY and ns.ProfSwitch then ns.ProfSwitch.Cover(self, f, key, TR.Open, ProfName(key)) end
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    picks[i] = b
end

------------------------------------------------------------
-- open a recipe, set the arrow
------------------------------------------------------------
local function BusyProfs()
    local c, t = FK().Char(), {}
    if D.PROFS[KEY].secondary then return t end -- everybody can have all of these
    for _, key in ipairs(D.ORDER) do
        local pr = c.profs and c.profs[key]
        if pr and key ~= KEY and D.PROFS[key] and not D.PROFS[key].secondary then t[#t + 1] = (pr.name or key) .. " " .. (pr.rank or 0) end
    end
    return t
end
local openTry = 0
local function OpenRecipe(o, n, id)
    n = n or 1
    if n == 1 then openTry = openTry + 1; id = openTry elseif id ~= openTry then return end
    local PF = _G.ProfessionsFrame
    if PF and PF:IsShown() and FK().OpenProfKey() == KEY then
        FK().OpenRecipe(o.id, RecipeName(o))
        if n == 1 or n == 100 then return end
        -- just switched: the list may need a moment, once more
        C_Timer.After(0.4, function() if id == openTry then OpenRecipe(o, 100, id) end end)
    elseif n < 10 then
        C_Timer.After(0.3, function() OpenRecipe(o, n + 1, id) end)
    else
        FK().Print(TX("Open the profession window for %s first.", "Öffne zuerst das Berufefenster für %s."):format(ProfName(KEY)))
    end
end
local function Go(st)
    if st.kind == "make" then
        if st.o.known then OpenRecipe(st.o)
        else FK().Print(TX("You have to learn %s first.", "%s musst du erst lernen."):format(RecipeName(st.o))) end
        return
    end
    if st.kind == "level" or st.kind == "gap" or st.kind == "done" then return end
    -- 24 Dec 2026 (Andreas at Sellandus with two main professions): no trainer can help there
    if st.kind == "prof" and #BusyProfs() >= 2 then
        FK().Print(TX("No trainer can teach you %s yet: you have two main professions (%s). Unlearn one of them first.",
            "Noch kann dir kein Lehrer %s beibringen: Du hast schon zwei Hauptberufe (%s). Verlerne zuerst einen davon."):format(ProfName(KEY), table.concat(BusyProfs(), ", ")))
        return
    end
    local w, name, zone = StepWay(st)
    if w then
        FK().SetWaypoint(w)
        FK().Print(TX("Arrow to %s (%s).", "Richtungspfeil zu %s (%s)."):format(name or "?", zone or "?"))
    else
        FK().Print(TX("No way known.", "Kein Weg bekannt."))
    end
end

------------------------------------------------------------
-- steps on the left
------------------------------------------------------------
local ROWS, ROW_H = 10, 44
local listBox = CreateFrame("Frame", nil, f)
listBox:SetPoint("TOPLEFT", 20, -96)
listBox:SetSize(476, ROWS * ROW_H)
listBox:EnableMouseWheel(true)

local RANK_DE = { Apprentice = "Lehrling", Journeyman = "Geselle", Expert = "Experte", Artisan = "Fachmann" }
local function RankName(r)
    return (ns.L and ns.L.RANKS and ns.L.RANKS[r.name]) or (DE and RANK_DE[r.name]) or r.name
end

-- who of my characters would be better off with it
local function BetterFor(o)
    local UP = ns.Upgrades
    if not (UP and UP.Gain and ns.GearCanUse) then return nil end
    if not o.pid then return nil end
    local link, names = "item:" .. o.pid, {}
    for ck, c in pairs(Chars()) do
        local cls, lvl = c.info and c.info.class, c.info and c.info.level or 1
        if ck == MyKey() then lvl = UnitLevel("player") or lvl end
        if cls and c.wear and not c.hidden and ns.GearCanUse(cls, lvl, link) then
            local ok, gain = pcall(UP.Gain, c, link)
            if ok and gain and gain >= (UP.MIN_GAIN or 0.25) then names[#names + 1] = ShortName(ck) end
        end
    end
    table.sort(names)
    return #names > 0 and table.concat(names, ", ") or nil
end

local function RowTip(self)
    local st = self.st
    if not st then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if st.o then
        local id = st.o.pid
        if not (pcall(function() if id then GameTooltip:SetItemByID(id) else GameTooltip:SetSpellByID(st.o.id) end end)) then
            GameTooltip:SetText(RecipeName(st.o), 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        if st.kind == "make" then
            for _, m in ipairs(st.o.mats) do
                GameTooltip:AddDoubleLine(ItemName(m.id), m.n .. " x " .. st.n .. " = " .. (m.n * st.n), 1, 1, 1, 1, 0.82, 0)
            end
            if st.waste > 0 then
                GameTooltip:AddLine(TX("The last %d give no more skill points, but the next steps need them.",
                    "Die letzten %d geben keine Skillpunkte mehr, aber die nächsten Schritte brauchen sie."):format(st.waste), 1, 0.72, 0.3, true)
            end
            local who = BetterFor(st.o)
            if who then GameTooltip:AddLine(TX("An upgrade for: ", "Ein Upgrade für: ") .. who, 0.25, 1, 0.25, true) end
            if st.o.known then GameTooltip:AddLine(TX("Click: open the recipe.", "Klick: Rezept öffnen."), 0.5, 0.75, 1) end
        else
            GameTooltip:AddLine(st.o.how == "V" and TX("Click: arrow to the vendor.", "Klick: Richtungspfeil zum Händler.")
                or TX("Click: arrow to the trainer.", "Klick: Richtungspfeil zum Lehrer."), 0.5, 0.75, 1)
        end
    else
        GameTooltip:SetText(self.what:GetText() or "", 1, 1, 1)
        local sub = self.sub:GetText()
        if sub and sub ~= "" then GameTooltip:AddLine(sub, 1, 0.82, 0, true) end
        if st.kind == "prof" and #BusyProfs() >= 2 then
            GameTooltip:AddLine(TX("A character can have two main professions. You have to unlearn one of them first, its skill and recipes are lost.",
                "Ein Charakter kann zwei Hauptberufe haben. Einen davon musst du erst verlernen, sein Skill und seine Rezepte sind dann weg."), 1, 0.6, 0.35, true)
        end
        local bring = st.rank and st.rank.special and st.rank.special.bring
        if st.kind == "rank" and bring then
            local t = {}
            for i = 1, #bring, 2 do t[#t + 1] = bring[i + 1] .. " " .. ItemName(bring[i]) end
            GameTooltip:AddLine(TX("The quest wants: ", "Die Quest verlangt: ") .. table.concat(t, ", "), 1, 1, 1, true)
        end
        if st.kind == "rank" and st.rank.special then
            GameTooltip:AddLine(TX("Click: arrow there.", "Klick: Richtungspfeil dorthin."), 0.5, 0.75, 1)
        elseif st.kind == "rank" or (st.kind == "prof" and #BusyProfs() < 2) then
            GameTooltip:AddLine(TX("Click: arrow to the trainer.", "Klick: Richtungspfeil zum Lehrer."), 0.5, 0.75, 1)
        end
    end
    GameTooltip:Show()
end

-- a click on a recipe while another profession is open: only a secure button may switch
local function CoverFor(b, st)
    local PS = ns.ProfSwitch
    if PS and st and st.kind == "make" and st.o.known then
        PS.Cover(b, f, KEY, function()
            openTry = openTry + 1
            OpenRecipe(st.o, 2, openTry)
        end, RecipeName(st.o))
    end
end

local rows = {}
for i = 1, ROWS do
    local r = Flat(listBox)
    r:SetSize(476, ROW_H - 4)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(28, 28)
    r.icon:SetPoint("LEFT", 7, 0)
    r.range = Text(r, "GameFontNormalSmall")
    r.range:SetPoint("LEFT", 44, 0)
    r.range:SetWidth(76)
    r.side = Text(r, "GameFontHighlightSmall", "RIGHT")
    r.side:SetPoint("TOPRIGHT", -9, -6)
    r.what = Text(r, "GameFontHighlight")
    r.what:SetPoint("TOPLEFT", 122, -5)
    r.what:SetPoint("RIGHT", r.side, "LEFT", -8, 0)
    r.sub = Text(r)
    r.sub:SetPoint("BOTTOMLEFT", 122, 5)
    r.sub:SetPoint("RIGHT", -9, 0)
    r:SetScript("OnEnter", RowTip)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnClick", function(self) if self.st then Go(self.st) end end)
    rows[i] = r
end
local more = Text(f, "GameFontDisableSmall")
more:SetPoint("BOTTOMLEFT", 24, 68)

local function Matline(st)
    local t = {}
    for _, m in ipairs(st.o.mats) do t[#t + 1] = (m.n * st.n) .. " " .. ItemName(m.id) end
    return table.concat(t, ", ")
end
local function FillRow(r, st, first)
    r.st = st
    local range, what, sub, side, icon = "", "", "", "", nil
    local c1, c2, c3 = 1, 0.82, 0
    local bg = { 0.09, 0.08, 0.06 }
    if st.kind == "make" then
        range = st.to > st.from and (st.from .. TX(" to ", " bis ") .. st.to) or TX("at ", "bei ") .. st.from
        what = st.n .. " x " .. RecipeName(st.o)
        sub = Matline(st)
        side = st.batch and TX("for later steps", "für später") or st.tool and TX("tool", "Werkzeug") or TRAIN[KEY].label[st.o.tier] or ""
        icon = st.o.pid and ItemIcon(st.o.pid) or (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(st.o.id)) or FK().ProfIcon(KEY)
    elseif st.kind == "learn" then
        range = TX("at ", "bei ") .. st.from
        what = TX("Learn: ", "Lernen: ") .. RecipeName(st.o)
        local _, name, zone = StepWay(st)
        sub = (st.o.how == "V" and TX("Vendor: ", "Händler: ") or TX("Trainer: ", "Lehrer: ")) .. (name and (name .. ", " .. (zone or "?")) or "?")
        side = FK().Money(st.cost)
        icon = "Interface\\Icons\\INV_Misc_Book_09"
        c1, c2, c3, bg = 0.49, 0.75, 1, { 0.07, 0.1, 0.13 }
    elseif st.kind == "rank" then
        range = TX("at ", "bei ") .. st.from
        what = TX("Learn: ", "Lernen: ") .. RankName(st.rank) .. TX(" (up to ", " (bis ") .. st.rank.max .. ")"
        local _, name, zone = StepWay(st)
        local sp = st.rank.special
        sub = (sp and (sp.item and TX("Book from: ", "Buch bei: ") or TX("Quest from: ", "Quest bei: ")) or TX("Trainer: ", "Lehrer: "))
            .. (name and (name .. ", " .. (zone or "?")) or TX("not known", "nicht bekannt"))
        side = sp and not sp.item and "Quest" or FK().Money(st.cost)
        icon = sp and sp.item and ItemIcon(sp.item) or FK().ProfIcon(KEY)
        c1, c2, c3, bg = 0.49, 0.75, 1, { 0.07, 0.1, 0.13 }
    elseif st.kind == "prof" then
        range = TX("Start", "Anfang")
        what = TX("Learn: ", "Lernen: ") .. ProfName(KEY)
        local busy = BusyProfs()
        if #busy >= 2 then
            sub = TX("Both main professions taken: ", "Beide Hauptberufe belegt: ") .. table.concat(busy, ", ")
            c1, c2, c3, bg = 1, 0.6, 0.35, { 0.16, 0.1, 0.05 }
        else
            local _, name, zone = StepWay(st)
            sub = TX("Trainer: ", "Lehrer: ") .. (name and (name .. ", " .. (zone or "?")) or "?")
            c1, c2, c3, bg = 0.49, 0.75, 1, { 0.07, 0.1, 0.13 }
        end
        side = FK().Money(st.cost)
        icon = FK().ProfIcon(KEY)
    elseif st.kind == "level" then
        range = TX("at ", "bei ") .. st.from
        what = TX("Reach level %d", "Stufe %d erreichen"):format(st.level)
        sub = TX("Before that nobody teaches you the rank %s. You are level %d.", "Vorher lehrt dich niemand den Rang %s. Du bist Stufe %d."):format(RankName(st.rank), UnitLevel("player") or 0)
        icon = "Interface\\Icons\\INV_Misc_PocketWatch_01"
        c1, c2, c3, bg = 1, 0.6, 0.35, { 0.16, 0.1, 0.05 }
    elseif st.kind == "gap" then
        range = TX("at ", "bei ") .. st.from
        what = TX("No recipe from here", "Ab hier kein Rezept")
        sub = TX("Trainers and vendors have nothing that gives a skill point here.", "Lehrer und Händler haben hier nichts, was einen Skillpunkt gibt.")
        icon = "Interface\\Icons\\INV_Misc_QuestionMark"
        c1, c2, c3 = 1, 0.6, 0.35
    else -- done
        range = st.from .. TX(" to ", " bis ") .. st.to
        what = FK().SpellName(st.id) or "?"
        sub = TX("done", "erledigt")
        icon = "Interface\\RaidFrame\\ReadyCheck-Ready"
        c1, c2, c3, bg = 0.5, 0.6, 0.45, { 0.06, 0.055, 0.04 }
    end
    r.icon:SetTexture(icon)
    r.range:SetText(range); r.range:SetTextColor(c1, c2, c3)
    r.what:SetText(what)
    local grey = st.kind == "done"
    r.what:SetTextColor(grey and 0.6 or 1, grey and 0.57 or 1, grey and 0.5 or 1)
    r.sub:SetText(sub)
    r.sub:SetTextColor(grey and 0.5 or 0.73, grey and 0.47 or 0.68, grey and 0.4 or 0.58)
    r.side:SetText(side); r.side:SetTextColor(0.73, 0.68, 0.58)
    if r.SetBackdropColor then
        r:SetBackdropColor(bg[1], bg[2], bg[3], 0.95)
        if first then r:SetBackdropBorderColor(c1, c2, c3, 1) else r:SetBackdropBorderColor(0.24, 0.2, 0.12, 1) end
    end
    r:Show()
end

------------------------------------------------------------
-- shopping list on the right
------------------------------------------------------------
local panel = Flat(f, "Frame")
panel:SetPoint("TOPLEFT", 508, -96)
panel:SetSize(290, ROWS * ROW_H - 4)
panel:EnableMouse(true)
panel:EnableMouseWheel(true)
if panel.SetBackdropColor then
    panel:SetBackdropColor(0.07, 0.06, 0.05, 0.95)
    panel:SetBackdropBorderColor(0.4, 0.33, 0.19, 1)
end
local mHead = Text(panel, "GameFontNormal")
mHead:SetPoint("TOPLEFT", 12, -10)
local MROWS, MROW_H = 9, 34
local mrows = {}
for i = 1, MROWS do
    local r = CreateFrame("Button", nil, panel)
    r:SetSize(270, MROW_H)
    r:SetPoint("TOPLEFT", 10, -30 - (i - 1) * MROW_H)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(24, 24)
    r.icon:SetPoint("LEFT", 0, 0)
    r.count = Text(r, "GameFontHighlight", "RIGHT")
    r.count:SetPoint("TOPRIGHT", 0, -3)
    r.name = Text(r, "GameFontHighlight")
    r.name:SetPoint("TOPLEFT", 31, -3)
    r.name:SetPoint("RIGHT", r.count, "LEFT", -6, 0)
    r.sub = Text(r)
    r.sub:SetPoint("BOTTOMLEFT", 31, 3)
    r.sub:SetPoint("RIGHT", -18, 0)
    r.way = r:CreateTexture(nil, "ARTWORK") -- where a click leads (25 Dec 2026)
    r.way:SetSize(13, 13)
    r.way:SetPoint("BOTTOMRIGHT", 0, 2)
    r.way:Hide()
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r:SetScript("OnEnter", function(self)
        local m = self.m
        if not m then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if GameTooltip.SetItemByID then GameTooltip:SetItemByID(m.id) else GameTooltip:SetText(ItemName(m.id), 1, 1, 1) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddDoubleLine(TX("Needed", "Gebraucht"), m.need, 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine(TX("Your bags", "Deine Taschen"), m.bags, 0.8, 0.8, 0.8, 1, 1, 1)
        if m.bank > 0 then GameTooltip:AddDoubleLine(TX("Your bank", "Deine Bank"), m.bank, 0.8, 0.8, 0.8, 1, 1, 1) end
        for _, o in ipairs(m.others) do GameTooltip:AddDoubleLine(o[1], o[2], 0.49, 0.75, 1, 1, 1, 1) end
        if ns.Hunt and self.goes then GameTooltip:AddLine(ns.Hunt.WayText(self.goes), 0.5, 0.75, 1, true) end
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnClick", function(self)
        if not self.m then return end
        -- what a vendor sells leads to the vendor, also with the auction house open
        if self.goes ~= "vendor" and ns.AHOpen and ns.AHOpen() and ns.AHSearch then ns.AHSearch(self.m.id)
        elseif ns.Hunt then ns.Hunt.Click(self.m.id, self.m.vendor and "vendor" or nil) end
    end)
    mrows[i] = r
end
local mMore = Text(panel, "GameFontDisableSmall")
mMore:SetPoint("BOTTOMLEFT", 12, 82)
local cost1, cost1r = Text(panel), Text(panel, nil, "RIGHT")
cost1:SetPoint("BOTTOMLEFT", 12, 62); cost1r:SetPoint("BOTTOMRIGHT", -12, 62)
local cost2, cost2r = Text(panel), Text(panel, nil, "RIGHT")
cost2:SetPoint("BOTTOMLEFT", 12, 44); cost2r:SetPoint("BOTTOMRIGHT", -12, 44)
local listBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
listBtn:SetSize(266, 24)
listBtn:SetPoint("BOTTOM", 0, 10)

listBox:SetScript("OnMouseWheel", function(_, d) offS = offS - d; Refresh() end)
panel:SetScript("OnMouseWheel", function(_, d) offM = offM - d; Refresh() end)

local function FillMats()
    mHead:SetText(TX("Shopping list up to %d", "Einkaufsliste bis %d"):format(goal))
    offM = math.max(0, math.min(offM, #mats - MROWS))
    for i, r in ipairs(mrows) do
        local m = mats[i + offM]
        r.m = m
        r:SetShown(m ~= nil)
        if m then
            r.icon:SetTexture(ItemIcon(m.id))
            r.name:SetText(ItemName(m.id))
            if ns.Hunt then
                r.goes = ns.Hunt.Way(m.id, m.vendor and "vendor" or nil)
                ns.Hunt.WayIcon(r.way, r.goes)
            end
            local own = m.bags + m.bank
            r.count:SetText((own >= m.need and GREEN or m.sum >= m.need and BLUE or ORANGE) .. m.sum .. " / " .. m.need .. "|r")
            local t = {}
            if #m.others > 0 or m.bank > 0 then
                if m.bags > 0 then t[1] = TX("you ", "du ") .. m.bags end
                if m.bank > 0 then t[#t + 1] = TX("bank ", "Bank ") .. m.bank end
                for _, o in ipairs(m.others) do t[#t + 1] = BLUE .. o[1] .. " " .. o[2] .. "|r" end
            end
            r.sub:SetText(#t > 0 and table.concat(t, ", ") or m.vendor and not DISENCHANT[m.id] and TX("Vendor", "Händler")
                or CLOTH[m.id] and TX("Loot, auction house", "Beute, Auktionshaus")
                or Smelted(m.id) and TX("Smelt, auction house", "Verhütten, Auktionshaus")
                or LEATHER[m.id] and TX("Skin, auction house", "Kürschnern, Auktionshaus")
                or DISENCHANT[m.id] and TX("Disenchant, auction house", "Entzaubern, Auktionshaus")
                or KEY == "cooking" and TX("Loot, fishing, auction house", "Beute, Angeln, Auktionshaus") or TX("Gather, auction house", "Sammeln, Auktionshaus"))
            r.sub:SetTextColor(0.73, 0.68, 0.58)
        end
    end
    local left = #mats - MROWS
    mMore:SetText(left > 0 and TX("Mouse wheel: %d more", "Mausrad: %d weitere"):format(left) or "")
    local sum, guess = 0, false
    for _, m in ipairs(mats) do
        local miss = m.need - m.sum
        if miss > 0 then
            local p, g = Price(m.id)
            sum, guess = sum + p * miss, guess or g
        end
    end
    cost1:SetText(TX("Still to buy, about", "Noch zu kaufen, etwa") .. (guess and " *" or ""))
    cost1r:SetText(sum > 0 and FK().Money(math.floor(sum)) or GREEN .. TX("nothing", "nichts") .. "|r")
    cost2:SetText(TX("Trainers and recipes", "Lehrer und Rezepte"))
    cost2r:SetText(learnCost > 0 and FK().Money(learnCost) or TX("nothing", "nichts"))
    panel.guess = guess
end

------------------------------------------------------------
-- the gathering list: what comes out at the end (cloth, grinding stones and so on are worked out there)
------------------------------------------------------------
local function FindKnown(o)
    for _, r in ipairs(FK().KnownList(KEY)) do if r.recipeID == o.id then return r end end
    return { recipeID = o.id, name = RecipeName(o) }
end
local function Pins()
    local t = Mine(FK().Char())
    t.pins = t.pins or {}
    return t.pins
end
local function Finals()
    local t = {}
    for _, st in ipairs(steps) do
        if st.kind == "make" and not st.batch then
            t[st.o.id] = t[st.o.id] or { o = st.o, n = 0 }
            t[st.o.id].n = t[st.o.id].n + st.n
        end
    end
    return t
end
local function SetPin(o, n)
    local r = FindKnown(o)
    if o.known then ns.Gather.Add(KEY, r)
    elseif not ns.Gather.IsLearn(o.id) then ns.Gather.ToggleLearn(KEY, o.id, r.name) end
    ns.Gather.SetAmount(KEY, r, n)
    Pins()[o.id] = r.name
end
local function DropPins(keep)
    local pins = Pins()
    for id, name in pairs(pins) do
        if not (keep and keep[id]) then
            pins[id] = nil
            ns.Gather.Remove(KEY, { r = { recipeID = id, name = name } })
        end
    end
end
-- the plan changed: amounts follow, what is through goes off the list
local function SyncPins()
    local pins = Pins()
    if not next(pins) or not ns.Gather then return end
    local want = Finals()
    DropPins(want)
    for id in pairs(pins) do
        local r = FindKnown(want[id].o)
        local n = math.min(200, want[id].n)
        if ns.Gather.GetAmount(KEY, r) ~= n then ns.Gather.SetAmount(KEY, r, n) end
    end
end
listBtn:SetScript("OnClick", function()
    if not ns.Gather then return end
    if next(Pins()) then
        DropPins()
        FK().Print(TX("The training is off the gathering list.", "Die Ausbildung ist nicht mehr auf der Sammelliste."))
    elseif not FK().Char().profs[KEY] then
        FK().Print(TX("Learn %s first, then it can go on the gathering list.", "Lerne erst %s, dann kann es auf die Sammelliste."):format(ProfName(KEY)))
    else
        for _, x in pairs(Finals()) do SetPin(x.o, x.n) end
        ns.Gather.Toggle(true)
        FK().Print(TX("The training is on the gathering list.", "Die Ausbildung ist auf der Sammelliste."))
    end
    Refresh()
end)
Tip(listBtn, TX("Gathering list", "Sammelliste"), TX("Puts everything you will make on the gathering list with its materials. The amounts follow while you train. Click again: off the list.",
    "Setzt alles, was du herstellen wirst, mit den Materialien auf die Sammelliste. Die Mengen gehen beim Skillen mit. Noch ein Klick: wieder herunter."))

------------------------------------------------------------
-- next step at the bottom
------------------------------------------------------------
local nextText = Text(f, "GameFontNormal")
nextText:SetPoint("BOTTOMLEFT", 24, 30)
nextText:SetPoint("RIGHT", -260, 0)
local goBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
goBtn:SetSize(224, 32)
goBtn:SetPoint("BOTTOMRIGHT", -22, 22)
goBtn:SetScript("OnClick", function() if steps[1] then Go(steps[1]) end end)
goBtn:SetScript("OnEnter", function(self) CoverFor(self, steps[1]) end)
local note = Text(f, "GameFontDisableSmall")
note:SetPoint("BOTTOMLEFT", 24, 50)
note:SetText(TX("Average numbers. Plan about a tenth more, skill points are often a matter of luck.",
    "Durchschnittswerte. Plane etwa ein Zehntel mehr ein, Skillpunkte sind oft Glückssache."))

local function FillNext(rank)
    local st = steps[1]
    goBtn:SetShown(st ~= nil and st.kind ~= "level" and st.kind ~= "gap" and not (st.kind == "prof" and #BusyProfs() >= 2))
    if not st then
        nextText:SetText(GREEN .. TX("Goal reached: %d.", "Ziel erreicht: %d."):format(rank) .. "|r")
        return
    end
    local head = TX("Next: ", "Nächster Schritt: ")
    if st.kind == "make" then
        nextText:SetText(head .. "|cffffffff" .. st.n .. " x " .. RecipeName(st.o) .. "|r")
        goBtn:SetText(TX("Open recipe", "Rezept öffnen"))
    elseif st.kind == "prof" and #BusyProfs() >= 2 then
        nextText:SetText(head .. "|cffff9a5a" .. TX("unlearn a main profession, then learn %s", "einen Hauptberuf verlernen, dann %s lernen"):format(ProfName(KEY)) .. "|r")
    elseif st.kind == "level" then
        nextText:SetText(head .. "|cffff9a5a" .. TX("reach level %d", "Stufe %d erreichen"):format(st.level) .. "|r")
    elseif st.kind == "gap" then
        nextText:SetText("|cffff9a5a" .. TX("No recipe from here", "Ab hier kein Rezept") .. "|r")
    else
        nextText:SetText(head .. BLUE .. TX("learn ", "") .. (st.kind == "learn" and RecipeName(st.o) or st.kind == "rank" and RankName(st.rank) or ProfName(KEY)) .. TX("", " lernen") .. "|r")
        local _, name = StepWay(st)
        goBtn:SetText(name and TX("Arrow to %s", "Richtungspfeil zu %s"):format(name) or TX("Arrow", "Richtungspfeil"))
    end
end

------------------------------------------------------------
-- build
------------------------------------------------------------
-- goal, steps and shopping list for the skill of right now (also at a vendor, with the window closed)
local function Compute(c)
    local pr = c.profs[KEY]
    local rank, cap = pr and pr.rank or 0, pr and pr.max or 0
    -- goal: chosen, else the end of the rank; reached ones go on by themselves
    goal = Mine(c).goal or 0
    if goal <= rank then
        goal = 300
        for _, g in ipairs({ 225, 150, 75 }) do if g > rank then goal = g end end
    end
    local useful = S().trMode ~= "cheap"
    local list
    if rank >= 300 then
        steps, list, learnCost = {}, {}, 0
    else
        steps, list, learnCost = TR.Plan({ key = KEY, has = pr ~= nil, rank = rank, cap = cap, level = UnitLevel("player") or 1,
            goal = goal, useful = useful, have = function(id) return math.max(Count(id), Count(id, true)) end })
    end
    mats = {}
    for _, m in ipairs(list) do
        m.bags, m.bank, m.others, m.sum = Stock(m.id)
        m.vendor = ns.VENDOR and ns.VENDOR[m.id] and true or FK().VendorPrice(m.id) ~= nil
        m.miss = m.need - m.sum
        mats[#mats + 1] = m
    end
    table.sort(mats, function(a, b)
        local ca = Main(a.id) and 1 or a.vendor and 3 or 2
        local cb = Main(b.id) and 1 or b.vendor and 3 or 2
        if ca ~= cb then return ca < cb end
        if a.need ~= b.need then return a.need > b.need end
        return a.id < b.id
    end)
end

Refresh = function()
    if not f:IsShown() then return end
    local c = FK() and FK().Char()
    if not (c and c.profs and ns.RecipeData.profs[KEY]) then return end
    local pr = c.profs[KEY]
    local rank, cap = pr and pr.rank or 0, pr and pr.max or 0
    Compute(c)
    Mine(c).on = true -- used here: vendors offer to sell what is missing
    local useful = S().trMode ~= "cheap"
    for _, b in ipairs(goals) do Chosen(b, b.goal == goal); b:SetAlpha(b.goal <= rank and 0.4 or 1); b:EnableMouse(b.goal > rank) end
    for _, b in ipairs(modes) do Chosen(b, (b.mode == "useful") == useful) end
    for _, b in ipairs(picks) do
        local has, on = c.profs[b.key] ~= nil, b.key == KEY
        b.icon:SetTexture(FK().ProfIcon(b.key) or "Interface\\Icons\\INV_Misc_QuestionMark")
        b.icon:SetDesaturated(not has and not on)
        b.icon:SetAlpha(on and 1 or has and 0.8 or 0.45)
        b.edge:SetShown(on)
    end
    pIcon:SetTexture(FK().ProfIcon(KEY) or "Interface\\Icons\\INV_Misc_QuestionMark")
    pName:SetText(ProfName(KEY))
    pRank:SetText(pr and (rank .. " / " .. cap) or GREY .. TX("not learned", "noch nicht gelernt") .. "|r")
    bar:SetWidth(math.max(1, 312 * math.min(1, rank / goal)))

    -- the last two things that are done, grey on top
    local show, log = {}, pr and Mine(c).log or {}
    for i = math.max(1, #log - 1), #log do
        if log[i] and log[i].to <= rank then show[#show + 1] = { kind = "done", id = log[i].id, from = log[i].from, to = log[i].to } end
    end
    local first = #show + 1
    for _, st in ipairs(steps) do show[#show + 1] = st end
    offS = math.max(0, math.min(offS, #show - ROWS))
    for i, r in ipairs(rows) do
        local st = show[i + offS]
        if st then FillRow(r, st, i + offS == first) else r.st = nil; r:Hide() end
    end
    more:SetText(#show > ROWS and TX("Mouse wheel: %d more steps", "Mausrad: %d weitere Schritte"):format(#show - ROWS) or "")
    FillMats()
    SyncPins()
    listBtn:SetText(next(Pins()) and TX("Off the gathering list", "Von der Sammelliste") or TX("On the gathering list", "Auf die Sammelliste"))
    FillNext(rank)
end
TR.Refresh = function() Refresh() end
-- 25 Dec 2026, for "Where do I find it?" (Hunt.lua): what the way to the goal still misses, { [item] = number }
local missing = {}
function TR.Missing(key)
    local c = FK().Char()
    local pr = c and c.profs and c.profs[key]
    if not pr or not TR.Has(key) or (pr.rank or 0) >= 300 then return {} end
    local to = Mine(c, key).goal or 0
    if to <= pr.rank then
        to = 300
        for _, g in ipairs({ 225, 150, 75 }) do if g > pr.rank then to = g end end
    end
    local m = missing[key]
    if not m or m.rank ~= pr.rank or m.to ~= to or GetTime() - m.t > 120 then
        local ok, _, list = pcall(TR.Plan, { key = key, has = true, rank = pr.rank, cap = pr.max or 0, level = UnitLevel("player") or 1,
            goal = to, useful = S().trMode ~= "cheap", have = function(id) return math.max(Count(id), Count(id, true)) end })
        m = { rank = pr.rank, to = to, t = GetTime(), list = ok and list or {} }
        missing[key] = m
    end
    local out = {}
    for _, x in ipairs(m.list) do
        local n = x.need - math.max(Count(x.id), Count(x.id, true))
        if n > 0 then out[x.id] = n end
    end
    return out
end

local soon
local function Soon()
    if soon or not f:IsShown() then return end
    soon = C_Timer.NewTimer(0.6, function() soon = nil; Refresh() end)
end

f:SetScript("OnShow", function()
    f:Raise()
    offS, offM = 0, 0
    SaveMats()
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
        local pos = S().trPos
        if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER") end
    end
    Refresh()
end)
f:SetScript("OnHide", function()
    if ns.ProfSwitch then ns.ProfSwitch.Uncover() end
end)

-- without a choice: what Blizzard's window shows, else the last one, else the first this character has
local function Pick()
    local c, open, last = FK().Char(), FK().OpenProfKey(), S().trProf
    local profs = c and c.profs or {}
    if open and TR.Has(open) and profs[open] then return open end
    if last and TR.Has(last) and profs[last] then return last end
    for _, key in ipairs(KEYS) do if profs[key] and TR.Has(key) then return key end end
    return TR.Has(last or "") and last or "tailoring"
end
local function Use(key)
    if key ~= KEY then offS, offM = 0, 0 end
    KEY = key
    S().trProf = key
end
function TR.Open(key)
    Use(TR.Has(key or "") and key or Pick())
    if f:IsShown() then f:Raise(); Refresh() else f:Show() end
end
-- the same button again closes it; another profession only switches
function TR.Toggle(key)
    if not TR.Has(key or "") then key = nil end
    if f:IsShown() and (not key or key == KEY) then f:Hide() else TR.Open(key) end
end
-- another profession was chosen in Blizzard's window (Workbench.lua)
function TR.Follow(key)
    local c = FK().Char()
    if f:IsShown() and key ~= KEY and TR.Has(key) and c and c.profs and c.profs[key] then Use(key); Refresh() end
end

------------------------------------------------------------
-- At a vendor (24 Dec 2026, Andreas: 80 thread meant typing 20 four times): one button buys
-- everything this vendor sells that the shopping list still misses.
------------------------------------------------------------
local buyBtn, buying
local function MerchantItem(i)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local ok, x = pcall(C_MerchantFrame.GetItemInfo, i)
        if ok and x then return x.price, x.stackCount, x.numAvailable, x.hasExtendedCost end
    end
    if GetMerchantItemInfo then
        local _, _, price, stack, avail, _, _, ext = GetMerchantItemInfo(i)
        return price, stack, avail, ext
    end
end
local function MerchantID(i)
    local link = GetMerchantItemLink and GetMerchantItemLink(i)
    return link and FK().LinkID(link)
end
-- what to buy here: { { i, id, n, price }, ... }, the price of all, for what ("Alchemy up to 150")
local function Offers()
    local c = FK() and FK().Char()
    local want, out, sum, forWhat = {}, {}, 0, {}
    if not (c and c.profs) then return out, 0, forWhat end
    -- every profession of this character that uses the training; what two of them need counts twice, what
    -- is in the bags only once
    local shown, need, got = KEY, {}, {}
    for _, key in ipairs(KEYS) do
        if c.profs[key] and TR.Has(key) and Mine(c, key).on then
            KEY = key
            Compute(c)
            if #steps > 0 then forWhat[#forWhat + 1] = ProfName(key) .. TX(" up to ", " bis ") .. goal end
            for _, m in ipairs(mats) do need[m.id], got[m.id] = (need[m.id] or 0) + m.need, m.sum end
        end
    end
    KEY = shown
    if f:IsShown() then Compute(c) end -- the open window goes on with its own numbers
    for id, n in pairs(need) do if n > got[id] then want[id] = n - got[id] end end
    for i = 1, GetMerchantNumItems and GetMerchantNumItems() or 0 do
        local id = MerchantID(i)
        local n = id and want[id]
        if n then
            local price, stack, avail, ext = MerchantItem(i)
            stack = math.max(1, stack or 1)
            n = math.ceil(n / stack) * stack
            if avail and avail >= 0 then n = math.min(n, avail * stack) end
            if price and price > 0 and not ext and n > 0 then
                want[id] = nil
                out[#out + 1] = { i = i, id = id, n = n, stack = stack, price = price * n / stack }
                sum = sum + price * n / stack
            end
        end
    end
    return out, math.ceil(sum), forWhat
end
local function FreeSlots()
    local n = 0
    local fn = C_Container and C_Container.GetContainerNumFreeSlots or GetContainerNumFreeSlots
    for bag = 0, 4 do
        local free, kind = fn(bag)
        if (kind or 0) == 0 then n = n + (free or 0) end
    end
    return n
end
local function UpdateBuy()
    local MF = _G.MerchantFrame
    if not (MF and MF:IsShown()) then return end
    if buying then return end
    local list, sum, forWhat = Offers()
    if #list == 0 then if buyBtn then buyBtn:Hide() end return end
    if not buyBtn then
        buyBtn = CreateFrame("Button", nil, MF, "UIPanelButtonTemplate")
        buyBtn:SetSize(300, 26)
        buyBtn:SetPoint("BOTTOM", MF, "TOP", 0, 4)
        buyBtn:SetScript("OnLeave", GameTooltip_Hide)
        buyBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(TX("Fieldkit: Training", "Fieldkit: Ausbildung"), 1, 0.82, 0)
            GameTooltip:AddLine(TX("Buys what is still missing for the training (%s):", "Kauft, was für die Ausbildung noch fehlt (%s):"):format(table.concat(self.forWhat or {}, ", ")), 1, 1, 1, true)
            for _, b in ipairs(self.list or {}) do
                GameTooltip:AddDoubleLine(b.n .. " x " .. ItemName(b.id), FK().Money(math.ceil(b.price)), 1, 1, 1, 1, 0.82, 0)
            end
            GameTooltip:Show()
        end)
        buyBtn:SetScript("OnClick", function(self)
            -- count again: something may have changed since the button was drawn
            local now, cost = Offers()
            if #now == 0 then self:Hide() return end
            if GetMoney() < cost then
                FK().Print(TX("Not enough money: that costs %s.", "Nicht genug Geld: Das kostet %s."):format(FK().Money(cost)))
                return
            end
            local room = 0
            for _, b in ipairs(now) do
                local size = C_Item and C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(b.id) or 20
                local bags = Count(b.id)
                local fits = bags > 0 and (size - bags % size) % size or 0
                room = room + math.ceil(math.max(0, b.n - fits) / math.max(1, size))
            end
            if room > FreeSlots() then
                FK().Print(TX("Not enough room: you need %d free bag slots.", "Zu wenig Platz: Du brauchst %d freie Taschenplätze."):format(room))
                return
            end
            local queue = {}
            for _, b in ipairs(now) do
                local most = GetMerchantItemMaxStack and GetMerchantItemMaxStack(b.i) or 20
                most = math.max(b.stack, most - most % b.stack)
                local left = b.n
                while left > 0 do
                    local n = math.min(left, most)
                    queue[#queue + 1] = { i = b.i, id = b.id, n = n }
                    left = left - n
                end
            end
            buying = true
            self:SetText(TX("Buying ...", "Kaufe ein ..."))
            self:Disable()
            local function Done(text)
                -- the last pieces need a moment to arrive in the bags
                C_Timer.After(1, function()
                    buying = nil
                    self:Enable()
                    if text then FK().Print(text) end
                    UpdateBuy()
                    Refresh()
                end)
            end
            local function Next()
                local b = table.remove(queue, 1)
                if not b then return Done(TX("Everything bought that this vendor has for the training.", "Alles eingekauft, was dieser Händler für die Ausbildung hat.")) end
                -- the vendor closed or shows something else: stop
                if not (MF:IsShown() and MerchantID(b.i) == b.id) then
                    return Done(TX("Buying stopped.", "Einkauf abgebrochen."))
                end
                BuyMerchantItem(b.i, b.n)
                C_Timer.After(0.3, Next)
            end
            Next()
        end)
    end
    buyBtn.list, buyBtn.forWhat = list, forWhat
    buyBtn:SetText(TX("Buy for the training: ", "Für die Ausbildung kaufen: ") .. FK().Money(sum))
    buyBtn:Show()
end

------------------------------------------------------------
-- events, /fk ausbildung
------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_LEVEL_UP", "SPELLS_CHANGED", "BANKFRAME_CLOSED",
    "NEW_RECIPE_LEARNED", "TRADE_SKILL_LIST_UPDATE", "GET_ITEM_INFO_RECEIVED", "UNIT_SPELLCAST_SUCCEEDED", "MERCHANT_SHOW", "MERCHANT_UPDATE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
local saving, looking = false, false
ev:SetScript("OnEvent", function(_, event, unit, _, spell)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if issecretvalue and (issecretvalue(unit) or issecretvalue(spell)) then return end
        if unit == "player" and spell then
            for _, key in ipairs(KEYS) do
                local all = ns.RecipeData.profs[key]
                if all and all[spell] then lastCast[key] = spell end
            end
        end
        return
    end
    if event == "SKILL_LINES_CHANGED" or event == "PLAYER_LOGIN" then C_Timer.After(0.4, LogSkill) end
    if (event == "BAG_UPDATE_DELAYED" or event == "PLAYER_LOGIN" or event == "BANKFRAME_CLOSED") and not saving then
        saving = true
        C_Timer.After(event == "PLAYER_LOGIN" and 6 or 3, function() saving = false; SaveMats() end)
    end
    local MF = _G.MerchantFrame
    if (event == "MERCHANT_SHOW" or (MF and MF:IsShown() and (event == "MERCHANT_UPDATE" or event == "BAG_UPDATE_DELAYED"))) and not looking then
        looking = true
        C_Timer.After(0.4, function() looking = false; UpdateBuy() end)
    end
    Soon()
end)

-- /fk training alchemy: that profession
local function Command(rest)
    rest = rest and rest:match("^%s*(.-)%s*$") or ""
    local found
    for _, key in ipairs(KEYS) do
        local p = D.PROFS[key]
        for _, n in ipairs({ key, p.names[1]:lower(), p.names[2]:lower() }) do
            if rest ~= "" and n:sub(1, #rest) == rest then found = key end
        end
    end
    TR.Toggle(found)
end
ns.Cmd["ausbildung"] = Command
ns.Cmd["training"] = Command
