-- Fieldkit [Forever] - gathering list (0.4.0)
-- A small window that stays on screen: one block per profession with the target
-- recipe(s) and the materials still missing, split into gather / vendor / make / AH.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data
local L = ns.L
local C -- ns.Core, set at login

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


local G = {}
ns.Gather = G

local function GetInfo(item)
    if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(item) end
    return GetItemInfo(item)
end

local function Settings() return C.DB().settings end
local function Data() return C.Char().gather end

-- count in bags, or in bags and bank when switched on
local function Count(id)
    local bank = Settings().bank
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id, bank) or 0 end
    return GetItemCount and GetItemCount(id, bank) or 0
end

local function ProfName(key)
    local pr = C.Char().profs[key]
    if pr and pr.name then return pr.name end
    local p = D.PROFS[key]
    return p and p.names[GetLocale() == "deDE" and 2 or 1] or key
end

local function Money(c)
    if not c or c <= 0 then return "" end
    if GetCoinTextureString then return GetCoinTextureString(math.floor(c + 0.5)) end
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, math.floor(c) % 100
    local t = {}
    if g > 0 then t[#t + 1] = g .. "g" end
    if s > 0 then t[#t + 1] = s .. "s" end
    if k > 0 then t[#t + 1] = k .. "c" end
    return table.concat(t, " ")
end

------------------------------------------------------------
-- Which recipes go on the list
------------------------------------------------------------
-- 23 Dec 2026: by recipe ID; the name changes with the client language, then the amount was lost.
-- What was saved under the name moves over the first time the recipe is asked for.
local function RecipeKey(key, r)
    if not r.recipeID then return key .. "|" .. (r.name or "") end
    local new, d = key .. "|" .. r.recipeID, Data()
    if r.name then
        local old = key .. "|" .. r.name
        for _, t in ipairs({ d.amount, d.skip or false }) do
            if t and t[old] ~= nil then
                if t[new] == nil then t[new] = t[old] end
                t[old] = nil
            end
        end
    end
    return new
end

-- How many to plan for: gear 1, everything else a stack (settings), or what the
-- player set with the mouse wheel.
local function Amount(key, r, kind)
    local set = Data().amount[RecipeKey(key, r)]
    if set then return set end
    local classID = r.link and select(12, GetInfo(r.link))
    if classID == 2 or classID == 4 then return 1 end
    return Settings().stack or 10
end

-- amount for the recipe page (11 Dec 2026): read and set from outside (Core.lua)
function G.GetAmount(key, r) return Amount(key, r) end
function G.SetAmount(key, r, n)
    Data().amount[RecipeKey(key, r)] = math.max(1, math.min(200, n))
    G.Refresh()
end

local function HasReagents(r)
    return r.reagents and #r.reagents > 0
end

-- Recipes ticked with the Blizzard "track recipe" box (shown under the quests):
-- these are what the player wants to gather for. Returns key -> { recipe, ... }
local fromGame = {} -- recipes read straight from the game, by recipe ID
local function TrackedByProf()
    local T = C_TradeSkillUI
    local ids = {}
    -- recipes still to learn (23 Dec 2026, Upgrades.lua): kept by Fieldkit, id -> profession
    local learn = Data().learn or {}
    for id in pairs(learn) do ids[id] = true end
    if T and T.GetRecipesTracked then
        for _, recraft in ipairs({ false, true }) do
            local ok, list = pcall(T.GetRecipesTracked, recraft)
            if ok and type(list) == "table" then
                for _, id in ipairs(list) do ids[id] = true end
            end
        end
    end
    local out = {}
    if not next(ids) then return out end
    for key, rec in pairs(C.Char().recipes) do
        for _, r in ipairs(rec.list or {}) do
            if r.recipeID and ids[r.recipeID] then
                ids[r.recipeID] = nil
                out[key] = out[key] or {}
                table.insert(out[key], r)
            end
        end
    end
    -- tracked, but not seen in a scan yet: ask the game directly
    for id in pairs(ids) do
        local e = learn[id] and ns.RecipeData and ns.RecipeData.profs[learn[id]]
        e = e and e[id]
        if e and not fromGame[id] then
            local r = { name = ns.FK.SpellName(id) or e[1], kind = "optimal", avail = 0, link = "item:" .. e[2], recipeID = id, reagents = {} }
            for i = 1, #(e[11] or {}), 2 do r.reagents[#r.reagents + 1] = { ids = { e[11][i] }, need = e[11][i + 1] } end
            fromGame[id] = { key = learn[id], r = r }
        end
        if not fromGame[id] then
            local key, r = C.RecipeFromID(id)
            if key then fromGame[id] = { key = key, r = r } end
        end
        local g = fromGame[id]
        if g then
            out[g.key] = out[g.key] or {}
            table.insert(out[g.key], g.r)
        end
    end
    return out
end

-- targets: { { r, amount, kind = "track" | "pin" } } plus a suggestion when the
-- player chose nothing for this profession: { r, kind = "auto" | "skill" }
local function Targets(key, tracked)
    local out, seen = {}, {}
    for _, r in ipairs(tracked[key] or {}) do
        if HasReagents(r) and not seen[r.name] then
            seen[r.name] = true
            out[#out + 1] = { r = r, kind = "track" }
        end
    end
    local pins = Data().pins[key]
    local rec = C.Char().recipes[key]
    if pins and rec then
        for _, r in ipairs(rec.list or {}) do
            if pins[r.name] and HasReagents(r) and not seen[r.name] then
                seen[r.name] = true
                out[#out + 1] = { r = r, kind = "pin" }
            end
        end
    end
    for _, t in ipairs(out) do
        t.amount = Amount(key, t.r, t.kind)
        t.canMake = C.Craftable(t.r) -- what the bags make right now
    end
    if #out > 0 or not Settings().suggest then return out end
    local list = C.RatedList(key)
    if not list then return out end
    local suggestion
    do
        -- best gear upgrade first, then the best consumable, then anything else that helps
        local bestGear, bestCons, other
        for _, x in ipairs(list) do
            if x.rate.state == "up" and HasReagents(x.r) and x.r.link then
                if x.rate.gain then
                    if not bestGear or x.rate.gain > bestGear.rate.gain then bestGear = x end
                elseif x.cons then
                    if not bestCons or x.cons.score > bestCons.cons.score then bestCons = x end
                elseif not other then
                    other = x
                end
            end
        end
        local pick = bestGear or bestCons or other
        if pick then
            suggestion = { r = pick.r, kind = "auto" }
        else
            -- nothing makes the character stronger: a recipe that still gives skill points
            local skill
            for _, x in ipairs(list) do
                local o = D.DIFF_ORDER[x.r.kind] or 9
                if o <= 2 and HasReagents(x.r) then
                    if not skill or o < skill.o or (o == skill.o and x.r.name < skill.x.r.name) then
                        skill = { x = x, o = o }
                    end
                end
            end
            if skill then suggestion = { r = skill.x.r, kind = "skill" } end
        end
    end
    return out, suggestion
end

------------------------------------------------------------
-- Deleting from the list (15 Dec 2026, Andreas): one material, everything of one character, all.
-- gather.skip[source][item] = true: this source no longer asks for the item. A source is a recipe
-- on the list ("profession|name") or an item you make yourself ("via:<item>"). So a recipe added
-- later still brings its own materials.
-- gather.clear = { all = true } or { mats = {} }: deleted from another character's list while it
-- was offline; done as soon as that character logs in.
------------------------------------------------------------
local function ViaKey(into) return "via:" .. into end
local sources = {}   -- item -> { [source] = true }, from the last Build
local mineTargets = {} -- this character's recipes on the list, from the last Build
local settled = false -- some seconds after login: the game's tracked recipes are there
local function Skipped(source, id)
    local s = Data().skip
    return s and s[source] and s[source][id] or false
end
local function ForgetSkip(key, r)
    local s = Data().skip
    if s then s[RecipeKey(key, r)] = nil end
end

-- Put a recipe on the list: tick the Blizzard "track recipe" box if the game
-- has it, otherwise pin it in Fieldkit
function G.Add(key, r)
    ForgetSkip(key, r)
    local T = C_TradeSkillUI
    if r.recipeID and T and T.SetRecipeTracked and TrackRecipe(r.recipeID, true) then
        C_Timer.After(0.2, G.Refresh)
        return
    end
    local pins = Data().pins
    pins[key] = pins[key] or {}
    pins[key][r.name] = true
    G.Refresh()
end

-- Take a recipe off the list again
function G.Remove(key, t)
    ForgetSkip(key, t.r)
    if t.r.recipeID and Data().learn then Data().learn[t.r.recipeID] = nil end
    local T = C_TradeSkillUI
    if t.r.recipeID and T and T.SetRecipeTracked then
        TrackRecipe(t.r.recipeID, false)
    end
    local pins = Data().pins
    if pins[key] then
        pins[key][t.r.name] = nil
        if not next(pins[key]) then pins[key] = nil end
    end
    C_Timer.After(0.2, function()
        G.Refresh()
        if C and C.RefreshMain then C.RefreshMain() end
    end)
end

-- Professions that can be on the list: crafting professions this character has
function G.ProfKeys()
    local keys = {}
    local char = C and C.Char()
    if not char then return keys end
    for _, key in ipairs(D.ORDER) do
        local p = D.PROFS[key]
        -- 8 Dec 2026: gathering professions too, once they know a recipe (Forever's camping recipes)
        local rec = char.recipes[key]
        if (p.opener and (char.profs[key] or rec)) or (char.profs[key] and rec and rec.list and #rec.list > 0) then
            keys[#keys + 1] = key
        end
    end
    return keys
end

------------------------------------------------------------
-- Materials
------------------------------------------------------------
-- item ID -> known recipe that makes it (for "make intermediate items")
local function Producers()
    local map = {}
    for key, rec in pairs(C.Char().recipes) do
        for _, r in ipairs(rec.list or {}) do
            local id = C.LinkID(r.link)
            if id and HasReagents(r) and not map[id] then map[id] = { key = key, r = r } end
        end
    end
    return map
end

local SOURCE_ORDER = { gather = 1, vendor = 2, make = 3, ah = 4 }
local GATHER_KEYS = { "herbalism", "skinning", "mining", "fishing" }
G.GATHER_KEYS = GATHER_KEYS

-- Where does a material come from, and a short hint for the line
local function Source(id, producer)
    if producer then
        -- 11 Dec 2026 (Andreas): green "<profession> ok" like gathering (you know the recipe)
        return "make", L.SKILL_OK:format(ProfName(producer.key))
    end
    local g = ns.GATHER[id]
    if g then
        local pr = C.Char().profs[g[1]]
        local pname = ProfName(g[1])
        if pr and pr.rank >= g[2] then
            return "gather", L.SKILL_OK:format(pname), g
        elseif pr then
            return "ah", L.SKILL_LOW:format(pname, pr.rank, g[2]), g
        end
        return "ah", L.NO_SKILL:format(pname), g
    end
    local seen = ns.DB.VendorPrices()
    if ns.VENDOR[id] or (seen and seen[id]) then
        return "vendor", seen and seen[id] and Money(seen[id]) or ""
    end
    return "ah", ""
end
G.Source = Source -- used by the Gold tab (Core.lua)

local lastNeeds = {} -- item ID -> { need, have } for the item tooltip

-- Materials as a tree (11 Dec 2026, Andreas): what a recipe needs first, and under it, indented,
-- what that material can be made from ("or ..."). Sets m.depth; byShare: what you can send first.
function G.Tree(list, byShare)
    local byId, kids, roots = {}, {}, {}
    for _, m in ipairs(list) do byId[m.id] = m end
    for _, m in ipairs(list) do
        if m.parent and byId[m.parent] and m.parent ~= m.id then
            kids[m.parent] = kids[m.parent] or {}
            table.insert(kids[m.parent], m)
        else
            roots[#roots + 1] = m
        end
    end
    local function Less(a, b)
        if byShare and ((a.mine or 0) > 0) ~= ((b.mine or 0) > 0) then return (a.mine or 0) > 0 end
        local sa, sb = SOURCE_ORDER[a.source or ""] or 9, SOURCE_ORDER[b.source or ""] or 9
        if sa ~= sb then return sa < sb end
        local na, nb = GetInfo(a.id) or "", GetInfo(b.id) or ""
        if na ~= nb then return na < nb end
        return a.id < b.id
    end
    local out, seen = {}, {}
    local function Walk(m, depth)
        if seen[m.id] or depth > 6 then return end
        seen[m.id] = true
        m.depth = depth
        out[#out + 1] = m
        local k = kids[m.id]
        if k then
            table.sort(k, Less)
            for _, c in ipairs(k) do Walk(c, depth + 1) end
        end
    end
    table.sort(roots, Less)
    for _, m in ipairs(roots) do Walk(m, 0) end
    for _, m in ipairs(list) do if not seen[m.id] then m.depth = 0; out[#out + 1] = m end end
    return out
end

-- one material off this character's list. A recipe with nothing left to gather goes too.
local function DropMat(id)
    local from = sources[id]
    if not from then return end
    local d = Data()
    d.skip = d.skip or {}
    for source in pairs(from) do
        d.skip[source] = d.skip[source] or {}
        d.skip[source][id] = true
    end
    for _, t in ipairs(mineTargets) do
        local left
        for _, rg in ipairs(t.r.reagents) do
            if not Skipped(RecipeKey(t.key, t.r), rg.ids[1]) then left = true; break end
        end
        if not left then G.Remove(t.key, t) end
    end
end
local function DropAllMine()
    for _, t in ipairs(mineTargets) do G.Remove(t.key, t) end
    Data().skip = nil
end
-- block: this character's block or the one of another character
function G.DeleteMat(block, id)
    if not block.other then
        DropMat(id)
    else
        local c = FieldkitDB.chars[block.other]
        local g = c and c.gather
        local sh = g and g.share
        if not sh then return end
        g.clear = g.clear or {}
        g.clear.mats = g.clear.mats or {}
        g.clear.mats[id] = true
        sh.mats[id] = nil
        if sh.rec then sh.rec[id] = nil end
        -- what it could be made from goes with it
        local again = true
        while again do
            again = false
            for m in pairs(sh.mats) do
                local p = sh.parent and sh.parent[m]
                if p and not sh.mats[p] then sh.mats[m] = nil; again = true end
            end
        end
        if not next(sh.mats) and not next(sh.rec or {}) then g.share = nil end
    end
    G.Refresh()
end
function G.DeleteChar(ck) -- nil: this character
    if not ck then
        DropAllMine()
    else
        local g = FieldkitDB.chars[ck] and FieldkitDB.chars[ck].gather
        if g then g.clear, g.share = { all = true }, nil end
    end
    G.Refresh()
end
function G.DeleteAll()
    DropAllMine()
    local me = C.Char()
    for _, c in pairs(FieldkitDB.chars or {}) do
        if c ~= me and not c.hidden and c.gather and c.gather.share then
            c.gather.clear, c.gather.share = { all = true }, nil
        end
    end
    G.Refresh()
end
-- after login: what another character deleted from this one's list
local function ApplyClear(last)
    local d = Data()
    local todo = d.clear
    if todo then
        if todo.all then DropAllMine()
        else for id in pairs(todo.mats or {}) do DropMat(id) end end
        if last then d.clear = nil end
    end
    if last then settled = true end
    G.Refresh()
end

-- The pattern itself (24 Dec 2026, Andreas: Haldor saw the materials for Wilhelm's boots, but not
-- the recipe he still had to buy for him). Recipes to learn that are an item: { { spell, id, name } }
local function Patterns(learn)
    local out = {}
    for spell, key in pairs(learn or {}) do
        local e = ns.RecipeData and ns.RecipeData.profs[key]
        e = e and e[spell]
        if e and e[12] and e[12] > 0 then
            out[#out + 1] = { spell = spell, id = e[12], name = ns.FK.SpellName(spell) or e[1] }
        end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end
-- "Favor" or "40 Favor" when no vendor takes gold for it
local function OtherCost(id)
    return ns.Vendors and ns.Vendors.OtherCost and ns.Vendors.OtherCost(id) or nil
end
local function KnowsRecipe(c, spell)
    for _, rec in pairs(c.recipes or {}) do
        for _, r in ipairs(rec.list or {}) do if r.recipeID == spell then return true end end
    end
end

-- blocks: { key, name, targets, lines = { {id, need, have, source, hint, for} }, done, collapsed }
local function Build()
    local data = Data()
    local stock = {}
    local function Stock(id)
        if stock[id] == nil then stock[id] = Count(id) end
        return stock[id]
    end
    local producers = Settings().resolve and Producers() or {}
    local tracked = TrackedByProf()
    local blocks = {}
    wipe(lastNeeds)
    wipe(sources)
    local live = {} -- sources that still exist

    for _, key in ipairs(G.ProfKeys()) do
        if not data.off[key] then
            local targets, suggestion = Targets(key, tracked)
            if #targets > 0 or suggestion then
                -- add up what the targets need
                local need, order, forWhat, alt = {}, {}, {}, {}
                -- via[id]: the item this material is made into (it only stands for that one, as an
                -- alternative); false when a recipe on the list needs it directly (11 Dec 2026)
                local via = {}
                local srcOf = {} -- name of a recipe on the list -> its key
                local function Add(rg, times, what, into)
                    local id = rg.ids[1]
                    local source = into and ViaKey(into) or srcOf[what]
                    if Skipped(source, id) then return end -- deleted from the list
                    sources[id] = sources[id] or {}
                    sources[id][source] = true
                    if not need[id] then order[#order + 1] = id; need[id] = 0; forWhat[id] = {} end
                    if into then
                        if via[id] == nil then via[id] = into end
                    else
                        via[id] = false
                    end
                    need[id] = need[id] + rg.need * times
                    -- per recipe: how many it needs and how often it is planned (0.4.1)
                    local fw = forWhat[id][what] or { n = 0, times = 0 }
                    fw.n = fw.n + rg.need * times
                    fw.times = fw.times + times
                    forWhat[id][what] = fw
                    alt[id] = rg.ids
                end
                for _, t in ipairs(targets) do
                    srcOf[t.r.name] = RecipeKey(key, t.r)
                    live[srcOf[t.r.name]] = true
                    for _, rg in ipairs(t.r.reagents) do Add(rg, t.amount, t.r.name) end
                end
                -- hand out what is in the bags, top to bottom; what is still missing
                -- of an item you make yourself adds its materials (two levels deep)
                local have, made = {}, {}
                local i = 1
                while i <= #order do
                    local id = order[i]
                    local h = 0
                    for _, a in ipairs(alt[id]) do
                        local s = Stock(a)
                        local take = math.min(s, need[id] - h)
                        if take > 0 then stock[a] = s - take; h = h + take end
                    end
                    have[id] = h
                    local missing = need[id] - h
                    local p = producers[id]
                    if missing > 0 and p and p.key and not made[id] and (made.depth or 0) < 12 then
                        made[id] = p
                        made.depth = (made.depth or 0) + 1
                        for _, rg in ipairs(p.r.reagents) do Add(rg, missing, p.r.name, id) end
                    end
                    i = i + 1
                end
                local lines = {}
                for _, id in ipairs(order) do
                    live[ViaKey(id)] = true
                    local n, h = need[id], have[id]
                    local tn = lastNeeds[id]
                    lastNeeds[id] = { need = (tn and tn.need or 0) + n, have = Count(id) }
                    if h < n then
                        local src, hint, g = Source(id, made[id])
                        local names = {}
                        for w, fw in pairs(forWhat[id]) do names[#names + 1] = { name = w, n = fw.n, times = fw.times } end
                        table.sort(names, function(a, b) return a.name < b.name end)
                        lines[#lines + 1] = { id = id, need = n, have = h, source = src, hint = hint,
                            gather = g, forWhat = names, maker = made[id], parent = via[id] or nil }
                    end
                end
                table.sort(lines, function(a, b)
                    local sa, sb = SOURCE_ORDER[a.source], SOURCE_ORDER[b.source]
                    if sa ~= sb then return sa < sb end
                    local na, nb = GetInfo(a.id) or "", GetInfo(b.id) or ""
                    if na ~= nb then return na < nb end
                    return a.id < b.id
                end)
                blocks[#blocks + 1] = {
                    key = key, name = ProfName(key), targets = targets, lines = lines, suggest = suggestion,
                    done = #targets > 0 and #lines == 0, collapsed = data.collapsed[key],
                }
            end
        end
    end
    -- gathering professions (8 Dec 2026, Andreas): always a block with what you carry,
    -- as long as it is switched on in the settings ("gather_<key>" in data.off)
    for _, key in ipairs(GATHER_KEYS) do
        local bk = "gather_" .. key
        if C.Char().profs[key] and not data.off[bk] then
            local list = {}
            for id, g in pairs(ns.GATHER) do
                if g[1] == key then
                    local n = Count(id)
                    if n > 0 then list[#list + 1] = { id = id, have = n } end
                end
            end
            table.sort(list, function(a, b)
                local na, nb = GetInfo(a.id) or "", GetInfo(b.id) or ""
                if na ~= nb then return na < nb end
                return a.id < b.id
            end)
            blocks[#blocks + 1] = {
                key = bk, name = ProfName(key), bag = list, targets = {}, lines = {},
                collapsed = data.collapsed[bk],
            }
        end
    end

    -- 11 Dec 2026 (Andreas): the gathering list is for the whole account. What this character
    -- still needs is saved for the others (a bank character sees whom to send what), and what
    -- the others need comes after this character's own blocks.
    -- this character: one block with all its recipes and materials, whatever the profession
    local mine, rest = nil, {}
    do
        local c = C.Char()
        local info = c.info or {}
        local myName = (UnitName("player") or "?") .. (info.surname and (" " .. info.surname) or "")
        local byId, order = {}, {}
        for _, b in ipairs(blocks) do
            if b.bag then
                rest[#rest + 1] = b
            else
                mine = mine or { key = "char:self", name = myName, self = true, class = select(2, UnitClass("player")),
                    targets = {}, lines = {}, suggests = {}, collapsed = data.collapsed["char:self"] }
                for _, t in ipairs(b.targets) do t.key = b.key; mine.targets[#mine.targets + 1] = t end
                -- 11 Dec 2026 (Andreas): no suggestions, only what a character put on the list
                for _, m in ipairs(b.lines) do
                    local x = byId[m.id]
                    if not x then
                        x = { id = m.id, need = 0, have = 0, source = m.source, hint = m.hint, gather = m.gather,
                            forWhat = {}, maker = m.maker, parent = m.parent }
                        byId[m.id] = x; order[#order + 1] = x
                    end
                    if not m.parent then x.parent = nil end
                    x.need = x.need + m.need
                    x.have = x.have + m.have
                    for _, w in ipairs(m.forWhat or {}) do x.forWhat[#x.forWhat + 1] = w end
                end
            end
        end
        if mine then
            table.sort(order, function(a, b)
                local sa, sb = SOURCE_ORDER[a.source], SOURCE_ORDER[b.source]
                if sa ~= sb then return sa < sb end
                local na, nb = GetInfo(a.id) or "", GetInfo(b.id) or ""
                if na ~= nb then return na < nb end
                return a.id < b.id
            end)
            mine.lines = G.Tree(order)
            -- first of all the recipes that have to be bought
            mine.rec = {}
            for i, p in ipairs(Patterns(data.learn)) do
                local source = "recipe:" .. p.spell
                live[source] = true
                if Count(p.id) == 0 and not KnowsRecipe(c, p.spell) and not Skipped(source, p.id) then
                    sources[p.id] = { [source] = true }
                    mine.rec[p.id] = p.spell
                    table.insert(mine.lines, 1, { id = p.id, need = 1, have = 0, source = "vendor", hint = OtherCost(p.id) or "", recipe = p.name, depth = 0,
                        forWhat = { { name = p.name, n = 1, times = 1 } } })
                end
            end
            mine.done = #mine.targets > 0 and #mine.lines == 0
        end
    end
    mineTargets = mine and mine.targets or {}
    -- recipes that are no longer on the list: forget what was deleted for them
    if settled and data.skip then
        for source in pairs(data.skip) do if not live[source] then data.skip[source] = nil end end
        if not next(data.skip) then data.skip = nil end
    end
    if mine and data.skip then mine.done = false end
    if data.clear and data.clear.all then mine = nil end

    local share = { t = time(), mats = {}, recipes = {}, parent = {} }
    if mine then
        for _, t in ipairs(mine.targets) do share.recipes[#share.recipes + 1] = { name = t.r.name, amount = t.amount } end
        share.rec = mine.rec
        for _, m in ipairs(mine.lines) do
            local miss = m.need - m.have
            if miss > 0 and not m.recipe then
                share.mats[m.id] = (share.mats[m.id] or 0) + miss
                share.parent[m.id] = m.parent
            end
        end
    end
    C.Char().gather.share = (next(share.mats) or next(share.rec or {})) and share or nil

    local me = C.Char()
    local others = {}
    for ck, c in pairs((FieldkitDB and FieldkitDB.chars) or {}) do
        -- 11 Dec 2026 (Andreas): characters hidden in "Berufe aller Charaktere" get no "Für" block
        local sh = c ~= me and not c.hidden and c.gather and c.gather.share
        -- saved by an older version: the recipes from what is on its list
        local rec = sh and sh.rec
        if sh and not rec then
            rec = {}
            local gone = c.gather.clear and c.gather.clear.mats or {}
            for _, p in ipairs(Patterns(c.gather.learn)) do
                if not KnowsRecipe(c, p.spell) and not gone[p.id] then rec[p.id] = p.spell end
            end
        end
        if sh and sh.mats and (next(sh.mats) or next(rec)) then
            local mats = {}
            local par = sh.parent or {}
            for id, miss in pairs(sh.mats) do
                mats[#mats + 1] = { id = id, missing = miss, mine = Count(id), parent = par[id] }
            end
            mats = G.Tree(mats, true)
            for id, spell in pairs(rec) do
                table.insert(mats, 1, { id = id, missing = 1, mine = Count(id), depth = 0, recipe = ns.FK.SpellName(spell) or "?",
                    cost = OtherCost(id) })
            end
            local info = c.info or {}
            local name = (ck:match("^(.-)%-") or ck) .. (info.surname and (" " .. info.surname) or "")
            others[#others + 1] = {
                key = "char:" .. ck, name = name, other = ck, class = info.class, t = sh.t,
                mats = mats, recipes = sh.recipes or {}, targets = {}, lines = {},
                collapsed = data.collapsed["char:" .. ck],
            }
        end
    end
    table.sort(others, function(a, b) return a.name < b.name end)
    -- 11 Dec 2026 (Andreas): only the materials, grouped by character: this one first, then the
    -- others (no profession blocks, no suggestions, no "in your bags" blocks)
    local out = {}
    if mine and #mine.targets > 0 then out[#out + 1] = mine end
    for _, o in ipairs(others) do out[#out + 1] = o end
    return out
end

------------------------------------------------------------
-- Window
------------------------------------------------------------
local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.92 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local SRC_COLOR = { gather = "40ff40", vendor = "ffd100", make = "80c0ff", ah = "ff8040" }
local ROW_H = 16

local win = CreateFrame("Frame", "FieldkitGatherFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
win:SetSize(320, 260)
win:SetPoint("RIGHT", UIParent, "RIGHT", -60, 60)
win:SetFrameStrata("DIALOG") -- 23 Dec 2026 (Andreas): always above every window; only the setup and the game's questions lie over it
win:SetFrameLevel(200)
win:SetClampedToScreen(true)
win:SetMovable(true)
win:SetResizable(true)
if win.SetResizeBounds then
    win:SetResizeBounds(200, 100, 700, 900)
else
    if win.SetMinResize then win:SetMinResize(200, 100) end
    if win.SetMaxResize then win:SetMaxResize(700, 900) end
end
if win.SetBackdrop then
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(BG[1], BG[2], BG[3], BG[4])
    win:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
end
win:Hide()

-- title bar: drag to move
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end
local bar = CreateFrame("Frame", nil, win)
bar:SetPoint("TOPLEFT", 1, -1)
bar:SetPoint("TOPRIGHT", -1, -1)
bar:SetHeight(20)
bar:EnableMouse(true)
bar:RegisterForDrag("LeftButton")
local barBg = bar:CreateTexture(nil, "BACKGROUND")
barBg:SetAllPoints()
barBg:SetColorTexture(0.10, 0.12, 0.15, 1)
local titleText = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
titleText:SetPoint("LEFT", 8, 0)
titleText:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
titleText:SetText(L.LIST_TITLE)

local function SavePlace()
    local d = Data()
    local point, _, rel, x, y = win:GetPoint()
    d.pos = { point, rel, x, y }
    d.size = { win:GetWidth(), win:GetHeight() }
end

bar:SetScript("OnDragStart", function() win:StartMoving() end)
bar:SetScript("OnDragStop", function() win:StopMovingOrSizing(); SavePlace() end)

local closeBtn = CreateFrame("Button", nil, bar)
closeBtn:SetSize(18, 18)
closeBtn:SetPoint("RIGHT", -2, 0)
closeBtn.text = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
closeBtn.text:SetPoint("CENTER")
closeBtn.text:SetText("x")
closeBtn:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 0.4, 0.4) end)
closeBtn:SetScript("OnLeave", function(self) self.text:SetTextColor(1, 1, 1) end)
closeBtn:SetScript("OnClick", function() G.Toggle(false) end)

-- gear: opens the settings window (Andreas, 4 Dec 2026)
local gearBtn = CreateFrame("Button", nil, bar)
gearBtn:SetSize(14, 14)
gearBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
gearBtn:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
gearBtn:SetHighlightTexture("Interface\\Buttons\\UI-OptionsButton", "ADD")
gearBtn:SetScript("OnClick", function() if ns.ToggleSettings then ns.ToggleSettings() end end)
gearBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L.SETTINGS, 1, 1, 1)
    GameTooltip:Show()
end)
gearBtn:SetScript("OnLeave", GameTooltip_Hide)

-- 13 Dec 2026: "?" opens the help right at the gathering list (Help.lua loads later: look it up on click)
local helpBtn = CreateFrame("Button", nil, bar)
helpBtn:SetSize(16, 16)
helpBtn:SetPoint("RIGHT", gearBtn, "LEFT", -4, 0)
helpBtn.text = helpBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
helpBtn.text:SetPoint("CENTER")
helpBtn.text:SetText("?")
helpBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
helpBtn:SetScript("OnClick", function() if ns.ToggleHelp then ns.ToggleHelp("gather", win) end end)
helpBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Info", 1, 1, 1)
    GameTooltip:AddLine(L.HELP_HERE, 1, 0.82, 0, true)
    GameTooltip:Show()
end)
helpBtn:SetScript("OnLeave", GameTooltip_Hide)
-- 15 Dec 2026: to the overview. Help.lua loads later, so the button is made at login
local homeEv = CreateFrame("Frame")
homeEv:RegisterEvent("PLAYER_LOGIN")
homeEv:SetScript("OnEvent", function()
    if ns.HomeButton then ns.HomeButton(bar, 14):SetPoint("RIGHT", helpBtn, "LEFT", -4, 0) end
end)

-- 15 Dec 2026 (Andreas): delete everything, with a question first
local blocksCache = {}
local function Ask(text, fn)
    StaticPopupDialogs["FIELDKIT_GATHER_DELETE"] = StaticPopupDialogs["FIELDKIT_GATHER_DELETE"] or {
        text = "%s",
        button1 = DELETE or TX("Delete", "Löschen"),
        button2 = CANCEL or TX("Cancel", "Abbrechen"),
        OnAccept = function(_, d) if d then d() end end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
    StaticPopup_Show("FIELDKIT_GATHER_DELETE", text, nil, fn)
end
local function AskChar(b)
    local ck = b.other
    Ask(TX("Delete everything of %s from the gathering list?\nThe recipes go off the list too.",
        "Alles von %s von der Sammelliste löschen?\nAuch die Rezepte kommen von der Liste."):format(b.name), function() G.DeleteChar(ck) end)
end
local function AskAll()
    if #blocksCache == 0 then return end
    Ask(TX("Delete the whole gathering list, for all your characters?\nThe recipes go off the list too.",
        "Die ganze Sammelliste löschen, für alle deine Charaktere?\nAuch die Rezepte kommen von der Liste."), G.DeleteAll)
end
local trash = CreateFrame("Button", nil, bar)
trash:SetSize(14, 14)
trash:SetPoint("RIGHT", helpBtn, "LEFT", -22, 0)
trash.parts = {}
for _, p in ipairs({ { 5, 0, 4, 1 }, { 1, -2, 12, 2 }, { 2, -5, 2, 9 }, { 6, -5, 2, 8 }, { 10, -5, 2, 9 }, { 2, -13, 10, 1 } }) do
    local t = trash:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", p[1], p[2]); t:SetSize(p[3], p[4])
    t:SetColorTexture(0.75, 0.78, 0.82, 1)
    trash.parts[#trash.parts + 1] = t
end
trash:SetScript("OnClick", function() GameTooltip:Hide(); AskAll() end)
trash:SetScript("OnEnter", function(self)
    for _, t in ipairs(self.parts) do t:SetColorTexture(1, 0.4, 0.4, 1) end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(TX("Delete the whole list", "Ganze Liste löschen"), 1, 1, 1)
    GameTooltip:AddLine(TX("For all your characters. Fieldkit asks first.", "Für alle deine Charaktere. Fieldkit fragt vorher nach."), 1, 0.82, 0, true)
    GameTooltip:Show()
end)
trash:SetScript("OnLeave", function(self)
    for _, t in ipairs(self.parts) do t:SetColorTexture(0.75, 0.78, 0.82, 1) end
    GameTooltip:Hide()
end)

-- resize grip bottom right
local grip = CreateFrame("Button", nil, win)
grip:SetSize(14, 14)
grip:SetPoint("BOTTOMRIGHT", -1, 1)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
grip:SetFrameLevel(win:GetFrameLevel() + 10)
grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
grip:SetScript("OnMouseUp", function() win:StopMovingOrSizing(); SavePlace() end)
grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L.RESIZE_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end)
grip:SetScript("OnLeave", GameTooltip_Hide)

-- scrolling content (mouse wheel)
local scroll = CreateFrame("ScrollFrame", nil, win)
scroll:SetPoint("TOPLEFT", 6, -24)
scroll:SetPoint("BOTTOMRIGHT", -6, 14)

-- colour legend at the bottom (plan item 16, switch in the settings)
local legend = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
legend:SetPoint("BOTTOMLEFT", 8, 4)
legend:SetPoint("BOTTOMRIGHT", -18, 4)
legend:SetJustifyH("LEFT")
legend:SetWordWrap(false)
local function UpdateLegend()
    local on = false -- 8 Dec 2026: legend taken out again (Andreas)
    legend:SetShown(on)
    if on then
        legend:SetText("|cff40ff40" .. L.SRC_GATHER .. "|r  |cffffd100" .. L.SRC_VENDOR .. "|r  |cff80c0ff"
            .. L.SRC_MAKE .. "|r  |cffff8040" .. L.SRC_AH .. "|r   |cff999999" .. (L.LEG_LIST or "have / need") .. "|r")
    end
    scroll:SetPoint("BOTTOMRIGHT", -6, on and 20 or 14)
end
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(300, 10)
scroll:SetScrollChild(content)
scroll:EnableMouseWheel(true)
scroll:SetScript("OnMouseWheel", function(self, delta)
    local max = math.max(0, content:GetHeight() - self:GetHeight())
    self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * ROW_H * 3)))
end)

------------------------------------------------------------
-- Rows
------------------------------------------------------------
local rows = {}
local Render -- forward

local function RowEnter(self)
    local e = self.e
    if not e then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    if e.type == "header" and e.block.self then
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(e.block.name, 1, 1, 1)
        GameTooltip:AddLine(L.SELF_TIP or "Your recipes on the gathering list and what you still need for them. Other characters see this too.", 0.8, 0.8, 0.8, true)
        if #e.block.targets > 0 then
            GameTooltip:AddLine(" ")
            for _, t in ipairs(e.block.targets) do GameTooltip:AddDoubleLine("  " .. t.r.name, "x" .. (t.amount or 1), 1, 1, 1, 1, 0.82, 0) end
        end
    elseif e.type == "header" and e.block.other then
        local b = e.block
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine((L.FOR_CHAR or "For %s"):format(b.name), 1, 1, 1)
        GameTooltip:AddLine(L.CHAR_TIP or "What this character still needs for the recipes on their gathering list.", 0.8, 0.8, 0.8, true)
        if #b.recipes > 0 then
            GameTooltip:AddLine(" ")
            for _, r in ipairs(b.recipes) do GameTooltip:AddDoubleLine("  " .. r.name, "x" .. (r.amount or 1), 1, 1, 1, 1, 0.82, 0) end
        end
        if b.t then GameTooltip:AddLine((L.CHAR_ASOF or "As of %s, when the character was last logged in."):format(date("%d/%m/%y %H:%M", b.t)), 0.6, 0.6, 0.6, true) end
    elseif e.type == "cmat" then
        local m = e.mat
        if not pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. m.id) then
            GameTooltip:AddLine(GetInfo(m.id) or ("item " .. m.id), 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddDoubleLine((L.CHAR_NEEDS or "%s still needs"):format(e.block.name), m.missing, 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine((Settings().bank and L.CHAR_HAVE_BANK or L.CHAR_HAVE) or "You have", m.mine, 1, 0.82, 0,
            m.mine > 0 and 0.25 or 1, m.mine > 0 and 1 or 0.4, m.mine > 0 and 0.25 or 0.4)
        if m.recipe or (Source(m.id)) == "vendor" then
            if ns.Vendors and ns.Vendors.AddNearestLines and ns.Vendors.AddNearestLines(GameTooltip, m.id) then
                GameTooltip:AddLine(L.MAT_TIP_ARROW, 0.5, 0.75, 1, true)
            end
        end
    elseif e.type == "header" then
        GameTooltip:AddLine(e.block.name, 1, 1, 1)
        GameTooltip:AddLine(e.block.bag and (L.BAG_TIP or "") or L.HEADER_TIP, 0.8, 0.8, 0.8, true)
    elseif e.type == "bag" then
        pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. e.mat.id)
        local p = ns.Prices and ns.Prices.Get(e.mat.id)
        if p then
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine((L.BAG_WORTH or "%d in your bags, after AH cut"):format(e.mat.have),
                Money(math.floor(p * 0.95 * e.mat.have)), 1, 0.82, 0, 1, 1, 1)
            local w = ns.Prices.When and ns.Prices.When(e.mat.id)
            if w then GameTooltip:AddLine(((ns.L and ns.L.PRICE_HEAD) or "Price:") .. " " .. w, 0.6, 0.6, 0.6) end
        end
    elseif e.type == "bagempty" then
        GameTooltip:AddLine(L.BAG_EMPTY or "", 0.8, 0.8, 0.8, true)
    elseif e.type == "target" then
        local t = e.target
        if t.r.link and t.r.link:find("item:", 1, true) then
            pcall(GameTooltip.SetHyperlink, GameTooltip, t.r.link)
        else
            GameTooltip:AddLine(t.r.name, 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        local tip = (t.kind == "pin" and L.TARGET_TIP_PIN) or L.TARGET_TIP_TRACK
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(tip, 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L.TARGET_TIP_CAN:format(t.canMake or 0), (t.canMake or 0) > 0 and 0.25 or 1, (t.canMake or 0) > 0 and 1 or 0.4, (t.canMake or 0) > 0 and 0.25 or 0.4, true)
        GameTooltip:AddLine(L.TARGET_TIP_WHEEL, 0.5, 0.75, 1, true)
        GameTooltip:AddLine(L.TARGET_TIP_REMOVE, 0.5, 0.75, 1, true)
    elseif e.type == "suggest" then
        local t = e.sug.s
        if t.r.link and t.r.link:find("item:", 1, true) then
            pcall(GameTooltip.SetHyperlink, GameTooltip, t.r.link)
        else
            GameTooltip:AddLine(t.r.name, 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(t.kind == "skill" and L.TARGET_TIP_SKILL or L.TARGET_TIP_AUTO, 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L.SUGGEST_TIP, 0.5, 0.75, 1, true)
    elseif e.type == "mat" then
        local m = e.mat
        if not pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. m.id) then
            GameTooltip:AddLine(GetInfo(m.id) or ("item " .. m.id), 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(L.MAT_TIP_FOR, 1, 0.82, 0)
        for _, w in ipairs(m.forWhat) do
            GameTooltip:AddDoubleLine("  " .. w.name .. " |cff999999(" .. w.times .. "x)|r", w.n, 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:AddDoubleLine(L.MAT_TIP_TOTAL, m.need, 1, 0.82, 0, 1, 0.82, 0)
        GameTooltip:AddDoubleLine(L.MAT_TIP_THERE, m.have, 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddDoubleLine(L.MAT_TIP_MISSING, m.need - m.have, 1, 0.82, 0, 1, 0.5, 0.25)
        GameTooltip:AddLine((Settings().bank and L.MAT_TIP_BANK or L.MAT_TIP_HAVE):format(Count(m.id)), 0.8, 0.8, 0.8)
        if m.source == "make" then
            GameTooltip:AddLine(L.MAT_TIP_MAKE:format(m.maker.r.name), 0.5, 0.75, 1, true)
        elseif m.gather then
            local pname = ProfName(m.gather[1])
            local pr = C.Char().profs[m.gather[1]]
            if m.source == "gather" then
                GameTooltip:AddLine(L.MAT_TIP_GATHER:format(pname), 0.25, 1, 0.25, true)
            elseif pr then
                GameTooltip:AddLine(L.MAT_TIP_GATHER_LOW:format(pname, m.gather[2], pr.rank), 1, 0.5, 0.25, true)
            else
                GameTooltip:AddLine(L.MAT_TIP_GATHER_NONE:format(pname), 1, 0.5, 0.25, true)
            end
            if m.source ~= "gather" then GameTooltip:AddLine(L.MAT_TIP_AH, 1, 0.5, 0.25, true) end
        elseif m.source == "vendor" then
            GameTooltip:AddLine(L.MAT_TIP_VENDOR, 1, 0.82, 0, true)
            local seen = ns.DB.VendorPrices()
            if seen and seen[m.id] then GameTooltip:AddLine(L.MAT_TIP_PRICE:format(Money(seen[m.id])), 1, 1, 1) end
            local v = G.NearestVendor and G.NearestVendor(m.id)
            if v then
                local zone = ""
                if C_Map and C_Map.GetMapInfo then
                    local ok, info = pcall(C_Map.GetMapInfo, v.map)
                    if ok and info and info.name then zone = info.name end
                end
                GameTooltip:AddLine(L.MAT_TIP_NEAREST:format(v.name or "?", zone, v.x, v.y)
                    .. (v.seen and "" or (" |cff999999" .. L.NOT_CONFIRMED .. "|r")), 1, 1, 1, true)
                GameTooltip:AddLine(L.MAT_TIP_ARROW, 0.5, 0.75, 1, true)
            else
                GameTooltip:AddLine(L.MAT_TIP_NO_VENDOR, 0.6, 0.6, 0.6, true)
            end
        else
            GameTooltip:AddLine(L.MAT_TIP_AH, 1, 0.5, 0.25, true)
        end
    end
    if e.type == "mat" and e.mat.recipe and e.mat.hint ~= "" then
        GameTooltip:AddLine(TX("Costs: ", "Kostet: ") .. e.mat.hint, 1, 0.72, 0.3, true)
    end
    if (e.type == "mat" or e.type == "cmat") and not e.mat.recipe and ns.Hunt then
        local src = e.type == "mat" and e.mat.source or (Source(e.mat.id))
        if src ~= "vendor" then GameTooltip:AddLine(ns.Hunt.WayText(ns.Hunt.Way(e.mat.id, src)), 0.5, 0.75, 1, true) end
    end
    if e.type == "mat" or e.type == "cmat" or e.type == "bag" then
        GameTooltip:AddLine(L.TIP_SHIFT_AH, 0.5, 0.75, 1, true)
    end
    if e.type == "mat" or e.type == "cmat" or (e.type == "header" and (e.block.self or e.block.other)) then
        GameTooltip:AddLine(TX("Right-click: menu to delete.", "Rechtsklick: Menü zum Löschen."), 0.5, 0.75, 1, true)
    end
    GameTooltip:Show()
end

-- 13 Dec 2026: put an item into the search of the open auction house (Blizzard's or the old one).
-- Returns true when an auction house search took it. Also used by the recipe book.
function ns.AHOpen()
    return (AuctionHouseFrame and AuctionHouseFrame:IsVisible()) or (BrowseName and BrowseName:IsVisible()) or false
end
function ns.AHSearch(id)
    local name = id and GetInfo(id)
    if not name then return false end
    local ah = AuctionHouseFrame
    if ah and ah:IsVisible() and ah.SearchBar and ah.SearchBar.SearchBox then
        if ah.SetDisplayMode and AuctionHouseFrameDisplayMode and ah.displayMode ~= AuctionHouseFrameDisplayMode.Buy then
            pcall(ah.SetDisplayMode, ah, AuctionHouseFrameDisplayMode.Buy)
        end
        ah.SearchBar.SearchBox:SetText(name)
        if ah.SearchBar.StartSearch then pcall(ah.SearchBar.StartSearch, ah.SearchBar) end
        return true
    end
    if BrowseName and BrowseName:IsVisible() then
        BrowseName:SetText(name)
        if AuctionFrameBrowse_Search then pcall(AuctionFrameBrowse_Search) end
        return true
    end
    return false
end

-- the x at the end of a row: a material goes at once, a character after a question
local function CanDelete(e)
    return e and (e.type == "mat" or e.type == "cmat" or (e.type == "header" and (e.block.self or e.block.other))) and true or false
end
local function DeleteRow(e)
    GameTooltip:Hide()
    if e.type == "header" then AskChar(e.block) else G.DeleteMat(e.block, e.mat.id) end
end

-- right-click menu (same flat look as in the characters window)
local menu
local function OpenRowMenu(e)
    if not menu then
        menu = CreateFrame("Frame", "FieldkitGatherMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        menu:SetFrameStrata("FULLSCREEN_DIALOG")
        menu:SetClampedToScreen(true)
        menu:EnableMouse(true)
        if menu.SetBackdrop then
            menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
            menu:SetBackdropColor(0.06, 0.07, 0.09, 0.97)
            menu:SetBackdropBorderColor(0.22, 0.26, 0.32, 1)
        end
        menu:Hide()
        tinsert(UISpecialFrames, "FieldkitGatherMenu")
        menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        menu.title:SetPoint("TOPLEFT", 10, -8)
        menu.items = {}
        -- a click anywhere else closes it
        menu:SetScript("OnShow", function(self) pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
        menu:SetScript("OnHide", function(self) pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
        menu:SetScript("OnEvent", function(self)
            C_Timer.After(0, function() if not self:IsMouseOver() then self:Hide() end end)
        end)
        win:HookScript("OnHide", function() menu:Hide() end)
    end
    GameTooltip:Hide()
    local b = e.block
    local list = {}
    if e.mat then
        local id = e.mat.id
        menu.title:SetText(GetInfo(id) or ("item " .. id))
        if ((e.type == "mat" and e.mat.source == "vendor") or e.mat.recipe) and C.ClearWaypoint then
            list[#list + 1] = { TX("Remove the arrow", "Richtungspfeil entfernen"), function() C.ClearWaypoint() end }
        end
        list[#list + 1] = { TX("Delete this material", "Dieses Material löschen"), function() G.DeleteMat(b, id) end }
    else
        menu.title:SetText(b.name)
    end
    list[#list + 1] = { TX("Delete everything of %s ...", "Alles von %s löschen ..."):format(b.name), function() AskChar(b) end }
    list[#list + 1] = { "|cffff6060" .. TX("Delete the whole list ...", "Ganze Liste löschen ...") .. "|r", AskAll }
    local w = menu.title:GetStringWidth() + 20
    for i, it in ipairs(list) do
        local m = menu.items[i]
        if not m then
            m = CreateFrame("Button", nil, menu)
            m:SetHeight(20)
            m:SetPoint("TOPLEFT", 4, -26 - (i - 1) * 20)
            m:SetPoint("RIGHT", menu, "RIGHT", -4, 0)
            m:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            m.t = m:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            m.t:SetPoint("LEFT", 8, 0)
            m:SetScript("OnClick", function(self) menu:Hide(); self.fn() end)
            menu.items[i] = m
        end
        m.t:SetText(it[1]); m.fn = it[2]; m:Show()
        w = math.max(w, m.t:GetStringWidth() + 24)
    end
    for i = #list + 1, #menu.items do menu.items[i]:Hide() end
    menu:SetSize(math.max(150, w), 26 + #list * 20 + 6)
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - 4, y / s + 4)
    menu:Show()
end

local function RowClick(self, button)
    local e = self.e
    if not e then return end
    if button == "RightButton" and CanDelete(e) then OpenRowMenu(e); return end
    if (e.type == "mat" or e.type == "cmat" or e.type == "bag") and IsModifiedClick and IsModifiedClick("CHATLINK") then
        if ns.AHSearch(e.mat.id) then return end
        local _, link = GetInfo(e.mat.id)
        if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
        return
    end
    if e.type == "header" and button ~= "RightButton" then
        local d = Data()
        d.collapsed[e.block.key] = (not d.collapsed[e.block.key]) or nil
        Render()
    elseif e.type == "suggest" and button ~= "RightButton" then
        G.Add(e.sug.key, e.sug.s.r)
    elseif e.type == "target" then
        -- 7 Dec 2026: any click takes it off, everywhere (Blizzard box, star in Fieldkit)
        G.Remove(e.target.key or e.block.key, e.target)
    elseif button ~= "RightButton" and ns.Hunt and ((e.type == "mat" and e.mat.source ~= "vendor" and not e.mat.recipe)
        or (e.type == "cmat" and not e.mat.recipe and (Source(e.mat.id)) ~= "vendor")) then
        -- 25 Dec 2026 (Andreas): every material leads somewhere, the icon at the end of the row says where
        local mk = e.mat.maker
        ns.Hunt.Click(e.mat.id, e.type == "mat" and e.mat.source or (Source(e.mat.id)), mk and { mk.key, mk.r.name })
    elseif (e.type == "mat" and e.mat.source == "vendor")
        or (e.type == "cmat" and (e.mat.recipe or (Source(e.mat.id)) == "vendor")) then
        -- arrow to the nearest vendor (0.4.1); the right-click menu removes it
        do
            local v = G.NearestVendor(e.mat.id)
            if v and C.SetWaypoint then
                local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
                local okI, tex = pcall(fn, e.mat.id)
                C.SetWaypoint({ map = v.map, x = v.x, y = v.y, name = v.name, title = L.VENDOR_TITLE,
                    icon = okI and tex or nil })
            else
                C.Print(L.MAT_TIP_NO_VENDOR)
            end
        end
    end
end

-- planned amount of a target recipe (mouse wheel, or the - and + buttons: plan item 17)
local function ChangeAmount(e, delta)
    local t = e.target
    local d = Data()
    local k = RecipeKey(t.key or e.block.key, t.r)
    local step = IsShiftKeyDown() and 5 or 1
    d.amount[k] = math.max(1, math.min(200, (t.amount or 1) + delta * step))
    G.Refresh()
end

local function RowWheel(self, delta)
    local e = self.e
    if e and e.type == "target" then
        ChangeAmount(e, delta)
        if GameTooltip:IsOwned(self) then RowEnter(self) end
    else
        scroll:GetScript("OnMouseWheel")(scroll, delta)
    end
end

local function CheckClick(self)
    local key = self:GetParent().e and self:GetParent().e.block.key
    if not key then return end
    Data().off[key] = true
    G.Refresh()
    if ns.SettingsRefresh then ns.SettingsRefresh() end
end

local function GetRow(i)
    local row = rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, content)
    row:SetHeight(ROW_H)
    row.hl = row:CreateTexture(nil, "HIGHLIGHT")
    row.hl:SetAllPoints()
    row.hl:SetColorTexture(1, 1, 1, 0.06)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.bg:SetColorTexture(0.12, 0.15, 0.19, 1)
    -- checkbox for header rows
    row.check = CreateFrame("Button", nil, row)
    row.check:SetSize(12, 12)
    row.check:SetPoint("LEFT", 3, 0)
    row.check.box = row.check:CreateTexture(nil, "ARTWORK")
    row.check.box:SetAllPoints()
    row.check.box:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
    row.check.fill = row.check:CreateTexture(nil, "OVERLAY")
    row.check.fill:SetPoint("TOPLEFT", 2, -2)
    row.check.fill:SetPoint("BOTTOMRIGHT", -2, 2)
    row.check.fill:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    row.check:SetScript("OnClick", CheckClick)
    row.check:SetScript("OnEnter", function(self) RowEnter(self:GetParent()) end)
    row.check:SetScript("OnLeave", GameTooltip_Hide)
    row.tag = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.tag:SetJustifyH("LEFT")
    row.tag:SetWidth(62)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.hint = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.hint:SetJustifyH("RIGHT")
    row.hint:SetWordWrap(false)
    row.cnt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.cnt:SetJustifyH("RIGHT")
    row.cnt:SetWidth(52)
    row.cnt:SetPoint("RIGHT", -2, 0)
    row.way = row:CreateTexture(nil, "ARTWORK")
    row.way:SetSize(13, 13)
    row.way:SetPoint("RIGHT", -15, 0)
    row.way:Hide()
    -- - and + for the amount of a target recipe
    local function Step(label, delta)
        local b = CreateFrame("Button", nil, row)
        b:SetSize(12, ROW_H)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b.text:SetText(label)
        b.text:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
        b:SetScript("OnClick", function(self) local e = self:GetParent().e; if e and e.type == "target" then ChangeAmount(e, delta) end end)
        b:SetScript("OnEnter", function(self)
            self.text:SetTextColor(1, 1, 1)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L.AMOUNT_TIP or "Amount to make. Shift + click: 5 at a time.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self) self.text:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3]); GameTooltip:Hide() end)
        b:Hide()
        return b
    end
    row.minus = Step("-", -1)
    row.plus = Step("+", 1)
    -- x to delete, shows while the mouse is on the row (15 Dec 2026)
    local del = CreateFrame("Button", nil, row)
    row.del = del
    del:SetSize(14, ROW_H)
    del:SetPoint("RIGHT", 0, 0)
    del.text = del:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    del.text:SetPoint("CENTER")
    del.text:SetText("x")
    del.text:SetTextColor(0.7, 0.7, 0.7)
    del:Hide()
    del:SetScript("OnClick", function() if CanDelete(row.e) then DeleteRow(row.e) end end)
    del:SetScript("OnEnter", function(self)
        self.text:SetTextColor(1, 0.4, 0.4)
        local e = row.e
        if not e then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(e.type == "header" and TX("Delete everything of %s", "Alles von %s löschen"):format(e.block.name)
            or TX("Delete this material", "Dieses Material löschen"), 1, 1, 1)
        GameTooltip:Show()
    end)
    del:SetScript("OnLeave", function(self)
        self.text:SetTextColor(0.7, 0.7, 0.7)
        GameTooltip:Hide()
        if not row:IsMouseOver() then self:Hide() end
    end)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", RowClick)
    row:SetScript("OnEnter", function(self) self.del:SetShown(CanDelete(self.e)); RowEnter(self) end)
    row:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
        if not self:IsMouseOver() then self.del:Hide() end
    end)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", RowWheel)
    rows[i] = row
    return row
end

local function ItemText(id)
    local name = GetInfo(id)
    return name or ("item " .. id)
end

-- a recipe to buy: blue, so it stands out from the materials
local function PatternText(m)
    return "|cff7cc0ff" .. (GetInfo(m.id) or TX("Recipe: ", "Rezept: ") .. m.recipe) .. "|r"
end

Render = function()
    if not C or not C.Char() then return end
    UpdateLegend()
    local width = math.max(180, scroll:GetWidth())
    content:SetWidth(width)
    local showHint = width >= 290
    local entries = {}
    local anyProf = #G.ProfKeys() > 0
    local data = Data()
    for _, b in ipairs(blocksCache) do
        b.collapsed = data.collapsed[b.key]
        entries[#entries + 1] = { type = "header", block = b }
        if not b.collapsed then
            for _, sg in ipairs(b.suggests or {}) do
                entries[#entries + 1] = { type = "suggest", block = b, sug = sg }
            end
            if not b.self then
                for _, t in ipairs(b.targets) do
                    entries[#entries + 1] = { type = "target", block = b, target = t }
                end
            end
            for _, m in ipairs(b.lines) do
                entries[#entries + 1] = { type = "mat", block = b, mat = m }
            end
            if b.bag then
                for _, m in ipairs(b.bag) do entries[#entries + 1] = { type = "bag", block = b, mat = m } end
                if #b.bag == 0 then entries[#entries + 1] = { type = "bagempty", block = b } end
            end
            for _, m in ipairs(b.mats or {}) do entries[#entries + 1] = { type = "cmat", block = b, mat = m } end
        end
    end
    local message
    if #entries == 0 then
        local allOff = anyProf
        for _, k in ipairs(G.ProfKeys()) do if not data.off[k] then allOff = false end end
        message = allOff and L.ALL_OFF or L.NO_TARGETS
    end

    local y = 0
    local n = 0
    for _, e in ipairs(entries) do
        n = n + 1
        local row = GetRow(n)
        row.e = e
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        row:SetWidth(width)
        row.tag:ClearAllPoints()
        row.name:ClearAllPoints()
        row.hint:ClearAllPoints()
        row.check:Hide()
        row.bg:Hide()
        row.tag:SetText("")
        row.hint:SetText("")
        row.cnt:SetText("")
        row.minus:Hide(); row.plus:Hide()
        local way = (e.type == "mat" or e.type == "cmat") and ns.Hunt
            and (e.mat.recipe and "vendor" or ns.Hunt.Way(e.mat.id, e.type == "mat" and e.mat.source or (Source(e.mat.id)))) or nil
        if way then ns.Hunt.WayIcon(row.way, way) else row.way:Hide() end
        row.cnt:ClearAllPoints(); row.cnt:SetPoint("RIGHT", way and -31 or -15, 0); row.cnt:SetWidth(way and 40 or 52)
        row.del:SetShown(CanDelete(e) and row:IsMouseOver())
        row.cnt:SetFontObject(GameFontHighlightSmall)
        if e.type == "header" then
            local b = e.block
            row.bg:Show()
            row.check:Show()
            row.name:SetPoint("LEFT", 20, 0)
            row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            local arrow = b.collapsed and "+ " or "- "
            local text = "|cffffd100" .. arrow .. b.name .. "|r"
            if b.self or b.other then
                -- another character: no switch, name in class colour, how old the list is
                row.check:Hide()
                row.name:ClearAllPoints()
                row.name:SetPoint("LEFT", 6, 0)
                row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
                local c = b.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[b.class]
                local cc = (c and c.colorStr) and ("|c" .. c.colorStr) or "|cffffffff"
                if b.self then
                    text = "|cffffd100" .. arrow .. "|r" .. cc .. b.name .. "|r  |cff999999" .. (L.YOU or "(you)") .. "|r"
                        .. (b.done and ("  |cff40ff40" .. L.ALL_THERE .. "|r") or "")
                        .. (b.collapsed and ("  |cff999999(" .. #b.lines .. ")|r") or "")
                else
                    text = "|cffffd100" .. arrow .. "|r" .. (L.FOR_CHAR or "For %s"):format(cc .. b.name .. "|r")
                        .. (b.collapsed and ("  |cff999999(" .. #b.mats .. ")|r") or "")
                        .. (b.t and ("  |cff999999" .. date("%d/%m/%y", b.t) .. "|r") or "")
                end
            elseif b.bag then
                text = text .. "  |cff999999" .. (L.IN_BAGS or "in your bags") .. (b.collapsed and (" (" .. #b.bag .. ")") or "") .. "|r"
            elseif b.done then
                text = text .. "  |cff40ff40" .. L.ALL_THERE .. "|r"
            elseif b.collapsed then
                text = text .. "  |cff999999(" .. #b.lines .. ")|r"
            end
            row.name:SetText(text)
            if b.done and b.collapsed == nil and #b.targets == 1 then
                row.cnt:SetText("|cff40ff40" .. b.targets[1].amount .. "x|r")
            end
        elseif e.type == "target" then
            local t = e.target
            row.name:SetPoint("LEFT", 12, 0)
            row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            local color = e.block.done and "40ff40" or "ffffff"
            local mark = t.kind == "pin" and " |cff80c0ff*|r" or ""
            -- right side: how many the bags make now, then the planned amount
            local can = t.canMake or 0
            row.plus:ClearAllPoints(); row.plus:SetPoint("RIGHT", -2, 0); row.plus:Show()
            row.cnt:ClearAllPoints(); row.cnt:SetPoint("RIGHT", row.plus, "LEFT", 0, 0); row.cnt:SetWidth(30)
            row.minus:ClearAllPoints(); row.minus:SetPoint("RIGHT", row.cnt, "LEFT", 0, 0); row.minus:Show()
            row.hint:SetPoint("RIGHT", row.minus, "LEFT", -4, 0)
            row.hint:SetWidth(76)
            row.hint:SetText("|cff" .. (can > 0 and "40ff40" or "999999") .. L.CAN_MAKE:format(can) .. "|r")
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", 12, 0)
            row.name:SetPoint("RIGHT", row.hint, "LEFT", -4, 0)
            row.name:SetText("|cff" .. color .. "» " .. t.r.name .. "|r" .. mark)
            row.cnt:SetText("|cff" .. color .. "x" .. t.amount .. "|r")
        elseif e.type == "bag" then
            -- gathered goods in your bags: count, and what they are worth at the AH
            local m = e.mat
            row.name:SetPoint("LEFT", 12, 0)
            local p = ns.Prices and ns.Prices.Get(m.id)
            if showHint and p then
                row.hint:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
                row.hint:SetWidth(math.min(110, width * 0.3))
                row.hint:SetText("|cff999999" .. Money(math.floor(p * 0.95 * m.have)) .. "|r")
                row.name:SetPoint("RIGHT", row.hint, "LEFT", -4, 0)
            else
                row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            end
            row.name:SetText(ItemText(m.id))
            row.cnt:SetText("|cffffd100" .. m.have .. "|r")
        elseif e.type == "cmat" then
            -- what another character still needs; green "you have" when this one can send it
            local m = e.mat
            local ind = (m.depth or 0) * 14
            row.name:SetPoint("LEFT", 12 + ind, 0)
            if m.mine > 0 then
                row.hint:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
                row.hint:SetWidth(math.min(120, width * 0.35))
                row.hint:SetText("|cff40ff40" .. (L.YOU_HAVE or "you have %d"):format(m.mine) .. "|r")
                row.name:SetPoint("RIGHT", row.hint, "LEFT", -4, 0)
            elseif m.cost then
                row.hint:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
                row.hint:SetWidth(math.min(120, width * 0.35))
                row.hint:SetText("|cffffb84d" .. m.cost .. "|r")
                row.name:SetPoint("RIGHT", row.hint, "LEFT", -4, 0)
            else
                row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            end
            row.name:SetText(((m.depth or 0) > 0 and ("|cff999999" .. (L.OR or "or") .. "|r ") or "") .. (m.recipe and PatternText(m) or ItemText(m.id)))
            row.cnt:SetFontObject(GameFontNormal)
            row.cnt:SetText("|cffffd100" .. m.missing .. "|r")
        elseif e.type == "bagempty" then
            row.name:SetPoint("LEFT", 12, 0)
            row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            row.name:SetText("|cff999999" .. (L.BAG_EMPTY or "nothing in your bags yet") .. "|r")
        elseif e.type == "suggest" then
            local t = e.sug.s
            row.name:SetPoint("LEFT", 12, 0)
            row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            local mark = t.kind == "skill" and (" " .. L.SKILL_TAG) or ""
            row.name:SetText("|cff999999" .. L.SUGGEST:format(t.r.name .. mark) .. "  (" .. (e.sug.prof or "") .. ")|r")
            row.cnt:SetText("|cff40ff40[+]|r")
        else
            local m = e.mat
            local ind = (m.depth or 0) * 14
            row.tag:SetPoint("LEFT", 12 + ind, 0)
            local label = (m.source == "gather" and L.SRC_GATHER) or (m.source == "vendor" and L.SRC_VENDOR)
                or (m.source == "make" and L.SRC_MAKE) or L.SRC_AH
            row.tag:SetText("|cff" .. SRC_COLOR[m.source] .. label .. "|r")
            row.name:SetPoint("LEFT", row.tag, "RIGHT", 2, 0)
            if (showHint or m.recipe) and m.hint ~= "" then
                row.hint:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
                row.hint:SetWidth(math.min(110, width * 0.3))
                local hc = m.recipe and "ffb84d" or (m.source == "gather" or m.source == "make") and "40ff40" or (m.gather and "ff8040" or "999999")
                row.hint:SetText("|cff" .. hc .. m.hint .. "|r")
                row.name:SetPoint("RIGHT", row.hint, "LEFT", -4, 0)
            else
                row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            end
            row.name:SetText(((m.depth or 0) > 0 and ("|cff999999" .. (L.OR or "or") .. "|r ") or "") .. (m.recipe and PatternText(m) or ItemText(m.id)))
            -- 13 Dec 2026: one number, what is still missing (have/need in the tooltip);
            -- orange when part of it is there, red when nothing is
            row.cnt:SetFontObject(GameFontNormal)
            row.cnt:SetText("|cff" .. (m.have > 0 and "ff8040" or "ff4040") .. (m.need - m.have) .. "|r")
        end
        row:Show()
        y = y + ROW_H + (e.type == "header" and 2 or 0)
    end
    if message then
        n = n + 1
        local row = GetRow(n)
        row.e = nil
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        row:SetWidth(width)
        row.check:Hide()
        row.bg:Hide()
        row.minus:Hide(); row.plus:Hide()
        row.del:Hide()
        row.tag:SetText("")
        row.hint:SetText("")
        row.cnt:SetText("")
        row.name:ClearAllPoints()
        row.name:SetPoint("TOPLEFT", 4, 0)
        row.name:SetWidth(width - 8)
        row.name:SetWordWrap(true)
        row.name:SetText("|cff999999" .. message .. "|r")
        row:SetHeight(math.max(ROW_H, row.name:GetStringHeight() + 4))
        row:Show()
        y = y + row:GetHeight()
    end
    for i = n + 1, #rows do rows[i]:Hide(); rows[i].e = nil end
    -- reset what the message row changed
    for i = 1, n - (message and 1 or 0) do
        rows[i].name:SetWordWrap(false)
        rows[i]:SetHeight(ROW_H)
    end
    content:SetHeight(math.max(y, 10))
    local max = math.max(0, y - scroll:GetHeight())
    if scroll:GetVerticalScroll() > max then scroll:SetVerticalScroll(max) end
end

win:SetScript("OnSizeChanged", function() if win:IsShown() then Render() end end)

------------------------------------------------------------
-- Show, hide, refresh
------------------------------------------------------------
local function InCombat()
    return InCombatLockdown() or UnitAffectingCombat("player")
end

local function UpdateShown()
    if not C or not C.Char() then return end
    local s = Settings()
    local show = s.gatherShow and (s.gatherCombat or not InCombat())
    win:SetShown(show and true or false)
end

function G.Refresh()
    if not C or not C.Char() then return end
    local ok, result = pcall(Build)
    if ok then
        blocksCache = result
    else
        C.Print("gathering list: " .. tostring(result))
        blocksCache = {}
    end
    if win:IsShown() then Render() end
end

local pending = false
local function SoonRefresh(delay)
    if pending then return end
    pending = true
    C_Timer.After(delay or 0.4, function()
        pending = false
        G.Refresh()
    end)
end

function G.Toggle(on)
    local s = Settings()
    if on == nil then on = not s.gatherShow end
    s.gatherShow = on and true or false
    UpdateShown()
    if win:IsShown() then G.Refresh() end
    if ns.SettingsRefresh then ns.SettingsRefresh() end
end

-- On the gathering list or off again (11 Dec 2026, Andreas): one list for everything. Whatever
-- puts a recipe on it ticks Blizzard's "Track recipe" too, so it shows in Fieldkit's list and
-- where Blizzard shows it. A Fieldkit pin is only the fallback when the game refuses.
local function FindRecipe(key, name)
    local rec = C and C.Char() and C.Char().recipes[key]
    for _, r in ipairs(rec and rec.list or {}) do
        if r.name == name then return r end
    end
end
local function IsTracked(id)
    local T = C_TradeSkillUI
    if not (id and T and T.IsRecipeTracked) then return false end
    local ok, on = pcall(T.IsRecipeTracked, id, false)
    return ok and on and true or false
end
function G.TogglePin(key, name)
    local r = FindRecipe(key, name) or { name = name }
    local pins = Data().pins
    local pinned = pins[key] and pins[key][name]
    if pinned or IsTracked(r.recipeID) then
        G.Remove(key, { r = r })
    else
        G.Add(key, r)
    end
end

-- a recipe this character has not learned yet: on the list or off it (23 Dec 2026, Upgrades.lua)
function G.ToggleLearn(key, id, name)
    local d = Data()
    d.learn = d.learn or {}
    d.learn[id] = not d.learn[id] and key or nil
    ForgetSkip(key, { recipeID = id, name = name })
    G.Refresh()
end
function G.IsLearn(id) return Data().learn and Data().learn[id] and true or false end
-- learned by now: from here on it is a normal recipe on the list
function G.SettleLearn()
    for id, key in pairs(Data().learn or {}) do
        if ns.FK.Known(key, id) and TrackRecipe(id, true) then Data().learn[id] = nil end
    end
end

-- once per login: recipes pinned by older versions go over to Blizzard's "Track recipe"
local function MovePins()
    local pins = Data().pins
    for key, list in pairs(pins) do
        for name in pairs(list) do
            local r = FindRecipe(key, name)
            if r and r.recipeID and TrackRecipe(r.recipeID, true) then list[name] = nil end
        end
        if not next(list) then pins[key] = nil end
    end
end

function G.ResetPlace()
    local d = Data()
    d.pos, d.size = nil, nil
    win:ClearAllPoints()
    win:SetSize(320, 260)
    win:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
    SavePlace()
end

function G.UpdateShown()
    UpdateShown()
    if win:IsShown() then G.Refresh() end
end

win:SetScript("OnShow", function() Render() end)

------------------------------------------------------------
-- Item tooltip: how many the list still needs
------------------------------------------------------------
local function OnItemTooltip(tooltip)
    if not C or not C.Char() or not Settings().matTip then return end
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
    if not tooltip.GetItem then return end
    local _, link = tooltip:GetItem()
    local id = C.LinkID(link)
    local n = id and lastNeeds[id]
    if n and n.need > 0 and not tooltip.fieldkitDone then
        tooltip.fieldkitDone = true
        -- no tooltip:Show() here: the game does that itself right after, and from an addon it taints
        -- the tooltip (see Prices.lua)
        tooltip:AddLine(L.ITEM_TIP:format(n.need, n.have), 0.56, 0.75, 0.35)
    end
end

local function HookTooltips()
    if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt) pcall(OnItemTooltip, tt) end)
    else
        GameTooltip:HookScript("OnTooltipSetItem", OnItemTooltip)
        if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipSetItem", OnItemTooltip) end
    end
    GameTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitDone = nil end)
    if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitDone = nil end) end
end

------------------------------------------------------------
-- Vendor prices: remember what vendors sell
------------------------------------------------------------
-- Where you stand right now: map, x, y (0..100)
local function PlayerSpot()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
    local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or type(map) ~= "number" then return end
    local ok2, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not ok2 or not pos or not pos.GetXY then return end
    local ok3, x, y = pcall(pos.GetXY, pos)
    if not ok3 or type(x) ~= "number" or type(y) ~= "number" then return end
    return map, x * 100, y * 100
end

-- Nearest vendor that sells an item: your own sightings first, then the bundled list
-- (ns.VendorData, from ForeverDB, if present). Returns a waypoint table or nil.
function G.NearestVendor(itemID)
    -- 14 Dec 2026: the vendor window knows every vendor (data plus your visits), normal stock first
    if ns.Vendors and ns.Vendors.NearestFor then
        local n = ns.Vendors.NearestFor(itemID)
        if n then
            return { map = n.v.map, x = n.v.x, y = n.v.y, name = n.v.name, seen = n.v.seen, npc = n.v.npc, far = n.dist >= 1e6 }
        end
    end
end

-- Remember the vendor you opened for all characters (NexusDB): name, place, repairs and everything he sells
local function LearnVendor()
    local guid = UnitGUID and ns.Open(UnitGUID("npc"))
    if type(guid) ~= "string" then return end
    local ok, unitType, _, _, _, _, npcID = pcall(strsplit, "-", guid)
    npcID = ok and tonumber(npcID)
    if not npcID or (unitType ~= "Creature" and unitType ~= "Vehicle") then return end
    local name, map, x, y = ns.Open((UnitName("npc"))), PlayerSpot()
    if not map or type(name) ~= "string" then return end
    local fac = UnitFactionGroup and UnitFactionGroup("npc")
    local v = { npc = npcID, name = name, map = map, x = x, y = y, items = {}, prices = {}, time = time(),
        side = (fac == "Horde" and "H") or (fac == "Alliance" and "A") or "B",
        discount = (UnitReaction and UnitReaction("npc", "player") or 4) >= 6 } -- from Honored on
    if CanMerchantRepair then
        local okR, can = pcall(CanMerchantRepair)
        if okR then v.repair = can and true or false end
    end
    for i = 1, GetMerchantNumItems and GetMerchantNumItems() or 0 do
        local id = C.LinkID(GetMerchantItemLink(i))
        if id then
            v.items[id] = true
            local price, quantity
            if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
                local okI, info = pcall(C_MerchantFrame.GetItemInfo, i)
                if okI and info then price, quantity = info.price, info.stackCount end
            end
            if not price and GetMerchantItemInfo then
                local _, _, p, q = GetMerchantItemInfo(i)
                price, quantity = p, q
            end
            if price and price > 0 then v.prices[id] = { price, math.max(1, quantity or 1) } end
            -- another currency than gold (Favor): how much and its name, for Vendors.lua
            local okN, kinds = pcall(GetMerchantItemCostInfo or function() end, i)
            if okN and type(kinds) == "number" and kinds > 0 and GetMerchantItemCostItem then
                local cost = { price or 0 }
                for k = 1, kinds do
                    local okC, _, value, link, cname = pcall(GetMerchantItemCostItem, i, k)
                    if okC and link and not cname then
                        if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfoFromLink then
                            local okI, info = pcall(C_CurrencyInfo.GetCurrencyInfoFromLink, link)
                            cname = okI and info and info.name
                        end
                        cname = cname or GetInfo(link)
                    end
                    if okC and value and value > 0 and cname then cost[#cost + 1] = value; cost[#cost + 1] = cname end
                end
                if #cost > 1 then
                    FieldkitDB.costSeen = FieldkitDB.costSeen or {}
                    FieldkitDB.costSeen[id] = cost
                end
            end
        end
    end
    ns.DB.SeeVendor(v)
end

------------------------------------------------------------
-- Events
------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, name in ipairs({
    "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE", "CRAFT_SHOW", "CRAFT_CLOSE",
    "SKILL_LINES_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "GET_ITEM_INFO_RECEIVED",
    "MERCHANT_SHOW", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "TRACKED_RECIPE_UPDATE",
}) do
    pcall(ev.RegisterEvent, ev, name)
end

ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        C = ns.Core
        if not C or not C.Char() then return end
        local d = Data()
        if d.size then win:SetSize(d.size[1], d.size[2]) end
        if d.pos then
            win:ClearAllPoints()
            win:SetPoint(d.pos[1], UIParent, d.pos[2], d.pos[3], d.pos[4])
        end
        HookTooltips()
        -- give the item data a moment to arrive
        C_Timer.After(3, function()
            pcall(MovePins)
            G.Refresh()
            UpdateShown()
            -- deleted by another character: twice, the game's tracked recipes may come late
            C_Timer.After(3, function() pcall(ApplyClear, false) end)
            C_Timer.After(10, function() pcall(ApplyClear, true) end)
        end)
        return
    end
    if not C or not C.Char() then return end
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        UpdateShown()
    elseif event == "MERCHANT_SHOW" then
        pcall(LearnVendor)
        -- 14 Dec 2026: on a first visit the game loads the items a moment later; read again
        C_Timer.After(1, function()
            if MerchantFrame and MerchantFrame:IsShown() then pcall(LearnVendor) end
        end)
        SoonRefresh()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if win:IsShown() then SoonRefresh(1) end
    else
        SoonRefresh(event:find("TRADE_SKILL") and 0.6 or 0.4)
    end
end)
