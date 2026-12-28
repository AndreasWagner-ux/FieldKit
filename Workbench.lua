-- Fieldkit [Forever] - workbench (13 Dec 2026, Andreas)
-- One window that tells what to make right now: the cheapest skill point, the most gold and
-- the easiest recipe, with every material as an icon, what you have, what you must buy and
-- what it costs. At the auction house the materials you must buy are looked up live
-- (quantity and real price for the amount you need).
-- Opened from the title bar of the profession window (right after FieldKit) or /fk werkbank.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local WB = {}
ns.Workbench = WB

local W, H = 820, 656
local LIST_W = 440
local ROW_H = 26
local TOP = -216            -- top of the list and the detail panel
local GOLD, GREY, GREEN, RED, ORANGE = "|cffffd100", "|cff9d9d9d", "|cff40ff40", "|cffff6060", "|cffff8040"
local LIVE_TTL = 600        -- live AH data counts for 10 minutes

local function FK() return ns.FK end
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end

local function DB()
    FieldkitDB = FieldkitDB or {}
    FieldkitDB.settings = FieldkitDB.settings or {}
    return FieldkitDB
end
local function S() return DB().settings end

------------------------------------------------------------
-- small helpers
------------------------------------------------------------
local function ItemName(id)
    local n = FK().ItemName(id)
    if not n and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return n
end
local function ItemIcon(id)
    if not id then return nil end
    if C_Item and C_Item.GetItemIconByID then
        local ok, t = pcall(C_Item.GetItemIconByID, id); if ok and t then return t end
    end
    if GetItemIcon then return GetItemIcon(id) end
end
local function Quality(id)
    if not id then return nil end
    if C_Item and C_Item.GetItemQualityByID then
        local ok, q = pcall(C_Item.GetItemQualityByID, id); if ok and q then return q end
    end
    if GetItemInfo then return (select(3, GetItemInfo(id))) end
end
local function QColor(q)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    return 0.4, 0.35, 0.25
end
local function VendorSell(id)
    local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local p = id and GII and select(11, GII(id))
    return (p and p > 0) and p or nil
end
local function Money(c) return FK().Money(c or 0) end
local function ProfName(key)
    local p = D.PROFS[key]
    local n = p and p.spell and FK().SpellName(p.spell)
    if n then return n end
    return p and p.names and (DE and p.names[2] or p.names[1]) or key
end
local function RecipeIcon(key, r, pid)
    local t = ItemIcon(pid)
    if t then return t end
    local T = C_TradeSkillUI
    if r.recipeID and T and T.GetRecipeInfo then
        local ok, info = pcall(T.GetRecipeInfo, r.recipeID)
        if ok and info and info.icon then return info.icon end
    end
    return FK().ProfIcon(key) or "Interface\\Icons\\INV_Misc_QuestionMark"
end
-- skill colour at the current skill from the recipe data, else what the profession window said
local function KindAt(d, rank, fallback)
    if d and d[6] and d[7] and d[8] then
        if rank < d[6] then return "optimal" elseif rank < d[7] then return "medium"
        elseif rank < d[8] then return "easy" end
        return "trivial"
    end
    return fallback
end

------------------------------------------------------------
-- Live auction house: quantity and price of single items (modern auction house).
-- Only the materials you must buy, of the recipes near the top, one query at a time.
------------------------------------------------------------
local live = {}       -- itemID -> { t = time(), tiers = { { price, qty } }, qty = total, fail = bool }
local queue, queued = {}, {}
local pending
local AHAPI = C_AuctionHouse and C_AuctionHouse.SendSearchQuery and C_AuctionHouse.MakeItemKey and true or false

local function AHOpen() return ns.AHOpen and ns.AHOpen() or false end
local function LiveGet(id)
    local e = live[id]
    if e and time() - e.t < LIVE_TTL then return e end
end
-- real cost of n pieces from the cheapest auctions; qty = what is on offer in total
local function LiveCost(id, n)
    local e = LiveGet(id)
    if not e or e.fail then return nil end
    local left, cost = n, 0
    for _, t in ipairs(e.tiers) do
        if left <= 0 then break end
        local take = math.min(left, t[2])
        cost = cost + take * t[1]
        left = left - take
    end
    return cost, e.qty, left > 0, e
end
local function Queue(id)
    if not AHAPI or not id or queued[id] or LiveGet(id) then return end
    if #queue >= 24 then return end
    queued[id] = true
    queue[#queue + 1] = id
end
local function Store(id, tiers)
    table.sort(tiers, function(a, b) return a[1] < b[1] end)
    local qty = 0
    for _, t in ipairs(tiers) do qty = qty + t[2] end
    live[id] = { t = time(), tiers = tiers, qty = qty }
    queued[id] = nil
    pending = nil
end
local function Pump()
    if pending then
        if GetTime() - pending.t > 4 then
            -- no answer: no data (not "missing in the AH")
            live[pending.id] = { t = time(), tiers = {}, qty = 0, fail = true }
            queued[pending.id] = nil
            pending = nil
        else
            return
        end
    end
    if #queue == 0 or not AHOpen() then return end
    local CA = C_AuctionHouse
    if CA.IsThrottledMessageSystemReady and not CA.IsThrottledMessageSystemReady() then return end
    local id = table.remove(queue, 1)
    local okK, key = pcall(CA.MakeItemKey, id)
    if not okK or not key then queued[id] = nil; return end
    local sorts = { { sortOrder = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price or 0, reverseSort = false } }
    pending = { id = id, key = key, t = GetTime() }
    if not pcall(CA.SendSearchQuery, key, sorts, false) then
        queued[id] = nil
        pending = nil
    end
end
WB.LiveCost = LiveCost

------------------------------------------------------------
-- What one recipe needs and brings, at the current skill
------------------------------------------------------------
local function Analyze(key, r, rank, products)
    local RDP = FK().Recipes()
    local d = r.recipeID and RDP[key] and RDP[key][r.recipeID]
    local kind = KindAt(d, rank, r.kind)
    local chance = FK().SkillChance(d, rank, kind)
    local Source = ns.Gather and ns.Gather.Source
    local x = { key = key, r = r, d = d, kind = kind, chance = chance, mats = {},
        cost = 0, unknown = false, missKinds = 0, needAH = false, short = false, live = false }
    x.pid = FK().LinkID(r.link)
    for _, rg in ipairs(r.reagents or {}) do
        local id = rg.ids and rg.ids[1]
        if id then
            local have = 0
            for _, i in ipairs(rg.ids) do have = have + FK().BagCount(i) end
            local missing = math.max(0, rg.need - have)
            local src = Source and Source(id) or "ah"
            if src ~= "gather" and products[id] then src = "make" end
            local vend, ah = FK().VendorPrice(id), FK().AuctionPrice(id)
            local m = { id = id, name = ItemName(id) or rg.name or ("item " .. id), need = rg.need,
                have = have, missing = missing, ah = ah }
            if src == "gather" then
                m.src, m.each = "gather", 0
            elseif ns.VENDOR and ns.VENDOR[id] and vend then
                m.src, m.each = "vendor", vend
            elseif src == "make" then
                m.src, m.each = "make", ah
            elseif ah then
                m.src, m.each = "ah", ah
            elseif vend then
                m.src, m.each = "vendor", vend
            else
                m.src = "ah"
            end
            if missing > 0 then
                x.missKinds = x.missKinds + 1
                if m.src == "ah" or m.src == "make" then
                    x.needAH = true
                    local lc, qty, short, e = LiveCost(id, missing)
                    if e then
                        m.live, m.liveQty, m.short = true, qty, short
                        x.live = true
                        if short then x.short = true end
                        if lc and qty > 0 then
                            -- what is on offer at its real price, the rest at the scan price
                            local rest = math.max(0, missing - qty)
                            m.buy = lc + rest * (m.each or 0)
                            m.liveEach = math.floor(lc / math.min(missing, qty) + 0.5)
                        end
                    end
                end
                if not m.buy then
                    if m.each then m.buy = m.each * missing else x.unknown = true end
                end
                x.cost = x.cost + (m.buy or 0)
            end
            x.mats[#x.mats + 1] = m
        end
    end
    x.make = FK().Craftable(r) or 0
    local p = FK().CalcProfit(r)
    if p then
        x.profit, x.sell, x.profitUnknown, x.income = p.profit, p.sell, p.unknown, p.income
    end
    x.vendorSell = VendorSell(x.pid)
    if chance > 0 then
        x.perPoint = x.cost / chance
        -- recommended: what a point really costs once the item is sold again
        x.net = (x.cost - math.max(0, x.profit or 0)) / chance
    end
    return x
end

local MODES = { "best", "skill", "gold", "easy", "raw" }
local MODE_LABEL = {
    best = TX("Recommended", "Empfohlen"), skill = TX("Skill up", "Skillen"),
    gold = TX("Gold", "Gold"), easy = TX("Easy", "Einfach"), raw = TX("Materials", "Materialien"),
}
local MODE_TIP = {
    best = TX("Skill points first, at what a point really costs once you sell the item again. Then what makes gold.",
        "Zuerst Skillpunkte, zu dem, was ein Punkt wirklich kostet, wenn du das Ding wieder verkaufst. Danach, was Gold bringt."),
    skill = TX("Only recipes that still give skill points, the cheapest point first.",
        "Nur Rezepte, die noch Skillpunkte bringen, der billigste Punkt zuerst."),
    gold = TX("Profit at the auction house after the 5 % cut. Materials you gather yourself cost nothing.",
        "Gewinn im Auktionshaus nach 5 % Gebühr. Selbst gesammelte Materialien kosten nichts."),
    easy = TX("Fewest materials missing first: everything in your bags, then vendor only, then the auction house.",
        "Am wenigsten fehlende Materialien zuerst: alles in den Taschen, dann nur Händler, dann Auktionshaus."),
    raw = TX("Herbs, ore, stone, leather, fish and cloth in your bags with their AH value, and whether crafting them pays more.",
        "Kräuter, Erz, Stein, Leder, Fisch und Stoff in deinen Taschen mit AH-Wert, und ob Verarbeiten mehr bringt."),
}

-- cloth drops for everyone (Linen, Wool, Silk, Mageweave, Runecloth, Felcloth)
local CLOTH = { 2589, 2592, 4306, 4338, 14047, 14256 }
local AH_CUT = 0.95
-- what one piece of an item is worth when crafted: best recipe that uses it
-- (sale after the cut, minus the other materials at AH or vendor price, divided by the amount)
local function UseValue(id, all)
    local out = {}
    for _, x in ipairs(all) do
        if x.income then
            local need, others = 0, 0
            for _, m in ipairs(x.mats) do
                if m.id == id then need = need + m.need
                else others = others + (m.ah or m.each or 0) * m.need end
            end
            if need > 0 then
                out[#out + 1] = { x = x, per = (x.income - others) / need }
            end
        end
    end
    table.sort(out, function(a, b) return a.per > b.per end)
    return out
end

------------------------------------------------------------
-- The one product that pays most when you simply sell it to a vendor, and the one that pays most
-- at the auction house (28 Dec 2026, Andreas). Everything counts here: what you must buy at the
-- cheapest price (vendor, AH, or made yourself from its materials), and what you own at what
-- selling it would bring. So silk that sells better raw is not turned into trousers.
------------------------------------------------------------
do
    local FANTASY = 10 -- single goods (armor, weapons, bags) offered at more than this times the vendor's price
    local products, memo
    local yields = {}
    local function Yield(r)
        local id = r.recipeID
        if not id then return 1 end
        if yields[id] then return yields[id] end
        local T, n = C_TradeSkillUI, nil
        if T and T.GetRecipeSchematic then
            local ok, sch = pcall(T.GetRecipeSchematic, id, false)
            if ok and sch and type(sch.quantityMin) == "number" and sch.quantityMin > 0 then
                n = (sch.quantityMin + (sch.quantityMax or sch.quantityMin)) / 2
            end
        end
        if n then yields[id] = n end
        return n or 1
    end
    local function Waiting(r) -- cooldown, like a transmutation
        local T = C_TradeSkillUI
        if not (r.recipeID and T and T.GetRecipeCooldown) then return false end
        local ok, cd = pcall(T.GetRecipeCooldown, r.recipeID)
        return ok and type(cd) == "number" and cd > 0
    end
    local RecipeCost
    -- n pieces you do not have: cost and how ("vendor", "ah", "make"), nil when they cannot be had now
    local function Get(id, n, seen)
        local vend, ah = FK().VendorPrice(id), FK().AuctionPrice(id)
        local cost, how
        local function Try(c, h) if c and (not cost or c < cost) then cost, how = c, h end end
        if vend and ns.VENDOR and ns.VENDOR[id] then Try(vend * n, "vendor") end
        local lc, _, short, e = LiveCost(id, n)
        if e then
            if lc and not short then Try(lc, "ah") end
        elseif ah then
            Try(ah * n, "ah")
        end
        if not cost and vend then Try(vend * n, "vendor") end
        local p = products[id]
        if p and not seen[id] and not Waiting(p) then
            seen[id] = true
            local y = Yield(p)
            local c = RecipeCost(p, math.ceil(n / y), seen)
            seen[id] = nil
            if c then Try(c * n / (math.ceil(n / y) * y), "make") end
        end
        return cost, how
    end
    -- what one piece you own would bring if you sold it (never more than a new one costs)
    local function Own(id)
        if memo[id] then return memo[id] end
        local v = math.max(VendorSell(id) or 0, (FK().AuctionPrice(id) or 0) * AH_CUT)
        local new = Get(id, 1, {})
        if new and new < v then v = new end
        memo[id] = v
        return v
    end
    -- materials for n crafts; parts = { { id, need, own, cost, how } } for the tooltip
    function RecipeCost(r, n, seen, parts)
        local sum = 0
        for _, rg in ipairs(r.reagents or {}) do
            local id = rg.ids and rg.ids[1]
            if not id then return nil end
            local need, have = rg.need * n, 0
            for _, i in ipairs(rg.ids) do have = have + FK().BagCount(i) end
            local own = math.min(have, need)
            local cost, how = own > 0 and own * Own(id) or 0, nil
            if own < need then
                local c, h = Get(id, need - own, seen)
                if not c then return nil end
                cost, how = cost + c, h
            end
            sum = sum + cost
            if parts then parts[#parts + 1] = { id = id, name = ItemName(id) or rg.name or "?", need = need, own = own, cost = cost, how = how } end
        end
        return sum
    end
    local function Single(id) -- not stackable
        local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        return GII and (select(8, GII(id)) or 1) <= 1
    end
    -- returns two { x, cost, price, income, profit, parts }; when nothing pays, the one that loses
    -- least (profit below 1)
    function WB.BestSale(all)
        products, memo = {}, {}
        local c = FK().Char()
        for _, rec in pairs(c and c.recipes or {}) do
            for _, r in ipairs(rec.list or {}) do
                local id = FK().LinkID(r.link)
                if id and not products[id] and r.reagents and #r.reagents > 0 then products[id] = r end
            end
        end
        local vendor, auction
        for _, x in ipairs(all) do
            if x.pid and not Waiting(x.r) then
                if not x.vendorSell then ItemName(x.pid) end -- not loaded yet: asks the game for it
                local ah = FK().AuctionPrice(x.pid)
                if x.vendorSell then
                    local parts = {}
                    local cost = RecipeCost(x.r, 1, { [x.pid] = true }, parts)
                    if cost then
                        local y = Yield(x.r)
                        local function Better(old, price, cut)
                            local income = price * y * cut
                            local profit = income - cost
                            if not old or profit > old.profit
                                or profit == old.profit and x.r.name < old.x.r.name then
                                return { x = x, cost = cost, price = price, yield = y, income = income, profit = profit, parts = parts }
                            end
                            return old
                        end
                        vendor = Better(vendor, x.vendorSell, 1)
                        if ah and not (Single(x.pid) and ah > x.vendorSell * FANTASY) then
                            auction = Better(auction, ah, AH_CUT)
                        end
                    end
                end
            end
        end
        return vendor, auction
    end
end

local function RawGoods(all)
    local ids, seen, list = {}, {}, {}
    for id in pairs(ns.GATHER or {}) do ids[#ids + 1] = id end
    for _, id in ipairs(CLOTH) do ids[#ids + 1] = id end
    for _, id in ipairs(ids) do
        if not seen[id] then
            seen[id] = true
            local have = FK().BagCount(id)
            if have > 0 then
                local ah = FK().AuctionPrice(id)
                local g = { goods = true, id = id, name = ItemName(id) or ("item " .. id), have = have, ah = ah,
                    value = ah and math.floor(ah * have * AH_CUT + 0.5) or nil, uses = UseValue(id, all) }
                local best = g.uses[1]
                g.craft = best and best.per or nil
                list[#list + 1] = g
            end
        end
    end
    table.sort(list, function(a, b)
        local va, vb = a.value or -1, b.value or -1
        if va ~= vb then return va > vb end
        return a.name < b.name
    end)
    return list
end

local function Less(mode)
    if mode == "skill" then
        return function(a, b)
            if a.short ~= b.short then return b.short end
            if a.unknown ~= b.unknown then return b.unknown end
            if a.perPoint ~= b.perPoint then return a.perPoint < b.perPoint end
            if a.chance ~= b.chance then return a.chance > b.chance end
            return a.r.name < b.r.name
        end
    elseif mode == "gold" then
        return function(a, b)
            if a.short ~= b.short then return b.short end
            if a.profit ~= b.profit then return a.profit > b.profit end
            return a.r.name < b.r.name
        end
    elseif mode == "easy" then
        return function(a, b)
            local ma, mb = a.make > 0, b.make > 0
            if ma ~= mb then return ma end
            if a.short ~= b.short then return b.short end
            if a.missKinds ~= b.missKinds then return a.missKinds < b.missKinds end
            if a.needAH ~= b.needAH then return b.needAH end
            if a.chance ~= b.chance then return a.chance > b.chance end
            if a.cost ~= b.cost then return a.cost < b.cost end
            return a.r.name < b.r.name
        end
    end
    return function(a, b)
        local sa, sb = a.chance > 0, b.chance > 0
        if sa ~= sb then return sa end
        if a.short ~= b.short then return b.short end
        if sa then
            if a.unknown ~= b.unknown then return b.unknown end
            if a.net ~= b.net then return a.net < b.net end
            if (a.make > 0) ~= (b.make > 0) then return a.make > 0 end
            return a.chance > b.chance
        end
        if (a.profit or 0) ~= (b.profit or 0) then return (a.profit or 0) > (b.profit or 0) end
        return a.r.name < b.r.name
    end
end

local function Keep(mode, x)
    if mode == "skill" then return x.chance > 0 end
    if mode == "gold" then return x.profit ~= nil end
    if mode == "easy" then return x.chance > 0 or (x.profit or 0) > 0 or x.make > 0 end
    return x.chance > 0 or (x.profit or 0) > 0
end

-- for the overview (Overview.lua): how many recipes of a profession still give skill points,
-- and the cheapest point
function WB.Summary(key)
    local c = FK().Char()
    local rec = c and c.recipes and c.recipes[key]
    if not rec then return 0, nil end
    local pr = c.profs[key]
    local rank = pr and pr.rank or 0
    local products = FK().MyProducts()
    local less = Less("skill")
    local n, best = 0, nil
    for _, r in ipairs(rec.list or {}) do
        if r.reagents and #r.reagents > 0 then
            local x = Analyze(key, r, rank, products)
            if x.chance > 0 then
                n = n + 1
                if not best or less(x, best) then best = x end
            end
        end
    end
    return n, best
end

------------------------------------------------------------
-- window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitWorkbench", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
-- docked at the profession window it stays put (like the Fieldkit window)
f:SetScript("OnDragStart", function(self) if not self.docked then self:StartMoving() end end)
f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if self.docked then return end
    local p, _, rp, x, y = self:GetPoint()
    S().wbPos = { p, rp, x, y }
end)
f:Hide()
tinsert(UISpecialFrames, "FieldkitWorkbench")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)
if ns.HelpButton then ns.HelpButton(f, "workbench"):SetPoint("RIGHT", close, "LEFT", -2, 0) end
if ns.HomeButton then ns.HomeButton(f):SetPoint("RIGHT", close, "LEFT", -24, 0) end
-- 23 Dec 2026 (Andreas): what can I make that helps my other characters (Upgrades.lua)
local upBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
upBtn:SetSize(100, 22)
upBtn:SetPoint("TOPLEFT", 18, -13)
upBtn:SetText("Upgrades")
upBtn:SetScript("OnClick", function() if ns.Upgrades then ns.Upgrades.Toggle() end end)

local function Tip(w, head, text, extra)
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(head, 1, 1, 1)
        if text then GameTooltip:AddLine(text, 1, 0.82, 0, true) end
        if extra then GameTooltip:AddLine(extra, 0.5, 0.75, 1, true) end
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end

-- status line at the bottom: price source, age, live AH
local status = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
status:SetPoint("BOTTOMLEFT", 22, 18)
status:SetJustifyH("LEFT")

local state = { key = nil, mode = "best", sel = nil, offset = 0 }
local rows, cards, profBtns, modeBtns = {}, {}, {}, {}
local list = {}          -- analysed recipes of the chosen profession, sorted
local picks = {}         -- cheapest skill point and easiest
local Refresh            -- set below
local ShowDetail         -- set below

------------------------------------------------------------
-- profession buttons, below them the mode buttons (17 Dec 2026, Andreas: side by side they
-- overlapped on a character with every profession)
------------------------------------------------------------
local function CraftKeys()
    local c = FK().Char()
    local out = {}
    for _, key in ipairs(D.ORDER) do
        local rec, pr = c and c.recipes and c.recipes[key], c and c.profs and c.profs[key]
        if rec and rec.list and #rec.list > 0 and pr then
            local any = false
            for _, r in ipairs(rec.list) do if r.reagents and #r.reagents > 0 then any = true; break end end
            if any then out[#out + 1] = key end
        end
    end
    return out
end

local function MakeProfButtons()
    for _, b in ipairs(profBtns) do b:Hide() end
    local keys = CraftKeys()
    -- 13 Dec 2026 (Andreas): "All" first, every profession in one list
    if #keys > 1 then table.insert(keys, 1, "all") end
    local c = FK().Char()
    local x = 22
    for i, key in ipairs(keys) do
        local b = profBtns[i]
        if not b then
            b = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
            b:SetHeight(26)
            if b.SetBackdrop then
                b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
            end
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetSize(20, 20); b.icon:SetPoint("LEFT", 3, 0)
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            b.text:SetPoint("LEFT", b.icon, "RIGHT", 5, 0)
            b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
            b:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:SetText(self.tip or "", 1, 1, 1)
                GameTooltip:Show()
                ns.ProfSwitch.Cover(self, f, self.key, WB.Choose, self.tip)
            end)
            b:SetScript("OnLeave", GameTooltip_Hide)
            b:SetScript("OnClick", function(self) WB.Choose(self.key) end)
            profBtns[i] = b
        end
        b.key = key
        if key == "all" then
            b.icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_10")
            b.text:SetText(state.key == "all" and TX("All professions", "Alle Berufe") or TX("All", "Alle"))
            b.tip = TX("All professions in one list", "Alle Berufe in einer Liste")
        else
            local pr = c.profs[key]
            b.icon:SetTexture(FK().ProfIcon(key) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local rk = (pr.rank or 0) .. "/" .. (pr.max or 0)
            b.text:SetText(ProfName(key) .. "  " .. GREY .. rk .. "|r")
            b.short = GREY .. rk .. "|r"
            b.tip = ProfName(key) .. "  " .. rk
        end
        b:Show()
    end
    -- a row of its own: every profession with its name; only if that gets too wide, the ones
    -- that are not chosen show icon and skill alone
    local function Wide()
        local w = -6
        for i = 1, #keys do w = w + profBtns[i].text:GetStringWidth() + 42 end
        return w
    end
    if Wide() > W - 44 then
        for i = 1, #keys do
            local b = profBtns[i]
            if b.key ~= "all" and b.key ~= state.key then b.text:SetText(b.short) end
        end
    end
    for i = 1, #keys do
        local b = profBtns[i]
        b:SetWidth(b.text:GetStringWidth() + 36)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", x, -44)
        x = x + b:GetWidth() + 6
    end
    return keys
end

local function UpdateButtons()
    for _, b in ipairs(profBtns) do
        if b:IsShown() and b.SetBackdropColor then
            local on = b.key == state.key
            b:SetBackdropColor(on and 0.23 or 0.1, on and 0.18 or 0.09, on and 0.08 or 0.07, 0.95)
            b:SetBackdropBorderColor(on and 1 or 0.35, on and 0.82 or 0.3, on and 0 or 0.2, 1)
        end
    end
    for _, b in ipairs(modeBtns) do
        local on = b.mode == state.mode
        b:SetBackdropColor(on and 0.23 or 0.1, on and 0.18 or 0.09, on and 0.08 or 0.07, 0.95)
        b:SetBackdropBorderColor(on and 1 or 0.35, on and 0.82 or 0.3, on and 0 or 0.2, 1)
        b.text:SetTextColor(on and 1 or 0.75, on and 0.82 or 0.7, on and 0 or 0.6)
    end
end

local MODE_W = math.floor((W - 44 - (#MODES - 1) * 6) / #MODES)
for i = 1, #MODES do
    local mode = MODES[i]
    local b = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(MODE_W, 26)
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(MODE_LABEL[mode])
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    b.mode = mode
    b:SetPoint("TOPLEFT", 22 + (i - 1) * (MODE_W + 6), -76)
    b:SetScript("OnClick", function()
        state.mode, state.offset = mode, 0
        S().wbMode = mode
        Refresh()
    end)
    Tip(b, MODE_LABEL[mode], MODE_TIP[mode])
    modeBtns[#modeBtns + 1] = b
end

------------------------------------------------------------
-- the recommendations: two for selling (28 Dec 2026), below them skill point and easiest
------------------------------------------------------------
local CARD_W = math.floor((W - 44 - 8) / 2)
local CARD_LABEL = {
    TX("Cheapest skill point", "Billigster Skillpunkt"),
    TX("Easiest", "Am einfachsten"),
}
local function IconBox(parent, size)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(size + 2, size + 2)
    box.border = box:CreateTexture(nil, "BACKGROUND")
    box.border:SetAllPoints()
    box.border:SetColorTexture(0.4, 0.35, 0.25, 1)
    box.icon = box:CreateTexture(nil, "ARTWORK")
    box.icon:SetPoint("TOPLEFT", 1, -1); box.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    box.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    box.count = box:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    box.count:SetPoint("BOTTOMRIGHT", -1, 1)
    return box
end
local function SetIcon(box, tex, id)
    box.icon:SetTexture(tex)
    box.border:SetColorTexture(QColor(Quality(id)))
end

local function Card(w, h, x, y)
    local c = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    c:SetSize(w, h)
    c:SetPoint("TOPLEFT", x, y)
    c:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    c:SetBackdropColor(0.09, 0.07, 0.05, 0.95)
    c:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
    c:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    c.label = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    c:SetScript("OnClick", function(self)
        local x2 = self.x
        if x2 then
            state.sel = x2.r.name; ShowDetail(x2); Refresh()
            WB.SecondClick(self, x2)
        end
    end)
    return c
end
local function Line(c, font)
    local t = c:CreateFontString(nil, "OVERLAY", font)
    t:SetJustifyH("LEFT"); t:SetWordWrap(false)
    return t
end

-- sell to a vendor, sell at the auction house: one product each
for i = 1, 2 do
    local c = Card(CARD_W, 62, 22 + (i - 1) * (CARD_W + 8), -112)
    -- the heading on a strip of its own (28 Dec 2026, Andreas: easier to see), the profession on its right
    local strip = c:CreateTexture(nil, "BORDER")
    strip:SetPoint("TOPLEFT", 4, -4); strip:SetPoint("TOPRIGHT", -4, -4); strip:SetHeight(18)
    strip:SetColorTexture(0.36, 0.27, 0.08, 0.9)
    c.label:SetFontObject("GameFontNormalSmall")
    c.label:SetPoint("LEFT", strip, "LEFT", 7, 0)
    c.head = i == 1 and TX("Most profit: Vendor", "Am meisten Gewinn: Händler")
        or TX("Most profit: Auction house", "Am meisten Gewinn: Auktionshaus")
    c.label:SetText(c.head)
    c.prof = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.prof:SetPoint("RIGHT", strip, "RIGHT", -7, 0)
    c:SetScript("OnClick", function(self)
        local x = self.x
        if x then WB.GoTo(x); Refresh(); WB.SecondClick(self, x) end
    end)
    c.box = IconBox(c, 32)
    c.box:SetPoint("TOPLEFT", 9, -24)
    c.name = Line(c, "GameFontNormal")
    c.name:SetPoint("TOPLEFT", c.box, "TOPRIGHT", 8, -1)
    c.name:SetPoint("RIGHT", -118, 0)
    c.value = Line(c, "GameFontHighlightSmall")
    c.value:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -3)
    c.value:SetPoint("RIGHT", -118, 0)
    c.make = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
    c.make:SetSize(104, 21); c.make:SetPoint("TOPRIGHT", -9, -30)
    c.make:SetScript("OnClick", function() if c.x then WB.MakeBest(c.x) end end)
    Tip(c.make, TX("Make", "Herstellen"),
        TX("Opens the recipe in the profession window. If that is open and everything is in your bags, it makes as many as possible. Shift + click: one.",
            "Öffnet das Rezept im Berufefenster. Ist das schon offen und alles in den Taschen, stellt der Button so viele her wie möglich. Umschalt + Klick: eins."))
    c.make:HookScript("OnEnter", function(self) WB.CoverMake(self, c.x) end)
    c:SetScript("OnEnter", function(self) WB.SaleTip(self, i) end)
    c:SetScript("OnLeave", GameTooltip_Hide)
    WB.sale = WB.sale or {}
    WB.sale[i] = c
end

for i = 1, 2 do
    local c = Card(CARD_W, 28, 22 + (i - 1) * (CARD_W + 8), -178)
    c.box = IconBox(c, 18)
    c.box:SetPoint("LEFT", 8, 0)
    c.label:SetPoint("LEFT", c.box, "RIGHT", 6, 0)
    c.label:SetText(CARD_LABEL[i])
    c.value = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.value:SetPoint("RIGHT", -9, 0)
    c.value:SetJustifyH("RIGHT")
    c.name = Line(c, "GameFontNormalSmall")
    c.name:SetPoint("LEFT", c.label, "RIGHT", 8, 0)
    c.name:SetPoint("RIGHT", c.value, "LEFT", -6, 0)
    cards[i] = c
end

-- show a recipe that may belong to another profession than the chosen one
function WB.GoTo(x)
    if state.key ~= "all" and state.key ~= x.key then
        state.key, state.offset = x.key, 0
        S().wbProf = x.key
    end
    if state.mode == "raw" then state.mode = "best"; S().wbMode = "best" end
    state.sel = x.r.name
    ShowDetail(x)
end

function WB.SaleTip(c, i)
    local b = c.best
    GameTooltip:SetOwner(c, "ANCHOR_BOTTOM")
    if not b then
        GameTooltip:SetText(c.head, 1, 1, 1)
        GameTooltip:AddLine(TX("No recipe can be worked out: a price is missing (scan once at the auction house).",
            "Kein Rezept lässt sich ausrechnen: Es fehlt ein Preis (einmal im Auktionshaus scannen)."), 1, 0.82, 0, true)
        GameTooltip:Show()
        return
    end
    GameTooltip:SetText(b.x.r.name, 1, 1, 1)
    local HOW = { vendor = TX("vendor", "Händler"), ah = "AH", make = TX("make it", "selbst herstellen") }
    for _, p in ipairs(b.parts) do
        local from = p.how and HOW[p.how]
        if p.own > 0 then
            local mine = p.own .. TX(" in your bags", " in Taschen")
            from = from and (mine .. ", " .. from) or mine
        end
        GameTooltip:AddDoubleLine(p.need .. "x " .. p.name .. " |cff9d9d9d(" .. from .. ")|r", Money(p.cost), 1, 1, 1, 1, 1, 1)
    end
    GameTooltip:AddDoubleLine(TX("Materials", "Material"), Money(b.cost), 1, 0.82, 0, 1, 1, 1)
    local n = b.yield ~= 1 and (" (" .. b.yield .. "x)") or ""
    GameTooltip:AddDoubleLine((i == 1 and TX("Vendor pays", "Händler zahlt") or TX("AH after the 5 % cut", "AH nach 5 % Gebühr")) .. n,
        Money(b.income), 1, 0.82, 0, 1, 1, 1)
    if b.profit >= 1 then
        GameTooltip:AddDoubleLine(TX("Profit", "Gewinn"), "+" .. Money(b.profit), 1, 0.82, 0, 0.25, 1, 0.25)
    else
        GameTooltip:AddDoubleLine(TX("Loss", "Verlust"), "-" .. Money(-b.profit), 1, 0.82, 0, 1, 0.5, 0.25)
        GameTooltip:AddLine(TX("Right now nothing you can make brings a profit here. This one comes closest.",
            "Gerade bringt hier nichts, was du herstellen kannst, einen Gewinn. Das hier kommt am nächsten heran."), 1, 0.82, 0, true)
    end
    if i == 2 then
        local age = FK().PriceAge(b.x.pid)
        if age then GameTooltip:AddLine(age, 0.6, 0.6, 0.6) end
        GameTooltip:AddLine(TX("The price is what sellers ask. Nobody knows whether somebody buys it.",
            "Der Preis ist, was Verkäufer verlangen. Ob es jemand kauft, weiß niemand."), 0.6, 0.6, 0.6, true)
    end
    GameTooltip:AddLine(TX("Materials you own count at what selling them would bring.",
        "Eigenes Material zählt mit dem, was es beim Verkauf bringen würde."), 0.6, 0.6, 0.6, true)
    GameTooltip:AddLine(TX("Click: show the recipe on the right. Double-click: open it.",
        "Klick: Rezept rechts zeigen. Doppelklick: Rezept öffnen."), 0.5, 0.75, 1, true)
    GameTooltip:Show()
end

------------------------------------------------------------
-- the list
------------------------------------------------------------
local head = CreateFrame("Frame", nil, f)
head:SetPoint("TOPLEFT", 18, TOP)
head:SetSize(LIST_W, 16)
local function HeadText(text, x, w, justify)
    local t = head:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    t:SetPoint("LEFT", x, 0)
    t:SetWidth(w)
    t:SetJustifyH(justify or "RIGHT")
    t:SetText(text)
    return t
end
local headName = HeadText(TX("Recipe", "Rezept"), 34, 160, "LEFT")
local headChance = HeadText(TX("Chance", "Chance"), LIST_W - 196, 50)
local headCost = HeadText(TX("To buy", "Einkauf"), LIST_W - 142, 64)
local headLast = HeadText("", LIST_W - 74, 64)
local headLine = f:CreateTexture(nil, "ARTWORK")
headLine:SetPoint("TOPLEFT", 18, TOP - 17); headLine:SetSize(LIST_W, 1)
headLine:SetColorTexture(1, 0.82, 0, 0.4)

local listFrame = CreateFrame("Frame", nil, f)
listFrame:SetPoint("TOPLEFT", 18, TOP - 20)
listFrame:SetSize(LIST_W, H + TOP - 20 - 40)
listFrame:EnableMouseWheel(true)
local NROWS = math.floor((H + TOP - 20 - 40) / ROW_H)

local empty = listFrame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
empty:SetPoint("TOPLEFT", 10, -12); empty:SetPoint("RIGHT", -10, 0)
empty:SetJustifyH("LEFT")

local slider = CreateFrame("Slider", nil, f)
slider:SetOrientation("VERTICAL")
slider:SetPoint("TOPLEFT", listFrame, "TOPRIGHT", 2, 0)
slider:SetPoint("BOTTOMLEFT", listFrame, "BOTTOMRIGHT", 2, 0)
slider:SetWidth(8)
local track = slider:CreateTexture(nil, "BACKGROUND")
track:SetAllPoints(); track:SetColorTexture(0, 0, 0, 0.5)
slider:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
local thumb = slider:GetThumbTexture()
thumb:SetSize(8, 40); thumb:SetVertexColor(1, 0.82, 0, 0.6)
slider:SetMinMaxValues(0, 0)
slider:SetValueStep(1)
slider:SetObeyStepOnDrag(true)
slider:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v + 0.5)
    if v ~= state.offset then state.offset = v; WB.FillRows() end
end)
listFrame:SetScript("OnMouseWheel", function(_, delta)
    local _, max = slider:GetMinMaxValues()
    slider:SetValue(math.max(0, math.min(max, state.offset - delta * 3)))
end)

local function ColText(row, x, w)
    local t = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t:SetPoint("LEFT", x, 0); t:SetWidth(w); t:SetJustifyH("RIGHT")
    return t
end

local function CostText(x)
    if x.missKinds == 0 then return GREEN .. TX("bags", "Taschen") .. "|r" end
    if x.cost == 0 and not x.unknown then return GREEN .. TX("free", "frei") .. "|r" end
    local c = x.short and RED or (x.unknown and ORANGE or GOLD)
    return c .. Money(x.cost) .. (x.unknown and "+" or "") .. "|r"
end
local function LastText(x)
    if state.mode == "gold" then
        if not x.profit then return GREY .. "-|r" end
        return (x.profit >= 0 and GREEN .. "+" or RED .. "-") .. Money(math.abs(x.profit)) .. "|r"
    elseif state.mode == "easy" then
        if x.make > 0 then return GREEN .. x.make .. "x|r" end
        return (x.needAH and GOLD or "|cffffffff") .. x.missKinds .. "|r"
    end
    if x.chance <= 0 then
        if x.profit then return GREEN .. "+" .. Money(x.profit) .. "|r" end
        return GREY .. "-|r"
    end
    local v = state.mode == "best" and x.net or x.perPoint
    if v <= 0 then return GREEN .. (v < 0 and ("+" .. Money(-v)) or TX("free", "frei")) .. "|r" end
    return GOLD .. Money(v) .. (x.unknown and "+" or "") .. "|r"
end

for i = 1, NROWS do
    local row = CreateFrame("Button", nil, listFrame)
    row:SetSize(LIST_W, ROW_H)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints(); row.sel:SetColorTexture(1, 0.82, 0, 0.12)
    row.line = row:CreateTexture(nil, "BACKGROUND", nil, -1)
    row.line:SetPoint("BOTTOMLEFT"); row.line:SetPoint("BOTTOMRIGHT"); row.line:SetHeight(1)
    row.line:SetColorTexture(1, 1, 1, 0.05)
    row.box = IconBox(row, 22)
    row.box:SetPoint("LEFT", 4, 0)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.name:SetPoint("LEFT", row.box, "RIGHT", 6, 0)
    row.name:SetWidth(LIST_W - 256); row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)
    row.prof = row:CreateTexture(nil, "ARTWORK")
    row.prof:SetSize(14, 14); row.prof:SetPoint("LEFT", LIST_W - 218, 0)
    row.chance = ColText(row, LIST_W - 196, 50)
    row.cost = ColText(row, LIST_W - 142, 64)
    row.last = ColText(row, LIST_W - 74, 64)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        local x = self.x
        if not x then return end
        if x.goods then
            if IsModifiedClick and IsModifiedClick("CHATLINK") then
                if ns.AHSearch and ns.AHSearch(x.id) then return end
            end
            state.selGoods = x.id
            WB.ShowGoods(x)
            WB.FillRows()
            return
        end
        if button == "RightButton" then
            if ns.Gather and ns.Gather.TogglePin then ns.Gather.TogglePin(x.key, x.r.name) end
            Refresh()
            return
        end
        if IsModifiedClick and IsModifiedClick("CHATLINK") and x.r.link and ChatEdit_InsertLink then
            ChatEdit_InsertLink(x.r.link)
            return
        end
        state.sel = x.r.name
        ShowDetail(x)
        WB.FillRows()
        WB.SecondClick(self, x)
    end)
    row:SetScript("OnEnter", function(self)
        local x = self.x
        if not x then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if x.goods then
            pcall(GameTooltip.SetItemByID, GameTooltip, x.id)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("|cff8fbf5aFieldkit|r")
            local age = FK().PriceAge(x.id)
            if age then GameTooltip:AddLine(age, 0.6, 0.6, 0.6) end
            GameTooltip:AddLine(TX("Click: details. Shift + click: search at the auction house.",
                "Klick: Details. Umschalt + Klick: im Auktionshaus suchen."), 0.5, 0.75, 1, true)
            GameTooltip:Show()
            return
        end
        if x.r.link then pcall(GameTooltip.SetHyperlink, GameTooltip, x.r.link) else GameTooltip:SetText(x.r.name) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cff8fbf5aFieldkit|r")
        GameTooltip:AddLine(TX("Click: details. Double-click: open the recipe in the profession window. Right-click: gathering list. Shift + click: link in chat.",
            "Klick: Details. Doppelklick: Rezept im Berufefenster öffnen. Rechtsklick: Sammelliste. Umschalt + Klick: Link in den Chat."), 0.5, 0.75, 1, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    rows[i] = row
end

function WB.FillRows()
    local max = math.max(0, #list - NROWS)
    slider:SetMinMaxValues(0, max)
    if state.offset > max then state.offset = max end
    slider:SetShown(max > 0)
    local tracked = FK().TrackedSet and FK().TrackedSet() or {}
    for i, row in ipairs(rows) do
        local x = list[state.offset + i]
        row.x = x
        row.prof:SetShown(x ~= nil and not x.goods and state.key == "all")
        if x and x.goods then
            local q = Quality(x.id)
            local r, g, b = QColor(q)
            row.name:SetText(x.name)
            row.name:SetTextColor(r, g, b)
            SetIcon(row.box, ItemIcon(x.id), x.id)
            row.box.count:SetText(x.have)
            row.chance:SetText(x.have .. "x")
            row.cost:SetText(x.ah and (GOLD .. Money(x.ah) .. "|r") or (GREY .. "-|r"))
            local better = x.craft and x.ah and x.craft > x.ah * AH_CUT
            row.last:SetText(x.value and ((better and ORANGE or GREEN) .. Money(x.value) .. "|r") or (GREY .. "-|r"))
            row.sel:SetShown(state.selGoods == x.id)
            row:Show()
        elseif x then
            row.name:SetTextColor(1, 0.82, 0)
            if state.key == "all" then row.prof:SetTexture(FK().ProfIcon(x.key)) end
            local color = D.DIFF_COLOR[x.kind] or "ffffff"
            local mark = (x.r.recipeID and tracked[x.r.recipeID]) and (GOLD .. "* |r") or ""
            row.name:SetText(mark .. "|cff" .. color .. x.r.name .. "|r")
            SetIcon(row.box, RecipeIcon(x.key, x.r, x.pid), x.pid)
            row.box.count:SetText(x.make > 0 and x.make or "")
            row.chance:SetText(x.chance > 0 and (math.floor(x.chance * 100 + 0.5) .. " %") or (GREY .. "-|r"))
            row.cost:SetText(CostText(x))
            row.last:SetText(LastText(x))
            row.sel:SetShown(state.sel == x.r.name)
            row:Show()
        else
            row:Hide()
        end
    end
    empty:SetShown(#list == 0)
end

------------------------------------------------------------
-- detail panel (right)
------------------------------------------------------------
local DX = 18 + LIST_W + 18
local DW = W - DX - 22
local panel = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
panel:SetPoint("TOPLEFT", DX, TOP)
panel:SetSize(DW, H + TOP - 38)
panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
panel:SetBackdropColor(0.07, 0.06, 0.04, 0.9)
panel:SetBackdropBorderColor(0.5, 0.42, 0.25, 1)

local pBox = IconBox(panel, 38)
pBox:SetPoint("TOPLEFT", 10, -10)
pBox:EnableMouse(true)
local pName = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
pName:SetPoint("TOPLEFT", pBox, "TOPRIGHT", 8, -2)
pName:SetPoint("RIGHT", -10, 0)
pName:SetJustifyH("LEFT"); pName:SetWordWrap(false)
local pSub = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pSub:SetPoint("TOPLEFT", pName, "BOTTOMLEFT", 0, -4)
pSub:SetPoint("RIGHT", -10, 0)
pSub:SetJustifyH("LEFT"); pSub:SetWordWrap(false)
local pHint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisable")
pHint:SetPoint("TOPLEFT", 12, -14); pHint:SetPoint("RIGHT", -12, 0)
pHint:SetJustifyH("LEFT")
pHint:SetText(TX("Pick a recipe on the left.", "Wähle links ein Rezept."))

local matHead = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
matHead:SetPoint("TOPLEFT", 12, -58)
matHead:SetText(TX("Materials", "Materialien"))

local MAT_W = math.floor((DW - 24) / 2)
local matCells = {}
local SRC_TEXT = {
    gather = TX("gather it yourself", "selbst sammeln"),
    make = TX("make it yourself", "selbst herstellen"),
}
for i = 1, 8 do
    local c = CreateFrame("Button", nil, panel)
    c:SetSize(MAT_W, 38)
    c:SetPoint("TOPLEFT", 12 + ((i - 1) % 2) * (MAT_W + 2), -74 - math.floor((i - 1) / 2) * 40)
    c.box = IconBox(c, 32)
    c.box:SetPoint("LEFT", 0, 0)
    c.box.count:SetFontObject("NumberFontNormalSmall")
    c.name = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.name:SetPoint("TOPLEFT", c.box, "TOPRIGHT", 5, -2)
    c.name:SetPoint("RIGHT", -2, 0)
    c.name:SetJustifyH("LEFT"); c.name:SetWordWrap(false)
    c.src = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.src:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -3)
    c.src:SetPoint("RIGHT", -2, 0)
    c.src:SetJustifyH("LEFT"); c.src:SetWordWrap(false)
    c.way = c:CreateTexture(nil, "OVERLAY") -- where a click leads (25 Dec 2026)
    c.way:SetSize(13, 13); c.way:SetPoint("BOTTOMRIGHT", -4, 3)
    c.way:Hide()
    c:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    c:SetScript("OnEnter", function(self)
        local u = self.gx
        if u then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if u.x.r.link then pcall(GameTooltip.SetHyperlink, GameTooltip, u.x.r.link) else GameTooltip:SetText(u.x.r.name) end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("|cff8fbf5aFieldkit|r")
            GameTooltip:AddDoubleLine(TX("Worth per piece crafted", "Wert pro Stück verarbeitet"), Money(u.per), 1, 0.82, 0, 1, 1, 1)
            GameTooltip:AddLine(TX("Sale after the cut minus the other materials, divided by how many you need.",
                "Verkauf nach Gebühr minus die anderen Materialien, geteilt durch die benötigte Menge."), 0.6, 0.6, 0.6, true)
            GameTooltip:AddLine(TX("Click: show this recipe.", "Klick: dieses Rezept zeigen."), 0.5, 0.75, 1, true)
            GameTooltip:Show()
            return
        end
        local m = self.m
        if not m then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetItemByID, GameTooltip, m.id)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cff8fbf5aFieldkit|r")
        GameTooltip:AddDoubleLine(TX("You have", "Du hast"), m.have .. " / " .. m.need, 1, 0.82, 0, 1, 1, 1)
        if m.live then
            GameTooltip:AddDoubleLine(TX("Auction house now", "Auktionshaus jetzt"),
                m.liveQty > 0 and (m.liveQty .. TX(" pcs", " Stk")) or TX("none", "keine"), 1, 0.82, 0, 1, 1, 1)
        end
        if m.ah then
            local age = FK().PriceAge(m.id)
            GameTooltip:AddDoubleLine(TX("Scan price", "Scan-Preis"), Money(m.ah), 1, 0.82, 0, 1, 1, 1)
            if age then GameTooltip:AddLine(age, 0.6, 0.6, 0.6) end
        end
        if m.src == "vendor" then
            GameTooltip:AddLine(TX("Click: Arrow to the nearest vendor.", "Klick: Richtungspfeil zum nächsten Händler."), 0.5, 0.75, 1, true)
        elseif self.goes then
            GameTooltip:AddLine(ns.Hunt.WayText(self.goes), 0.5, 0.75, 1, true)
        end
        GameTooltip:AddLine(TX("Shift + click: search at the auction house (or link in chat).",
            "Umschalt + Klick: im Auktionshaus suchen (oder Link in den Chat)."), 0.5, 0.75, 1, true)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", GameTooltip_Hide)
    c:SetScript("OnClick", function(self)
        local u = self.gx
        if u then
            state.key, state.mode, state.sel, state.offset = u.x.key, "gold", u.x.r.name, 0
            S().wbProf, S().wbMode = u.x.key, "gold"
            Refresh()
            return
        end
        local m = self.m
        if not m then return end
        if IsModifiedClick and IsModifiedClick("CHATLINK") then
            if ns.AHSearch and ns.AHSearch(m.id) then return end
            local _, link = (C_Item and C_Item.GetItemInfo or GetItemInfo)(m.id)
            if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
            return
        end
        if m.src == "vendor" and ns.Gather and ns.Gather.NearestVendor then
            local way = ns.Gather.NearestVendor(m.id)
            if way then
                FK().SetWaypoint({ map = way.map, x = way.x, y = way.y, name = way.name,
                    title = (ns.L and ns.L.VENDOR_TITLE) or TX("Vendor", "Händler"), icon = ItemIcon(m.id) })
                FK().Print(TX("Arrow to %s (%s).", "Richtungspfeil zu %s (%s)."):format(way.name or "?", m.name))
            else
                FK().Print(TX("No vendor known for %s.", "Kein Händler für %s bekannt."):format(m.name))
            end
        elseif self.goes then
            ns.Hunt.Click(m.id, self.goes == "make" and "make" or nil, self.make)
        end
    end)
    c:Hide()
    matCells[i] = c
end

-- summary
local sumTop = -74 - 4 * 40 - 6
local sumLine = panel:CreateTexture(nil, "ARTWORK")
sumLine:SetPoint("TOPLEFT", 12, sumTop); sumLine:SetPoint("TOPRIGHT", -12, sumTop); sumLine:SetHeight(1)
sumLine:SetColorTexture(1, 0.82, 0, 0.35)
local sums = {}
for i = 1, 5 do
    local l = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    l:SetPoint("TOPLEFT", 12, sumTop - 6 - (i - 1) * 15)
    l:SetJustifyH("LEFT")
    local r = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r:SetPoint("TOPRIGHT", -12, sumTop - 6 - (i - 1) * 15)
    r:SetJustifyH("RIGHT")
    sums[i] = { l = l, r = r }
end

-- buttons
local function PanelButton(text, w)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(w, 22)
    b:SetText(text)
    return b
end
local openBtn = PanelButton(TX("Open recipe", "Rezept öffnen"), math.floor((DW - 28) / 2))
openBtn:SetPoint("BOTTOMLEFT", 12, 12)
local pinBtn = PanelButton(TX("Gathering list", "Sammelliste"), math.floor((DW - 28) / 2))
pinBtn:SetPoint("BOTTOMRIGHT", -12, 12)
Tip(openBtn, TX("Open recipe", "Rezept öffnen"),
    TX("Shows the recipe on the right page of the profession window.", "Zeigt das Rezept rechts im Berufefenster."))
Tip(pinBtn, TX("Gathering list", "Sammelliste"),
    TX("Put the recipe on the gathering list or take it off (also Blizzard's \"Track recipe\").",
        "Setzt das Rezept auf die Sammelliste oder nimmt es herunter (auch Blizzards \"Rezept listen\")."))

local cur        -- the recipe shown on the right

------------------------------------------------------------
-- "Open recipe" in another profession (13 Dec 2026, Andreas): e.g. Mining is open after
-- smelting and the recipe is Tailoring. Switching the profession casts its spell, which only a
-- real click on a secure button may do. So an invisible secure button lies over "Open recipe"
-- whenever the open profession is the wrong one: the click switches, then the recipe opens.
-- It belongs to UIParent (the workbench stays a normal window) and is never shown in combat.
------------------------------------------------------------
local switchTo         -- { key, id, name, t } waiting for the profession window to switch
local secure = CreateFrame("Button", "FieldkitWorkbenchOpen", UIParent, "SecureActionButtonTemplate")
secure:RegisterForClicks("AnyUp", "AnyDown")
secure:SetHighlightTexture("Interface\\Buttons\\UI-Panel-Button-Highlight", "ADD")
secure:Hide()

local function OpenNow(x)
    if not FK().OpenRecipe(x.r.recipeID, x.r.name) then
        FK().Print(TX("Open the profession window for %s first.", "Öffne zuerst das Berufefenster für %s."):format(ProfName(x.key)))
    end
end
local function NeedSwitch(x)
    local PF = _G.ProfessionsFrame
    local shown = PF and PF:IsShown()
    return not (shown and FK().OpenProfKey() == x.key)
end
-- the button on the two selling cards (28 Dec 2026)
function WB.MakeBest(x)
    WB.GoTo(x)
    Refresh()
    if InCombatLockdown() then
        FK().Print(TX("Not in combat.", "Im Kampf geht das nicht."))
        return
    end
    if NeedSwitch(x) then -- only the secure button on the right may switch the profession
        FK().Print(TX("Click \"Open recipe\" on the right first, it opens %s.",
            "Klicke zuerst rechts auf \"Rezept öffnen\", das öffnet %s."):format(ProfName(x.key)))
        return
    end
    OpenNow(x)
    local n = FK().Craftable(x.r) or 0
    if n > 1 and IsShiftKeyDown() then n = 1 end
    local T = C_TradeSkillUI
    if n < 1 or not x.r.recipeID or not (T and T.CraftRecipe) then return end
    local ok, left = pcall(T.GetRemainingRecasts or function() return 0 end)
    if ok and type(left) == "number" and left > 0 then return end
    if UnitCastingInfo and UnitCastingInfo("player") then return end
    T.CraftRecipe(x.r.recipeID, n)
end
local function Opener(key)
    local p = D.PROFS[key]
    local id = p and p.opener
    if not id then return nil end
    return FK().SpellName(id) or id
end
-- 15 Dec 2026: another Fieldkit window over "Open recipe": no secure button there, its clicks
-- belong to that window
local function Covered() return ns.Covered and ns.Covered(f, openBtn) or false end
local function UpdateSecure()
    if InCombatLockdown() then return end
    local x = cur
    local spell = x and f:IsShown() and openBtn:IsVisible() and not Covered() and NeedSwitch(x) and Opener(x.key)
    if spell then
        secure:SetAttribute("type", "spell")
        secure:SetAttribute("spell", spell)
        secure:ClearAllPoints()
        secure:SetAllPoints(openBtn)
        -- 14 Dec 2026: one strata above the workbench (HIGH), so window raises can never put
        -- "Open recipe" on top of it again. It only covers the button and only while switching is needed.
        secure:SetFrameStrata("DIALOG")
        secure:SetFrameLevel(50)
        secure.x = x
        secure:Show()
    else
        secure:SetAttribute("type", nil)
        secure.x = nil
        secure:Hide()
        secure:ClearAllPoints() -- still tied to it, the window could not be closed or moved in combat
    end
end
WB.UpdateSecure = UpdateSecure
secure:SetScript("PostClick", function(self)
    local x = self.x
    if not x then return end
    -- down and up both arrive: only once
    if switchTo and switchTo.id == x.r.recipeID and GetTime() - switchTo.t < 0.5 then return end
    switchTo = { key = x.key, id = x.r.recipeID, name = x.r.name, x = x, t = GetTime() }
end)
secure:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(TX("Open recipe", "Rezept öffnen"), 1, 1, 1)
    GameTooltip:AddLine(TX("Switches the profession window to %s and shows the recipe.",
        "Schaltet das Berufefenster auf %s um und zeigt das Rezept."):format(self.x and ProfName(self.x.key) or "?"), 1, 0.82, 0, true)
    GameTooltip:Show()
end)
secure:SetScript("OnLeave", GameTooltip_Hide)

-- Double-click on a recipe (27 Dec 2026, Andreas): opens it like "Open recipe". Is another
-- profession open (or none), only a secure button may switch: after the first click one lies over
-- the row for half a second and takes the second click. Never in combat.
local DOUBLE = 0.5
local twice = CreateFrame("Button", "FieldkitWorkbenchRow", UIParent, "SecureActionButtonTemplate")
twice:RegisterForClicks("AnyUp", "AnyDown")
twice:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
twice:SetFrameStrata("DIALOG")
twice:SetFrameLevel(50)
twice:Hide()
function WB.UncoverRow()
    if InCombatLockdown() or not twice:IsShown() then return end
    twice:SetAttribute("type1", nil)
    twice:Hide()
    twice:ClearAllPoints()
    twice.x, twice.b, twice.held, twice.go = nil, nil, nil, nil
end
-- 28 Dec 2026 (Andreas): "Open recipe" on the two selling cards opens the profession window too. While
-- the mouse is on the button the same secure button lies over it, if another profession (or none) is open.
function WB.CoverMake(b, x)
    if InCombatLockdown() or not x or twice.go and twice.b == b and twice:IsShown() then return end
    if not NeedSwitch(x) or ns.Covered and ns.Covered(f, b) then return end
    local spell = Opener(x.key)
    if not spell then return end
    twice:SetAttribute("type1", "spell")
    twice:SetAttribute("spell", spell)
    twice:ClearAllPoints()
    twice:SetAllPoints(b)
    twice.x, twice.b, twice.held, twice.t, twice.go = x, b, nil, nil, true
    twice:Show()
end
local first = {} -- the first click: recipe and time
function WB.SecondClick(b, x)
    local id, now = x.r.recipeID or x.r.name, GetTime()
    local double = first.id == id and now - first.t <= DOUBLE
    first.id, first.t = id, now
    if not NeedSwitch(x) then
        if double then first.id = nil; OpenNow(x) end
        return
    end
    if InCombatLockdown() then
        if double then
            first.id = nil
            FK().Print(TX("Not in combat: %s would have to be opened first.", "Im Kampf geht das nicht: %s müsste erst geöffnet werden."):format(ProfName(x.key)))
        end
        return
    end
    local spell = Opener(x.key)
    if not spell or not b:IsVisible() then return end
    -- only the plain left click casts
    twice:SetAttribute("type1", "spell")
    twice:SetAttribute("spell", spell)
    twice:ClearAllPoints()
    twice:SetAllPoints(b)
    twice.x, twice.b, twice.held, twice.t, twice.go = x, b, nil, now, nil
    twice:Show()
    C_Timer.After(DOUBLE, function()
        -- pressed and not let go yet: PostClick takes it away
        if twice.t == now and not twice.held then WB.UncoverRow() end
    end)
end
twice:SetScript("PostClick", function(self, button, down)
    local x = self.x
    if not x then return end
    if button == "LeftButton" then
        first.id = nil
        -- down and up both arrive: only once
        if not (switchTo and switchTo.id == x.r.recipeID and GetTime() - switchTo.t < 1) then
            switchTo = { key = x.key, id = x.r.recipeID, name = x.r.name, x = x, t = GetTime() }
            if self.go then WB.GoTo(x); Refresh() end
        end
    end
    self.held = down or nil
    if not down then WB.UncoverRow() end
end)
twice:SetScript("OnEnter", function(self)
    local fn = self.b and self.b:GetScript("OnEnter")
    if fn then fn(self.b) end
end)
twice:SetScript("OnLeave", function(self)
    GameTooltip:Hide()
    WB.UncoverRow()
end)

-- once the profession window shows the right profession: open the recipe
local function CheckSwitch()
    if not switchTo then return end
    if GetTime() - switchTo.t > 5 then switchTo = nil; return end
    local PF = _G.ProfessionsFrame
    if PF and PF:IsShown() and FK().OpenProfKey() == switchTo.key then
        local x = switchTo.x
        switchTo = nil
        -- the list of the new profession needs a moment
        C_Timer.After(0.3, function() OpenNow(x) end)
        C_Timer.After(0.4, UpdateSecure)
    end
end

-- 20 Dec 2026 (Andreas): a click on a profession (workbench, overview) also opens it in
-- Blizzard's window. As above, only a secure button may do that: it lies over the profession while
-- the mouse is on it, unless that profession is open already. In combat only Fieldkit switches.
function WB.Choose(key)
    state.key, state.sel, state.offset = key, nil, 0
    S().wbProf = key
    Refresh()
end
local profSecure = CreateFrame("Button", "FieldkitProfSwitch", UIParent, "SecureActionButtonTemplate")
profSecure:RegisterForClicks("AnyUp", "AnyDown")
profSecure:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
profSecure:GetHighlightTexture():SetAlpha(0.25)
profSecure:SetFrameStrata("DIALOG")
profSecure:SetFrameLevel(50)
profSecure:Hide()
local PS = {}
ns.ProfSwitch = PS
function PS.Uncover()
    if InCombatLockdown() or not profSecure:IsShown() then return end
    profSecure:SetAttribute("type", nil)
    profSecure:Hide()
    profSecure:ClearAllPoints()
end
-- b = the button in the window win, key = its profession, choose(key) = what a click does in
-- Fieldkit, bottom = height at its lower end that stays free (a button of its own)
function PS.Cover(b, win, key, choose, tip, bottom)
    if InCombatLockdown() then return end
    local PF = _G.ProfessionsFrame
    local onBook = PF and PF:IsShown() and PF.BookPage and PF.BookPage:IsShown() -- its page with all professions
    local spell = key and key ~= "all" and (onBook or NeedSwitch({ key = key }))
        and not (ns.Covered and ns.Covered(win, b)) and Opener(key)
    if not spell then PS.Uncover() return end
    profSecure.key, profSecure.choose, profSecure.tip = key, choose, tip
    profSecure:SetAttribute("type", "spell")
    profSecure:SetAttribute("spell", spell)
    profSecure:ClearAllPoints()
    profSecure:SetPoint("TOPLEFT", b, "TOPLEFT")
    profSecure:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, bottom or 0)
    profSecure:Show()
end
profSecure:SetScript("OnEnter", function(self)
    if not self.tip then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(self.tip, 1, 1, 1)
    GameTooltip:AddLine(TX("Also opens the profession window.", "Öffnet auch das Berufefenster."), 1, 0.82, 0, true)
    GameTooltip:Show()
end)
profSecure:SetScript("OnLeave", function() GameTooltip:Hide(); PS.Uncover() end)
profSecure:SetScript("PostClick", function(self, _, down)
    if down then return end -- pressing and letting go both arrive
    local key, choose = self.key, self.choose
    PS.Uncover()
    PS.hold, PS.key = GetTime() + 1.5, key
    if choose then choose(key) end
end)

-- and the other way (20 Dec 2026, Andreas): another profession chosen in Blizzard's window, the
-- workbench and page 2 of the overview follow ("All" stays "All"). With only the overview open the
-- workbench opens with it. Opening the profession window alone is not a choice.
do
    local last, book, t = nil, false, 0 -- the profession at the last look; its page with all professions was open
    local watch = CreateFrame("Frame")
    watch:SetScript("OnUpdate", function(_, el)
        t = t + el
        if t < 0.2 then return end
        t = 0
        local PF = _G.ProfessionsFrame
        if not (PF and PF:IsShown()) then last, book = nil, false return end
        -- a click in Fieldkit switches right now: wait until it is through
        if PS.hold and GetTime() < PS.hold then return end
        if PF.BookPage and PF.BookPage:IsShown() then
            -- its tab "Professions": back to the overview, the workbench makes room
            if not book and last and ns.Overview and (f:IsShown() or ns.Overview.IsShown()) then
                f:Hide()
                ns.Overview.First()
            end
            book, PS.hold = true, nil
            return
        end
        local key = FK().OpenProfKey()
        if not key then return end
        local mine = PS.hold and key == PS.key -- the change came from that click
        PS.hold = nil
        if key == last and not book then return end
        local chosen = not mine and (last ~= nil or book)
        last, book = key, false
        local craft = false
        for _, k in ipairs(CraftKeys()) do if k == key then craft = true end end
        if f:IsShown() then
            if craft and state.key ~= "all" and state.key ~= key then WB.Choose(key) end
        elseif chosen and craft and ns.Overview and ns.Overview.IsShown()
            and not ns.OtherWindowOpen(_G.FieldkitOverview) then
            WB.force = key
            f:Show()
        end
        if ns.Overview and ns.Overview.Follow then ns.Overview.Follow(key) end
        if ns.Training and ns.Training.Follow then ns.Training.Follow(key) end
    end)
end

ShowDetail = function(x)
    cur = x
    local shown = x ~= nil
    pBox:SetShown(shown); pName:SetShown(shown); pSub:SetShown(shown); matHead:SetShown(shown)
    sumLine:SetShown(shown)
    for _, s in ipairs(sums) do s.l:SetShown(shown); s.r:SetShown(shown) end
    openBtn:SetShown(shown); pinBtn:SetShown(shown)
    pHint:SetShown(not shown)
    for _, c in ipairs(matCells) do c:Hide() end
    if not shown then UpdateSecure(); return end

    SetIcon(pBox, RecipeIcon(x.key, x.r, x.pid), x.pid)
    pBox.count:SetText(x.make > 0 and x.make or "")
    pBox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if x.r.link then pcall(GameTooltip.SetHyperlink, GameTooltip, x.r.link) else GameTooltip:SetText(x.r.name) end
        GameTooltip:Show()
    end)
    pBox:SetScript("OnLeave", GameTooltip_Hide)
    pName:SetTextColor(1, 0.82, 0)
    pName:SetText("|cff" .. (D.DIFF_COLOR[x.kind] or "ffffff") .. x.r.name .. "|r")
    local sub
    if x.kind == "optimal" then sub = ORANGE .. TX("Orange: a sure skill point", "Orange: sicherer Skillpunkt") .. "|r"
    elseif x.kind == "medium" then sub = "|cffffff00" .. TX("Yellow: usually a skill point", "Gelb: meist ein Skillpunkt") .. "|r"
    elseif x.kind == "easy" then sub = "|cff40bf40" .. TX("Green: now and then a skill point", "Grün: ab und zu ein Skillpunkt") .. "|r"
    else sub = GREY .. TX("Grey: no more skill points", "Grau: keine Skillpunkte mehr") .. "|r" end
    if x.make > 0 then sub = sub .. "  " .. GREEN .. x.make .. "x " .. TX("from your bags", "aus Taschen") .. "|r" end
    pSub:SetText(sub)

    matHead:SetText(TX("Materials", "Materialien"))
    for i, m in ipairs(x.mats) do
        local c = matCells[i]
        if not c then break end
        c.m, c.gx = m, nil
        SetIcon(c.box, ItemIcon(m.id), m.id)
        c.box.count:SetText((m.missing == 0 and GREEN or RED) .. m.have .. "/" .. m.need .. "|r")
        c.name:SetText(m.name)
        local t
        if m.missing == 0 then
            t = GREEN .. TX("in your bags", "in Taschen") .. "|r"
        elseif m.src == "gather" or m.src == "make" and not m.buy then
            t = GREEN .. SRC_TEXT[m.src] .. "|r" .. (m.ah and (GREY .. "  AH " .. Money(m.ah) .. "|r") or "")
        elseif m.src == "vendor" then
            t = GOLD .. TX("Vendor", "Händler") .. " " .. Money(m.buy or 0) .. "|r"
        elseif m.live then
            if m.liveQty == 0 then
                t = RED .. TX("not in the AH", "nicht im AH") .. "|r"
            else
                t = (m.short and ORANGE or GREEN) .. TX("AH live ", "AH live ") .. m.liveQty .. TX(" pcs", " Stk") .. "|r " .. GOLD .. Money(m.buy or 0) .. "|r"
            end
        elseif m.buy then
            t = GOLD .. "AH " .. Money(m.buy) .. "|r"
        else
            t = ORANGE .. TX("no price", "kein Preis") .. "|r"
        end
        c.src:SetText(t)
        -- 25 Dec 2026 (Andreas): the icon says where a click leads
        c.goes, c.make = nil, nil
        if ns.Hunt then
            c.goes = ns.Hunt.Way(m.id, m.src == "vendor" and "vendor" or nil)
            if c.goes == "ah" and m.src == "make" then
                for _, key in ipairs(D.ORDER) do
                    for _, r in ipairs(FK().KnownList(key)) do
                        if r.link and tonumber(r.link:match("item:(%d+)")) == m.id then c.goes, c.make = "make", { key, r.name } break end
                    end
                    if c.make then break end
                end
            end
            ns.Hunt.WayIcon(c.way, c.goes)
        end
        c:Show()
    end

    local lines = {}
    lines[#lines + 1] = { TX("To buy", "Einkauf"),
        x.missKinds == 0 and (GREEN .. TX("nothing, all there", "nichts, alles da") .. "|r")
        or (GOLD .. Money(x.cost) .. "|r" .. (x.unknown and (ORANGE .. " +?|r") or "")) }
    if x.sell then
        lines[#lines + 1] = { TX("Sells at the AH", "Verkauf im AH"), Money(x.sell) }
        lines[#lines + 1] = { TX("Profit after 5 %", "Gewinn nach 5 %"),
            (x.profit >= 0 and GREEN .. "+" or RED .. "-") .. Money(math.abs(x.profit)) .. "|r" }
    elseif x.vendorSell then
        lines[#lines + 1] = { TX("Sells", "Verkauf"), GREY .. TX("hardly at the AH, vendor ", "kaum im AH, Händler ") .. Money(x.vendorSell) .. "|r" }
    else
        lines[#lines + 1] = { TX("Sells", "Verkauf"), GREY .. TX("no price", "kein Preis") .. "|r" }
    end
    if x.chance > 0 then
        lines[#lines + 1] = { TX("Chance for a point", "Chance auf Skillpunkt"), math.floor(x.chance * 100 + 0.5) .. " %" }
        lines[#lines + 1] = { TX("Per skill point", "Pro Skillpunkt"),
            x.perPoint <= 0 and (GREEN .. TX("free", "frei") .. "|r") or (GOLD .. Money(x.perPoint) .. "|r") }
    else
        lines[#lines + 1] = { TX("Skill points", "Skillpunkte"), GREY .. TX("none any more", "keine mehr") .. "|r" }
    end
    for i, s in ipairs(sums) do
        local l = lines[i]
        s.l:SetText(l and (GREY .. l[1] .. "|r") or "")
        s.r:SetText(l and l[2] or "")
    end

    local tracked = x.r.recipeID and FK().TrackedSet and FK().TrackedSet()[x.r.recipeID]
    local pinned = tracked or FK().IsPinned(x.key, x.r.name)
    pinBtn:SetText(pinned and TX("Off gathering list", "Von Sammelliste") or TX("To gathering list", "Auf Sammelliste"))
    UpdateSecure()
end

-- raw goods on the right: sell or craft? (13 Dec 2026)
function WB.ShowGoods(g)
    ShowDetail(nil)
    if not g then return end
    pHint:Hide()
    pBox:Show(); pName:Show(); pSub:Show(); matHead:Show(); sumLine:Show()
    SetIcon(pBox, ItemIcon(g.id), g.id)
    pBox.count:SetText(g.have)
    pBox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetItemByID, GameTooltip, g.id)
        GameTooltip:Show()
    end)
    pBox:SetScript("OnLeave", GameTooltip_Hide)
    local r, gg, b = QColor(Quality(g.id))
    pName:SetText(g.name); pName:SetTextColor(r, gg, b)
    pSub:SetText(g.have .. TX(" in your bags", " in deinen Taschen"))
    matHead:SetText(TX("Crafting it pays", "Verarbeiten bringt"))
    for i, u in ipairs(g.uses) do
        local c = matCells[i]
        if not c then break end
        c.m, c.gx = nil, u
        c.way:Hide()
        SetIcon(c.box, RecipeIcon(u.x.key, u.x.r, u.x.pid), u.x.pid)
        c.box.count:SetText("")
        c.name:SetText("|cff" .. (D.DIFF_COLOR[u.x.kind] or "ffffff") .. u.x.r.name .. "|r")
        local sale = g.ah and g.ah * AH_CUT
        local col = (sale and u.per > sale) and GREEN or (u.per > 0 and GOLD or RED)
        c.src:SetText(col .. Money(math.abs(u.per)) .. (u.per < 0 and TX(" loss", " Verlust") or "") .. TX(" per piece", " / Stück") .. "|r")
        c:Show()
    end
    if #g.uses == 0 then
        matHead:SetText(TX("None of your recipes uses it (or no AH price for the result).",
            "Keins deiner Rezepte braucht es (oder kein AH-Preis fürs Ergebnis)."))
    end
    local sale = g.ah and g.ah * AH_CUT
    local best = g.uses[1]
    local lines = {
        { TX("AH price per piece", "AH-Preis pro Stück"), g.ah and Money(g.ah) or (GREY .. TX("no price", "kein Preis") .. "|r") },
        { TX("All of it, after 5 %", "Alles, nach 5 %"), g.value and (GREEN .. Money(g.value) .. "|r") or (GREY .. "-|r") },
        { TX("Crafted, per piece", "Verarbeitet, pro Stück"), best and (GOLD .. Money(best.per) .. "|r") or (GREY .. "-|r") },
    }
    local verdict
    if best and sale and best.per > sale then
        verdict = ORANGE .. TX("Crafting pays more: ", "Verarbeiten lohnt mehr: ") .. best.x.r.name .. "|r"
    elseif sale then
        verdict = GREEN .. TX("Selling pays more", "Verkaufen lohnt mehr") .. "|r"
    end
    lines[#lines + 1] = { TX("Advice", "Tipp"), verdict or (GREY .. "-|r") }
    local age = FK().PriceAge(g.id)
    if age then lines[#lines + 1] = { TX("Price", "Preis"), GREY .. age .. "|r" } end
    for i, sm in ipairs(sums) do
        local l = lines[i]
        sm.l:SetShown(l ~= nil); sm.r:SetShown(l ~= nil)
        sm.l:SetText(l and (GREY .. l[1] .. "|r") or "")
        sm.r:SetText(l and l[2] or "")
    end
end

openBtn:SetScript("OnClick", function()
    if not cur then return end
    -- right profession already open (else the secure button above took the click)
    if NeedSwitch(cur) then
        if not Opener(cur.key) then
            FK().Print(TX("%s has no profession window.", "%s hat kein Berufefenster."):format(ProfName(cur.key)))
            return
        end
        -- 14 Dec 2026: the secure button lay below (window was raised after it was placed).
        -- Never open the recipe in the wrong profession: lift the secure button and ask for one more click.
        UpdateSecure()
        FK().Print(TX("Click \"Open recipe\" again to switch to %s.", "Klicke nochmal auf \"Rezept öffnen\", um auf %s umzuschalten."):format(ProfName(cur.key)))
        return
    end
    OpenNow(cur)
end)
-- 14 Dec 2026: the workbench is a toplevel window. Every click into it (e.g. on a recipe row)
-- raises it and its buttons, and the secure button (a child of UIParent) ended up below
-- "Open recipe". Lift it again as soon as the mouse comes onto the button.
openBtn:HookScript("OnEnter", function()
    if not InCombatLockdown() and not secure:IsShown() then UpdateSecure() end
end)
pinBtn:SetScript("OnClick", function()
    if not cur then return end
    if ns.Gather and ns.Gather.TogglePin then ns.Gather.TogglePin(cur.key, cur.r.name) end
    C_Timer.After(0.2, function() if f:IsShown() then Refresh() end end)
end)

------------------------------------------------------------
-- build everything
------------------------------------------------------------
local function UpdateStatus()
    local parts = {}
    local t = ns.Prices and ns.Prices.Status and ns.Prices.Status()
    if t then
        local age = math.floor((time() - t) / 3600)
        parts[#parts + 1] = GREY .. TX("Prices: Fieldkit scan from ", "Preise: Fieldkit-Scan vom ") .. date("%d/%m/%y %H:%M", t)
            .. (age < 48 and (" (" .. age .. TX(" h old", " Std. alt") .. ")") or "") .. "|r"
    elseif FK().PricesAvailable() then
        parts[#parts + 1] = GREY .. TX("Prices: Auctionator", "Preise: Auctionator") .. "|r"
    else
        parts[#parts + 1] = ORANGE .. TX("No auction prices yet: scan once at the auction house.",
            "Noch keine AH-Preise: einmal im Auktionshaus scannen.") .. "|r"
    end
    if AHOpen() then
        if AHAPI then
            local wait = #queue + (pending and 1 or 0)
            parts[#parts + 1] = GREEN .. TX("AH open: live prices", "AH offen: Live-Preise") .. "|r"
                .. (wait > 0 and (GREY .. " (" .. TX("checking ", "prüfe ") .. wait .. ")|r") or "")
        else
            parts[#parts + 1] = ORANGE .. TX("AH open, live check not possible here", "AH offen, Live-Abfrage hier nicht möglich") .. "|r"
        end
    end
    status:SetText(table.concat(parts, "   "))
end

local function PickTop()
    picks = {}
    local used = {}
    for i, mode in ipairs({ "skill", "easy" }) do
        local less = Less(mode)
        local function Ok(x) return Keep(mode, x) and not x.short end
        -- the best recipe that is not on another card yet; if there is none, the best one
        local best, any
        for _, x in ipairs(WB.all or {}) do
            if Ok(x) then
                if not any or less(x, any) then any = x end
                if not used[x.r.name] and (not best or less(x, best)) then best = x end
            end
        end
        best = best or any
        if best then used[best.r.name] = true end
        picks[i] = best
    end
    for i, c in ipairs(cards) do
        local x = picks[i]
        c.x = x
        if x then
            SetIcon(c.box, RecipeIcon(x.key, x.r, x.pid), x.pid)
            c.box.count:SetText(x.make > 0 and x.make or "")
            c.name:SetText("|cff" .. (D.DIFF_COLOR[x.kind] or "ffffff") .. x.r.name .. "|r")
            local v
            if i == 1 then
                v = x.perPoint <= 0 and (GREEN .. TX("free from your bags", "kostenlos aus Taschen") .. "|r")
                    or (GOLD .. Money(x.perPoint) .. TX(" per point", " / Punkt") .. "|r")
            else
                if x.make > 0 then v = GREEN .. TX("all in your bags, ", "alles in Taschen, ") .. x.make .. "x|r"
                elseif x.needAH then v = GOLD .. x.missKinds .. TX(" missing, AH ", " fehlen, AH ") .. Money(x.cost) .. "|r"
                else v = GOLD .. x.missKinds .. TX(" missing, vendor ", " fehlen, Händler ") .. Money(x.cost) .. "|r" end
            end
            c.value:SetText(v)
            c.box:Show()
            c:Enable()
        else
            c.box:Hide()
            c.name:SetText(GREY .. TX("nothing right now", "gerade nichts") .. "|r")
            c.value:SetText("")
            c:Disable()
        end
    end
end

-- every profession of the character counts, whichever is chosen above (28 Dec 2026, Andreas: with
-- cooking chosen both fields said that nothing pays, the linen bag belongs to tailoring)
local function PickSale()
    local all, have, c0 = {}, {}, FK().Char()
    for _, x in ipairs(WB.all or {}) do all[#all + 1] = x; have[x.key] = true end
    local products
    for _, key in ipairs(CraftKeys()) do
        if not have[key] then
            products = products or FK().MyProducts()
            local rank = c0.profs[key] and c0.profs[key].rank or 0
            for _, r in ipairs(c0.recipes[key].list) do
                if r.reagents and #r.reagents > 0 then all[#all + 1] = Analyze(key, r, rank, products) end
            end
        end
    end
    local best = { WB.BestSale(all) }
    for i = 1, 2 do
        local c, b = WB.sale[i], best[i]
        local x = b and b.x
        c.best, c.x = b, x
        c.prof:SetText(b and ProfName(x.key) or "")
        c.box:SetShown(b ~= nil); c.make:SetShown(b ~= nil)
        if b then
            SetIcon(c.box, RecipeIcon(x.key, x.r, x.pid), x.pid)
            c.box.count:SetText(x.make > 0 and x.make or "")
            c.name:SetText("|cff" .. (D.DIFF_COLOR[x.kind] or "ffffff") .. x.r.name .. "|r")
            c.value:SetText((b.profit >= 1 and (GREEN .. "+" .. Money(b.profit)) or (ORANGE .. TX("no profit, ", "kein Gewinn, ") .. "-" .. Money(-b.profit)))
                .. "|r" .. GREY .. "  (" .. Money(b.cost) .. TX(" to ", " auf ") .. Money(b.income) .. ")|r")
            c.make:SetText(x.make > 0 and not NeedSwitch(x) and (TX("Make ", "Herstellen ") .. x.make .. "x") or TX("Open recipe", "Rezept öffnen"))
        else
            c.name:SetText(GREY .. TX("no price known", "kein Preis bekannt") .. "|r")
            c.value:SetText(i == 2 and not FK().PricesAvailable()
                and (ORANGE .. TX("no AH prices yet", "noch keine AH-Preise") .. "|r") or "")
        end
    end
end

-- live queries for what is on top and what is shown
local function QueueLive()
    if not (AHAPI and AHOpen()) then return end
    local function Add(x)
        if not x then return end
        for _, m in ipairs(x.mats) do
            if m.missing > 0 and (m.src == "ah" or m.src == "make") then Queue(m.id) end
        end
    end
    Add(cur)
    for _, x in ipairs(picks) do Add(x) end
    for _, c in ipairs(WB.sale) do
        for _, p in ipairs(c.best and c.best.parts or {}) do if p.how == "ah" then Queue(p.id) end end
    end
    if state.mode ~= "raw" then
        for i = 1, math.min(#list, 12) do Add(list[state.offset + i] or list[i]) end
    end
end

Refresh = function()
    if not f:IsShown() then return end
    local keys = CraftKeys()
    local ok = state.key == "all" and #keys > 1
    for _, k in ipairs(keys) do if k == state.key then ok = true end end
    if not ok then state.key = keys[1] end
    MakeProfButtons()
    UpdateButtons()
    local raw = state.mode == "raw"
    headName:SetText(raw and TX("Materials in your bags", "Materialien in deinen Taschen") or TX("Recipe", "Rezept"))
    headChance:SetText(raw and TX("Bags", "Taschen") or TX("Chance", "Chance"))
    headCost:SetText(raw and TX("AH each", "AH Stück") or TX("To buy", "Einkauf"))
    headLast:SetText(raw and TX("Worth", "Wert") or state.mode == "gold" and TX("Profit", "Gewinn")
        or state.mode == "easy" and TX("Missing", "Fehlt")
        or state.mode == "best" and TX("Net/point", "Netto/Punkt") or TX("Per point", "Pro Punkt"))
    WB.all, list = {}, {}
    local c = FK().Char()
    if state.key and c then
        local products = FK().MyProducts()
        -- "All" and raw goods look at every profession (raw goods: what crafting them pays)
        local use = (state.key == "all" or raw) and keys or { state.key }
        for _, key in ipairs(use) do
            local pr = c.profs[key]
            local rank = pr and pr.rank or 0
            for _, r in ipairs(c.recipes[key] and c.recipes[key].list or {}) do
                if r.reagents and #r.reagents > 0 then
                    local x = Analyze(key, r, rank, products)
                    WB.all[#WB.all + 1] = x
                    if not raw and Keep(state.mode, x) then list[#list + 1] = x end
                end
            end
        end
        if raw then
            list = RawGoods(WB.all)
        else
            table.sort(list, Less(state.mode))
        end
    end
    if #list == 0 then
        empty:SetText(raw and TX("No herbs, ore, leather, fish or cloth in your bags.",
                "Keine Kräuter, Erze, Leder, Fische oder Stoffe in deinen Taschen.")
            or not state.key and TX("No crafting profession found.", "Kein Herstellungsberuf gefunden.")
            or state.mode == "gold" and TX("No recipe with an AH price. Scan once at the auction house.",
                "Kein Rezept mit AH-Preis. Einmal im Auktionshaus scannen.")
            or TX("No recipe gives skill points right now. Learn new recipes at your trainer.",
                "Kein Rezept bringt gerade Skillpunkte. Lerne neue Rezepte beim Lehrer."))
    end
    PickTop()
    PickSale()
    if raw then
        local sel
        for _, g in ipairs(list) do if g.id == state.selGoods then sel = g end end
        sel = sel or list[1]
        state.selGoods = sel and sel.id or nil
        WB.ShowGoods(sel)
        if not sel then ShowDetail(nil) end
    else
        -- keep the chosen recipe, else show the first one
        local sel
        for _, x in ipairs(WB.all) do if x.r.name == state.sel then sel = x end end
        sel = sel or picks[1] or list[1]
        state.sel = sel and sel.r.name or nil
        ShowDetail(sel)
    end
    WB.FillRows()
    QueueLive()
    UpdateStatus()
end
WB.Refresh = function() Refresh() end

-- a refresh a moment later, many events come in bursts
local soon
local function Soon()
    if soon or not f:IsShown() then return end
    soon = true
    C_Timer.After(0.3, function() soon = nil; Refresh() end)
end

local pumpT = 0
f:SetScript("OnUpdate", function(_, elapsed)
    pumpT = pumpT + elapsed
    if pumpT < 0.25 then return end
    pumpT = 0
    CheckSwitch()
    -- keep the secure button above "Open recipe" after the window was raised (14 Dec 2026)
    if not InCombatLockdown() then
        if secure:IsShown() then
            if Covered() then UpdateSecure() end
        elseif cur and openBtn:IsVisible() and not Covered() and NeedSwitch(cur) then
            UpdateSecure()
        end
    end
    if pending or #queue > 0 then
        local before = pending
        Pump()
        if before and not pending then Soon() end
        UpdateStatus()
    end
end)

local ev = CreateFrame("Frame")
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "TRADE_SKILL_LIST_UPDATE", "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED",
    "TRACKED_RECIPE_UPDATE", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "GET_ITEM_INFO_RECEIVED",
    "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "AUCTION_HOUSE_THROTTLED_SYSTEM_READY",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, a1)
    if event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        if pending and a1 == pending.id then
            local CA, tiers = C_AuctionHouse, {}
            local n = CA.GetNumCommoditySearchResults and CA.GetNumCommoditySearchResults(a1) or 0
            for i = 1, n do
                local ok, info = pcall(CA.GetCommoditySearchResultInfo, a1, i)
                if ok and info and info.unitPrice then tiers[#tiers + 1] = { info.unitPrice, info.quantity or 0 } end
            end
            Store(a1, tiers)
            Soon()
        end
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
        if pending and type(a1) == "table" and a1.itemID == pending.id then
            local CA, tiers = C_AuctionHouse, {}
            local n = CA.GetNumItemSearchResults and CA.GetNumItemSearchResults(a1) or 0
            for i = 1, n do
                local ok, info = pcall(CA.GetItemSearchResultInfo, a1, i)
                local q = ok and info and (info.quantity or 1) or 0
                if ok and info and info.buyoutAmount and q > 0 then
                    tiers[#tiers + 1] = { math.floor(info.buyoutAmount / q + 0.5), q }
                end
            end
            Store(a1.itemID, tiers)
            Soon()
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- last moment before combat locks secure frames
        secure:SetAttribute("type", nil)
        secure:Hide()
        secure:ClearAllPoints()
        PS.Uncover()
        WB.UncoverRow()
    elseif event == "PLAYER_REGEN_ENABLED" then
        UpdateSecure()
    elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_CLOSE" or event == "TRADE_SKILL_LIST_UPDATE" then
        CheckSwitch()
        C_Timer.After(0.2, UpdateSecure)
        Soon()
    elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
        if f:IsShown() then Pump() end
    elseif event == "AUCTION_HOUSE_CLOSED" then
        wipe(queue); wipe(queued); pending = nil
        Soon()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        Soon()
    else
        Soon()
    end
end)

f:SetScript("OnShow", function()
    f:Raise()
    title:SetText(TX("Fieldkit: Workbench", "Fieldkit: Werkbank"))
    state.mode = S().wbMode or "best"
    -- the profession that is open right now, else the last one
    -- "All" stays chosen; else the profession that is open right now, else the last one
    state.key = WB.force or (S().wbProf == "all" and "all") or FK().OpenProfKey() or S().wbProf or state.key
    WB.force = nil
    -- 13 Dec 2026 (Andreas): anchored top left at the profession window, exactly like the
    -- Fieldkit window, so the profession tabs on its right side stay free
    local PF = _G.ProfessionsFrame
    if ns.Cascade and ns.Cascade(f) then
        f.docked = false -- 15 Dec 2026: below the title bar of the window under it
    elseif PF and PF:IsShown() then
        f:ClearAllPoints()
        f.docked = true
        local ok, dx = pcall(FK().DockX, PF)
        f:SetPoint("TOPLEFT", PF, "TOPRIGHT", ok and dx or 0, 0)
    else
        f:ClearAllPoints()
        f.docked = false
        local pos = S().wbPos
        if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER") end
    end
    Refresh()
end)

f:SetScript("OnHide", function()
    switchTo = nil
    PS.Uncover()
    if not InCombatLockdown() then secure:SetAttribute("type", nil); secure:Hide(); secure:ClearAllPoints() end
    WB.UncoverRow()
end)

-- open with one profession (overview cards); already open: switch to it
function WB.OpenFor(key)
    S().wbProf = key
    if f:IsShown() then
        state.key, state.sel, state.offset = key, nil, 0
        f:Raise()
        Refresh()
    else
        WB.force = key
        f:Show()
    end
end
-- with one recipe chosen (gathering list, 25 Dec 2026)
function WB.OpenRecipe(key, name)
    WB.OpenFor(key)
    state.sel = name
    Refresh()
end
function WB.IsShown() return f:IsShown() end

function WB.Toggle()
    if f:IsShown() then f:Hide() else f:Show() end
end
function WB.ResetPlace()
    S().wbPos = nil
    if f:IsShown() then f:Hide(); f:Show() end
end

-- /fk werkbank (also /fk workbench)
ns.Cmd.workbench, ns.Cmd.werkbank, ns.Cmd.wb = WB.Toggle, WB.Toggle, WB.Toggle
