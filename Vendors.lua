-- Fieldkit [Forever] - vendors (14 Dec 2026, Andreas)
-- One window with every vendor around the character: this zone, the area around it or the whole
-- continent, nearest first, with the distance. Green = sells something for the professions of
-- this character (a material or a recipe it does not know yet), grey = everything else.
-- A click unfolds what the vendor sells, with prices. A search finds vendors and items
-- ("Wer verkauft Grober Faden?"). The arrow is Fieldkit's own arrow (the herb arrow).
-- Repairs: seen at the vendor (exact) or guessed from the title.
-- Data from ForeverDB.net (https://foreverdb.net) plus every vendor you open yourself.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local V = {}
ns.Vendors = V

local ROW_H = 18
local W, H = 470, 600
local GOLD, GREY, GREEN, ORANGE = "|cffffd100", "|cff9d9d9d", "|cff40ff40", "|cffff8040"
local DE = GetLocale() == "deDE"
local TX = ns.TX
local function FK() return ns.FK end
local function S() return FieldkitDB.settings end
local function VD() return ns.VendorData or { npcs = {}, stock = {}, names = {} } end
local function Mine() return ns.DB.VendorVisits() end

local REPAIR_ICON = "Interface\\Minimap\\Tracking\\Repair"
local ARROW_ICON = "Interface\\Minimap\\MiniMap-QuestArrow"
local VENDOR_ICON = "Interface\\GossipFrame\\VendorGossipIcon"
local AROUND = 2000 -- yards: "Umgebung" (this zone and the ones next to it)

------------------------------------------------------------
-- Index: which vendors sell an item (all items, built once at load)
------------------------------------------------------------
local byItem = {}
do
    local data = VD()
    for npc, st in pairs(data.stock or {}) do
        for i = 1, #st, 4 do
            local id = st[i]
            local t = byItem[id]
            if not t then t = {}; byItem[id] = t end
            t[#t + 1] = npc
        end
    end
    -- the old field (Gather.NearestVendor): item -> { npcId, ... }
    data.items = byItem
    -- crafting materials a normal vendor sells (seen in Forever, unlimited, for gold) count as
    -- "vendor" in the gathering list and the recipe list (ns.VENDOR was a hand-made list)
    local reag = {}
    for _, p in pairs((ns.RecipeData and ns.RecipeData.profs) or {}) do
        for _, e in pairs(p) do
            local r = e[11]
            if r then for i = 1, #r, 2 do reag[r[i]] = true end end
        end
    end
    ns.VENDOR = ns.VENDOR or {}
    for npc, st in pairs(data.stock or {}) do
        local n = data.npcs[npc]
        if n and n[6] then
            for i = 1, #st, 4 do
                if reag[st[i]] and st[i + 3] == 0 and st[i + 1] > 0 then ns.VENDOR[st[i]] = true end
            end
        end
    end
end

-- price of one piece at a normal vendor (lowest), from the data
function V.Price(id)
    local best
    local data = VD()
    for _, npc in ipairs(byItem[id] or {}) do
        local st = data.stock[npc]
        for i = 1, #st, 4 do
            if st[i] == id and st[i + 3] % 8 < 4 and st[i + 1] > 0 and st[i + 3] % 2 == 0 then
                local each = st[i + 1] / math.max(1, st[i + 2])
                if not best or each < best then best = each end
            end
        end
    end
    return best
end

------------------------------------------------------------
-- Positions and distances
------------------------------------------------------------
local worldCache = {}
local function WorldPos(map, x, y)
    local k = map .. ":" .. x .. ":" .. y
    local c = worldCache[k]
    if c then return c[1], c[2], c[3] end
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not ok or not cont or not pos then worldCache[k] = { false }; return end
    local px, py = pos.x, pos.y
    if pos.GetXY then px, py = pos:GetXY() end
    if type(px) ~= "number" then worldCache[k] = { false }; return end
    worldCache[k] = { cont, px, py }
    return cont, px, py
end

local function PlayerMap()
    if not (C_Map and C_Map.GetBestMapForUnit) then return end
    local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
    if ok and type(map) == "number" then return map end
end

local function PlayerWorld()
    local map = PlayerMap()
    if not (map and C_Map.GetPlayerMapPosition) then return end
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not ok or not pos or not pos.GetXY then return end
    local x, y = pos:GetXY()
    if type(x) ~= "number" then return end
    if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok2, cont, wp = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
    if not ok2 or not cont or not wp then return end
    local px, py = wp.x, wp.y
    if wp.GetXY then px, py = wp:GetXY() end
    return cont, px, py, map
end

-- yards to the vendor; 1e6 = other continent, 1e7 = unknown
local function Dist(v, pc, px, py)
    if not pc then return 1e7 end
    local c, x, y = WorldPos(v.map, v.x, v.y)
    if not c then return 1e7 end
    if c ~= pc then return 1e6 end
    return math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
end

local function DistText(d)
    if not d or d >= 1e7 then return "" end
    if d >= 1e6 then return GREY .. TX("other continent", "anderer Kontinent") .. "|r" end
    if S().units == "m" then
        local m = d * 0.9144
        if m >= 1000 then
            local t = string.format("%.1f km", m / 1000)
            if DE then t = t:gsub("%.", ",") end
            return t
        end
        return math.floor(m + 0.5) .. " m"
    end
    return math.floor(d + 0.5) .. " yd"
end
V.DistText = DistText

local zoneNames = {}
local function ZoneName(map)
    if not map then return "?" end
    local z = zoneNames[map]
    if z then return z end
    z = "?"
    if C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, map)
        if ok and info and info.name then z = info.name end
    end
    zoneNames[map] = z
    return z
end

local function Faction()
    local f = UnitFactionGroup and UnitFactionGroup("player")
    return (f == "Horde" and "H") or (f == "Alliance" and "A") or nil
end
-- shared with the trainer window (Teachers.lua, 15 Dec 2026)
V.Util = { PlayerMap = PlayerMap, PlayerWorld = PlayerWorld, Dist = Dist, DistText = DistText, ZoneName = ZoneName, Faction = Faction }

------------------------------------------------------------
-- All vendors: the data plus the ones you opened yourself
------------------------------------------------------------
-- { npc, name, title, map, x, y, side, seen, stock = { {id, price, stack, flags}, ... }, repair }
-- repair: true (seen), false (seen: no), "guess" (title), nil (unknown)
-- Sold out (30 Dec 2026, Andreas: sent to Redridge for a belt that was not there): vendors have only one
-- or two of some things, and what is gone is not in their window until they get new ones. You were there
-- in the last 24 hours and it was missing: the time of that visit, else nil. (build 1 = visits taken over
-- from old lists, they are not complete.)
local GONE_FOR = 24 * 3600
local function GoneAt(m, id)
    if m and m.items and not m.items[id] and next(m.items) and (m.build or 1) ~= 1 and time() - (m.time or 0) < GONE_FOR then return m.time end
end
-- nobody of my faction who sells it for gold has it right now: when that was seen
function V.SoldOut(id)
    local data, mine, fac, last = VD(), Mine(), Faction(), nil
    for _, npc in ipairs(byItem[id] or {}) do
        local n, st = data.npcs[npc], data.stock[npc]
        if n and n[6] and (not fac or n[5] == "B" or n[5] == fac) then
            for i = 1, #st, 4 do
                if st[i] == id and st[i + 3] < 2 and st[i + 1] > 0 then
                    local t = GoneAt(mine[npc], id)
                    if not t then return nil end
                    last = math.max(last or 0, t)
                    break
                end
            end
        end
    end
    return last
end
function V.GoneText(t) return TX("Sold out there on %s.", "War dort am %s ausverkauft."):format(date(TX("%d/%m at %H:%M", "%d.%m. um %H:%M"), t)) end
V.FEW = TX("Limited: only one or two in stock, may be sold out.", "Begrenzte Ware: nur ein oder zwei Stück auf Lager, kann ausverkauft sein.")

local all, allAt = nil, 0
local function Build()
    if all and GetTime() - allAt < 300 then return all end
    allAt = GetTime()
    all = {}
    local data, mine = VD(), Mine()
    local seenPrice = ns.DB.VendorPrices()
    local done = {}
    for npc, n in pairs(data.npcs or {}) do
        local m = mine[npc]
        local v = { npc = npc, name = n[1], map = n[2], x = n[3], y = n[4], side = n[5], seen = n[6], title = n[7] ~= "" and n[7] or nil, stock = {} }
        -- n[8]: 0 unknown, 1 probably (title), 2 yes, 3 no (seen in game, from build_vendors.py)
        if m and m.repair ~= nil then v.repair = m.repair and true or false
        elseif n[8] == 2 or n[8] == true then v.repair = true
        elseif n[8] == 3 then v.repair = false
        elseif n[8] == 1 then v.repair = "guess" end
        if m and m.map then v.map, v.x, v.y, v.seen = m.map, m.x, m.y, true end
        if m and m.title then v.title = m.title end
        -- your own visit has the name in your client language (Rüstmeister Hudson)
        if m and type(m.name) == "string" and m.name ~= "" then v.name = m.name end
        local have = {}
        local st = data.stock and data.stock[npc]
        if st then
            for i = 1, #st, 4 do
                v.stock[#v.stock + 1] = { st[i], st[i + 1], st[i + 2], st[i + 3], GoneAt(m, st[i]) }
                have[st[i]] = true
            end
        end
        -- what you saw there and the data does not have yet
        for id in pairs(m and m.items or {}) do
            if not have[id] then
                local p = m.prices and m.prices[id]
                v.stock[#v.stock + 1] = { id, p and p[1] or math.floor((seenPrice[id] or 0) + 0.5), p and p[2] or 1, 0 }
            end
        end
        all[#all + 1] = v
        done[npc] = true
    end
    for npc, m in pairs(mine) do
        if not done[npc] and m.map and type(m.name) == "string" then
            local v = { npc = npc, name = m.name, map = m.map, x = m.x, y = m.y, side = m.side or "B", seen = true, title = m.title, stock = {} }
            if m.repair ~= nil then v.repair = m.repair and true or false end
            for id in pairs(m.items or {}) do
                local p = m.prices and m.prices[id]
                v.stock[#v.stock + 1] = { id, p and p[1] or math.floor((seenPrice[id] or 0) + 0.5), p and p[2] or 1, 0 }
            end
            all[#all + 1] = v
        end
    end
    return all
end
function V.Dirty() all = nil end

------------------------------------------------------------
-- What matters to this character: materials of its professions and recipes it does not know
------------------------------------------------------------
local recipeItem -- recipe item id -> { key, spell }
local function RecipeItems()
    if recipeItem then return recipeItem end
    recipeItem = {}
    for key, p in pairs((ns.RecipeData and ns.RecipeData.profs) or {}) do
        for spell, e in pairs(p) do
            if e[12] and e[12] > 0 then recipeItem[e[12]] = { key = key, spell = spell } end
        end
    end
    return recipeItem
end

local wanted, wantedAt = {}, 0
local function Wanted()
    if GetTime() - wantedAt < 10 then return wanted end
    wantedAt = GetTime()
    wipe(wanted)
    local c = FK() and FK().Char()
    local profs = c and c.profs or {}
    local RD = ns.RecipeData and ns.RecipeData.profs or {}
    for key in pairs(profs) do
        for spell, e in pairs(RD[key] or {}) do
            local r = e[11]
            if r then for i = 1, #r, 2 do wanted[r[i]] = "mat" end end
            if e[12] and e[12] > 0 and not FK().Known(key, spell) then wanted[e[12]] = "recipe" end
        end
    end
    return wanted
end

local function ItemName(id, noLoad)
    local n = FK().ItemName(id)
    if n then return n end
    if not noLoad and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return (VD().names and VD().names[id]) or ("Item " .. id)
end

local function ItemIcon(id)
    local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
    local ok, tex = pcall(fn, id)
    return ok and tex or 134400
end
V.Util.ItemIcon = ItemIcon

------------------------------------------------------------
-- Arrow (Fieldkit's own arrow, the same one as for herbs and trainers)
------------------------------------------------------------
local function ArrowTo(v, icon)
    if not v then return end
    FK().SetWaypoint({ map = v.map, x = v.x, y = v.y, name = v.name,
        title = v.title or TX("Vendor", "Händler"), icon = icon or REPAIR_ICON })
end

local function RepairsMaybe(v) return v.repair == true or v.repair == "guess" end

-- nearest vendor that repairs (seen ones first, guessed ones count as 300 yards further)
function V.NearestRepair()
    local pc, px, py = PlayerWorld()
    local fac = Faction()
    local best, bestD
    for _, v in ipairs(Build()) do
        if RepairsMaybe(v) and (not fac or v.side == "B" or v.side == fac) then
            local d = Dist(v, pc, px, py) + (v.repair == "guess" and 300 or 0)
            if d < 1e6 and (not bestD or d < bestD) then best, bestD = v, d end
        end
    end
    return best
end

function V.ArrowRepair()
    local v = V.NearestRepair()
    if not v then
        FK().Print(TX("No vendor that repairs is known on this continent.", "Auf diesem Kontinent ist kein Händler bekannt, der repariert."))
        return
    end
    ArrowTo(v, REPAIR_ICON)
    FK().Print(TX("Arrow to %s (repairs%s).", "Richtungspfeil zu %s (repariert%s)."):format(v.name,
        v.repair == "guess" and TX(", probably", ", vermutlich") or ""))
end

-- nearest vendor that sells an item: { v, dist, price, stack, flags } or nil
-- plain (29 Dec 2026): only vendors seen in Forever that take gold and ask for no reputation;
-- then also .more = how many others have it
local function Plain(v, s) return v.seen and s[4] < 2 and (s[2] or 0) > 0 end
function V.NearestFor(id, plain)
    local count = 0
    local pc, px, py = PlayerWorld()
    local fac = Faction()
    local best, bestScore, bestD, row
    for _, v in ipairs(Build()) do
        if not fac or v.side == "B" or v.side == fac then
            for _, s in ipairs(v.stock) do
                if s[1] == id and (not plain or Plain(v, s)) then
                    count = count + 1
                    local d = Dist(v, pc, px, py)
                    local score = d
                    -- confirmed vendors with normal stock first
                    if not v.seen or s[4] % 4 >= 2 then score = score + 1e8 end
                    if s[4] % 2 == 1 or s[4] >= 4 then score = score + 5e7 end
                    -- 25 Dec 2026 (Andreas: the arrow stayed off): a vendor on another continent only when
                    -- this one has none, the arrow has no direction there
                    if d >= 1e6 then score = score + 4e8 end
                    if s[5] then score = score + 4.5e8 end -- sold out when you were there
                    if not bestScore or score < bestScore then best, bestScore, bestD, row = v, score, d, s end
                    break
                end
            end
        end
    end
    if not best then return nil end
    return { v = best, dist = bestD, price = row[2], stack = row[3], flags = row[4], gone = row[5], more = count - 1 }
end

-- Armor and weapons my faction can buy ready-made for gold (29 Dec 2026, Andreas; Upgrades.lua):
-- { { id, price }, ... }, the same table until the vendor list is made anew with something else in it
-- Not these two (29 Dec 2026): Deliana and Mokvar only replace pieces of the level 60 dungeon sets
-- for those who did the quests.
local NO_GEAR = { [230319] = true, [230317] = true }
local gear, gearAll, gearSum
function V.Gear()
    local list = Build()
    if gear and gearAll == list then return gear end
    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not instant then return {} end
    local fac, low, sum = Faction(), {}, 0
    for _, v in ipairs(list) do
        if not NO_GEAR[v.npc] and (not fac or v.side == "B" or v.side == fac) then
            for _, s in ipairs(v.stock) do
                if Plain(v, s) and not s[5] then
                    local price = s[2] / math.max(1, s[3] or 1)
                    if not low[s[1]] or price < low[s[1]] then low[s[1]] = price end
                end
            end
        end
    end
    local out = {}
    for id, price in pairs(low) do
        local _, _, _, loc, _, class = instant(id)
        if (class == 2 or class == 4) and ns.Data.SLOTS[loc] then
            out[#out + 1] = { id = id, price = price }
            sum = sum + id + price
        end
    end
    gearAll = list
    if not gear or sum ~= gearSum then
        table.sort(out, function(a, b) return a.id < b.id end)
        gear, gearSum = out, sum
    end
    return gear
end
function V.ArrowToVendor(v, id) ArrowTo(v, ItemIcon(id)) end

-- Not for gold (24 Dec 2026, Andreas: Haldor went to Redridge for a pattern that costs Favor).
-- The real price is read at the vendor (Gather.lua, LearnVendor) and kept: costSeen[item] = { gold, n, name, ... }.
-- Until then only the name: these profession vendors in Redridge and the Barrens take Favor.
local FAVOR = { [248196] = true, [248197] = true, [248198] = true, [248199] = true, [248200] = true, [248201] = true, [248202] = true,
    [256729] = true, [256730] = true, [256731] = true, [256732] = true, [256733] = true, [256734] = true, [256735] = true }
function V.CostText(id, npc)
    local c = FieldkitDB and FieldkitDB.costSeen and FieldkitDB.costSeen[id]
    if c then
        local t = {}
        if (c[1] or 0) > 0 then t[1] = FK().Coins(c[1]) end
        for i = 2, #c, 2 do t[#t + 1] = c[i] .. " " .. c[i + 1] end
        if #t > 0 then return table.concat(t, " + ") end
    end
    local n = FAVOR[npc] and ns.DB.FavorPrices and ns.DB.FavorPrices()[id] -- from NexusDB 0.1.5 on
    if n then return n .. " " .. TX("Favor", "Händlergunst") end
    return FAVOR[npc] and TX("Favor", "Händlergunst") or TX("other currency", "andere Währung")
end
-- nil: the nearest vendor takes plain gold (or nobody has it)
function V.OtherCost(id)
    local n = id and V.NearestFor(id)
    if not n or (n.flags or 0) % 8 < 4 then return nil end
    return V.CostText(id, n.v.npc)
end

-- Only for Favor (26 Dec 2026, Andreas): a Favor vendor of my faction has it and none takes plain gold.
function V.FavorOnly(id)
    local fac, favor = Faction(), false
    for _, v in ipairs(id and Build() or {}) do
        if not fac or v.side == "B" or v.side == fac then
            for _, s in ipairs(v.stock) do
                if s[1] == id then
                    -- a Favor vendor without a price: only known from your own visit, not marked in the data
                    local gold = s[4] % 8 < 4 and not (FAVOR[v.npc] and (s[2] or 0) == 0)
                    if gold then return false end
                    if FAVOR[v.npc] then favor = true end
                    break
                end
            end
        end
    end
    return favor
end

-- arrow to the nearest vendor of an item (recipe list, recipe book)
function V.ArrowItem(id)
    local n = V.NearestFor(id)
    if not n then
        FK().Print(TX("No vendor known for %s.", "Kein Händler für %s bekannt."):format(ItemName(id)))
        return false
    end
    ArrowTo(n.v, ItemIcon(id))
    FK().Print(TX("Arrow to %s (%s).", "Richtungspfeil zu %s (%s)."):format(n.v.name, ItemName(id)))
    return true
end

-- tooltip lines for the nearest vendor of an item
function V.AddNearestLines(tt, id)
    local n = V.NearestFor(id)
    if not n then return false end
    local zone = ZoneName(n.v.map)
    tt:AddDoubleLine(TX("Nearest vendor", "Nächster Händler"), n.v.name, 1, 0.82, 0, 1, 1, 1)
    tt:AddDoubleLine(zone, DistText(n.dist), 0.7, 0.7, 0.7, 1, 1, 1)
    if n.price and n.price > 0 then
        tt:AddDoubleLine(TX("Price", "Preis") .. (n.stack > 1 and (" (" .. n.stack .. TX(" pieces)", " Stück)")) or ""),
            FK().Coins(n.price), 0.7, 0.7, 0.7, 1, 1, 1)
    elseif (n.flags or 0) % 8 >= 4 then
        tt:AddDoubleLine(TX("Price", "Preis"), V.CostText(id, n.v.npc), 1, 0.82, 0, 1, 0.72, 0.3)
    end
    if n.gone then tt:AddLine(V.GoneText(n.gone), 1, 0.45, 0.3, true) end
    if (n.flags or 0) % 2 == 1 then tt:AddLine(V.FEW, 1, 0.72, 0.3, true) end
    return true
end

------------------------------------------------------------
-- The window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitVendors", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
f:SetSize(W, H)
f:SetPoint("CENTER", 40, 20)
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
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    S().vendPos = { p, rp, x, y }
end)
f:Hide()
tinsert(UISpecialFrames, "FieldkitVendors")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
title:SetText(TX("Fieldkit: vendors", "Fieldkit: Händler"))
local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)
if ns.HelpButton then ns.HelpButton(f, "vendors"):SetPoint("RIGHT", close, "LEFT", -2, 0) end
if ns.HomeButton then ns.HomeButton(f):SetPoint("RIGHT", close, "LEFT", -24, 0) end

local search = CreateFrame("EditBox", "FieldkitVendorsSearch", f, "SearchBoxTemplate")
search:SetSize(W - 44, 22)
search:SetPoint("TOPLEFT", 22, -44)
search:SetAutoFocus(false)
if search.Instructions then search.Instructions:SetText(TX("Search a vendor or an item", "Händler oder Gegenstand suchen")) end

local function Tip(w, head, text)
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(head, 1, 1, 1)
        if text then GameTooltip:AddLine(text, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end

-- small flat buttons (as in the workbench)
local function Flat(text, w)
    local b = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(w, 22)
    if b.SetBackdrop then
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    end
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(text)
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    function b:SetOn(on)
        if self.SetBackdropColor then
            self:SetBackdropColor(on and 0.23 or 0.1, on and 0.18 or 0.09, on and 0.08 or 0.07, 0.95)
            self:SetBackdropBorderColor(on and 1 or 0.35, on and 0.82 or 0.3, on and 0 or 0.2, 1)
        end
        self.text:SetTextColor(on and 1 or 0.75, on and 0.82 or 0.7, on and 0 or 0.6)
    end
    b:SetOn(false)
    return b
end

local Refresh, Fill

local RANGES = {
    { v = "zone", l = TX("Zone", "Zone"), tip = TX("Only vendors in this zone.", "Nur Händler in dieser Zone.") },
    { v = "near", l = TX("Around", "Umgebung"), tip = TX("This zone and the zones next to it (about 2000 yards).", "Diese Zone und die Zonen daneben (etwa 1800 Meter).") },
    { v = "cont", l = TX("Continent", "Kontinent"), tip = TX("Every vendor on this continent.", "Alle Händler auf diesem Kontinent.") },
}
local rangeBtns = {}
local x0 = 22
for _, r in ipairs(RANGES) do
    local b = Flat(r.l, 66)
    b:SetPoint("TOPLEFT", x0, -72)
    x0 = x0 + 70
    b.v = r.v
    b:SetScript("OnClick", function() S().vendRange = r.v; Refresh() end)
    Tip(b, r.l, r.tip)
    rangeBtns[#rangeBtns + 1] = b
end
local facBtn = Flat(TX("My faction", "Meine Fraktion"), 100)
facBtn:SetPoint("TOPLEFT", x0 + 8, -72)
facBtn:SetScript("OnClick", function() S().vendFaction = (S().vendFaction == false); Refresh() end)
Tip(facBtn, TX("Only my faction", "Nur meine Fraktion"),
    TX("On: only vendors of your faction and neutral ones.", "An: nur Händler deiner Fraktion und neutrale."))
local repBtn = Flat(TX("Repairs", "Reparatur"), 80)
repBtn:SetPoint("TOPLEFT", facBtn, "TOPRIGHT", 4, 0)
repBtn:SetScript("OnClick", function() S().vendRepair = not S().vendRepair; Refresh() end)
Tip(repBtn, TX("Repairs", "Reparatur"),
    TX("On: only vendors that repair (seen or probably).", "An: nur Händler, die reparieren (gesehen oder vermutlich)."))

local repArrow = Flat(TX("Arrow to the nearest repair", "Richtungspfeil zum nächsten Reparierer"), DE and 250 or 190)
repArrow:SetPoint("TOPLEFT", 22, -100)
repArrow.icon = repArrow:CreateTexture(nil, "ARTWORK")
repArrow.icon:SetSize(16, 16)
repArrow.icon:SetPoint("LEFT", 4, 0)
repArrow.icon:SetTexture(REPAIR_ICON)
repArrow.text:ClearAllPoints()
repArrow.text:SetPoint("LEFT", repArrow.icon, "RIGHT", 4, 0)
repArrow:SetScript("OnClick", function() V.ArrowRepair() end)
Tip(repArrow, TX("Nearest repair", "Nächster Reparierer"),
    TX("Sets the arrow to the nearest vendor of your faction who repairs. Also /fk reparatur.",
        "Setzt den Richtungspfeil zum nächsten Händler deiner Fraktion, der repariert. Auch /fk reparatur."))

local count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
count:SetPoint("TOPRIGHT", -26, -106)
count:SetJustifyH("RIGHT")

local list = CreateFrame("Frame", nil, f)
list:SetPoint("TOPLEFT", 16, -128)
list:SetPoint("BOTTOMRIGHT", -26, 30)

local credit = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
credit:SetPoint("BOTTOMLEFT", 20, 13)
credit:SetText(TX("Data: ForeverDB.net (https://foreverdb.net) and your own visits", "Daten: ForeverDB.net (https://foreverdb.net) und deine eigenen Besuche"))

local slider = CreateFrame("Slider", nil, f)
slider:SetOrientation("VERTICAL")
slider:SetPoint("TOPLEFT", list, "TOPRIGHT", 4, 0)
slider:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 4, 0)
slider:SetWidth(8)
local track = slider:CreateTexture(nil, "BACKGROUND")
track:SetAllPoints(); track:SetColorTexture(0, 0, 0, 0.5)
slider:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
slider:GetThumbTexture():SetSize(8, 40)
slider:GetThumbTexture():SetVertexColor(1, 0.82, 0, 0.6)
slider:SetMinMaxValues(0, 0)
slider:SetValueStep(1)
slider:SetObeyStepOnDrag(true)

local empty = f:CreateFontString(nil, "OVERLAY", "GameFontDisable")
empty:SetPoint("TOP", list, "TOP", 0, -30)
empty:SetWidth(W - 80)

local shown, rows = {}, {}
local open = {}       -- npc -> unfolded
local offset = 0
local needle

------------------------------------------------------------
-- Building the list
------------------------------------------------------------
local function Relevant(v, want)
    for _, s in ipairs(v.stock) do
        if want[s[1]] then return true end
    end
    return false
end

local function Matches(v)
    if not needle then return true, nil end
    local vendorHit = v.name:lower():find(needle, 1, true) or (v.title and v.title:lower():find(needle, 1, true))
    local items
    for _, s in ipairs(v.stock) do
        local n = ItemName(s[1], true)
        if n:lower():find(needle, 1, true) then
            items = items or {}
            items[s[1]] = true
        end
    end
    return (vendorHit or items) and true or false, (not vendorHit) and items or nil
end

local function Layout()
    wipe(shown)
    local s = S()
    local range = s.vendRange or "near"
    local onlyFac = s.vendFaction ~= false
    local fac = Faction()
    local pc, px, py, pmap = PlayerWorld()
    local want = Wanted()
    local cands = {}
    for _, v in ipairs(Build()) do
        if not onlyFac or not fac or v.side == "B" or v.side == fac then
            if not s.vendRepair or RepairsMaybe(v) then
                local ok, items = Matches(v)
                if ok then
                    local d = Dist(v, pc, px, py)
                    local inRange
                    if needle then
                        inRange = true -- a search looks everywhere, nearest first
                    elseif range == "zone" then
                        inRange = (pmap and v.map == pmap) or (d < 1e6 and pmap and ZoneName(v.map) == ZoneName(pmap))
                    elseif range == "near" then
                        inRange = (pmap and v.map == pmap) or d <= AROUND
                    else
                        inRange = d < 1e6
                    end
                    if inRange then
                        cands[#cands + 1] = { v = v, d = d, items = items, green = Relevant(v, want) }
                    end
                end
            end
        end
    end
    table.sort(cands, function(a, b)
        if a.d ~= b.d then return a.d < b.d end
        return a.v.name < b.v.name
    end)
    local max = needle and 80 or 400
    for i, c in ipairs(cands) do
        if i > max then break end
        shown[#shown + 1] = { kind = "vendor", c = c }
        local unfold = open[c.v.npc]
        if c.items and open[c.v.npc] == nil then unfold = true end
        if unfold then
            local items = {}
            for _, st in ipairs(c.v.stock) do
                if not c.items or c.items[st[1]] then items[#items + 1] = st end
            end
            -- what matters to you first, then by name
            table.sort(items, function(a, b)
                local wa, wb = want[a[1]] and 0 or 1, want[b[1]] and 0 or 1
                if wa ~= wb then return wa < wb end
                return ItemName(a[1]) < ItemName(b[1])
            end)
            for _, st in ipairs(items) do shown[#shown + 1] = { kind = "item", st = st, v = c.v, want = want[st[1]] } end
            if #items == 0 then
                shown[#shown + 1] = { kind = "info", text = GREY .. TX("Fieldkit does not know what this vendor sells.", "Fieldkit weiß nicht, was dieser Händler verkauft.") .. "|r" }
            end
        end
    end
    if needle then
        count:SetText(GREY .. TX("%d vendors found", "%d Händler gefunden"):format(#cands) .. "|r")
    else
        count:SetText(GREY .. TX("%d vendors", "%d Händler"):format(#cands) .. "|r")
    end
    if #cands == 0 then
        empty:SetText(needle and TX("No vendor sells that.", "Kein Händler verkauft das.")
            or (range == "zone" and TX("No vendor known in this zone. Try \"Around\".", "In dieser Zone ist kein Händler bekannt. Versuch \"Umgebung\".")
            or TX("No vendor known here.", "Hier ist kein Händler bekannt.")))
        empty:Show()
    else
        empty:Hide()
    end
end

------------------------------------------------------------
-- Rows
------------------------------------------------------------
local function VendorTooltip(self, c)
    local v = c.v
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(v.name, c.green and 0.25 or 1, 1, c.green and 0.25 or 1)
    if v.title then GameTooltip:AddLine("<" .. v.title .. ">", 0.8, 0.8, 0.8) end
    GameTooltip:AddDoubleLine(ZoneName(v.map) .. string.format(" (%.1f, %.1f)", v.x, v.y), DistText(c.d), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
    if c.green then
        GameTooltip:AddLine(TX("Sells something for your professions.", "Verkauft etwas für deine Berufe."), 0.25, 1, 0.25, true)
    end
    if v.repair == true then
        GameTooltip:AddLine(TX("Repairs (seen).", "Repariert (gesehen)."), 1, 1, 1)
    elseif v.repair == "guess" then
        GameTooltip:AddLine(TX("Probably repairs (from the title, not seen yet).", "Repariert vermutlich (nach dem Titel, noch nicht gesehen)."), 0.7, 0.7, 0.7, true)
    elseif v.repair == false then
        GameTooltip:AddLine(TX("Does not repair (seen).", "Repariert nicht (gesehen)."), 0.7, 0.7, 0.7)
    end
    if not v.seen then
        GameTooltip:AddLine(TX("Not seen in Forever yet (Classic data).", "In Forever noch nicht gesehen (Classic-Daten)."), 1, 0.5, 0.25, true)
    end
    if v.side == "B" then GameTooltip:AddLine(TX("Neutral", "Neutral"), 0.7, 0.7, 0.7)
    elseif v.side ~= Faction() then GameTooltip:AddLine(TX("Other faction", "Andere Fraktion"), 1, 0.3, 0.3) end
    GameTooltip:AddLine(TX("Click: show what they sell.", "Klick: zeigt, was er verkauft."), 0.5, 0.75, 1, true)
    GameTooltip:AddLine(TX("Right-click or arrow: set the arrow.", "Rechtsklick oder Richtungspfeil: Richtungspfeil setzen."), 0.5, 0.75, 1, true)
    GameTooltip:Show()
end

local function ItemTooltip(self, d)
    local st = d.st
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not pcall(GameTooltip.SetItemByID, GameTooltip, st[1]) then GameTooltip:SetText(ItemName(st[1])) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
    if st[4] % 8 >= 4 then
        GameTooltip:AddDoubleLine(TX("Price", "Preis"), V.CostText(st[1], d.v and d.v.npc), 1, 0.82, 0, 1, 0.72, 0.3)
    elseif st[2] > 0 then
        GameTooltip:AddDoubleLine(TX("Price", "Preis") .. (st[3] > 1 and (" (" .. st[3] .. TX(" pieces)", " Stück)")) or ""), FK().Coins(st[2]), 1, 0.82, 0, 1, 1, 1)
    end
    if st[4] % 2 == 1 then GameTooltip:AddLine(TX("Limited stock: comes back after a while.", "Begrenzter Vorrat: kommt nach einer Weile wieder."), 1, 0.5, 0.25, true) end
    if st[4] >= 8 then GameTooltip:AddLine(TX("Needs reputation with the vendor's faction.", "Braucht Ruf bei der Fraktion des Händlers."), 1, 0.5, 0.25, true) end
    if st[4] % 4 >= 2 then GameTooltip:AddLine(TX("Not seen in Forever yet.", "In Forever noch nicht gesehen."), 0.7, 0.7, 0.7) end
    if d.want == "mat" then
        GameTooltip:AddLine(TX("A material for your professions.", "Material für deine Berufe."), 0.25, 1, 0.25, true)
    elseif d.want == "recipe" then
        GameTooltip:AddLine(TX("A recipe you can still learn.", "Ein Rezept, das du noch lernen kannst."), 0.25, 1, 0.25, true)
    end
    local ri = RecipeItems()[st[1]]
    if ri and ns.Chars and ns.Chars.WhoKnows then
        local who = ns.Chars.WhoKnows(ri.spell)
        if who then GameTooltip:AddDoubleLine(TX("Known by", "Kennt"), who, 1, 0.82, 0, 0.25, 1, 0.25) end
    end
    GameTooltip:AddLine(TX("Shift + click: link in the chat.", "Umschalt + Klick: Link in den Chat."), 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function RowEnter(self)
    local d = self.d
    if not d then return end
    if d.kind == "vendor" then VendorTooltip(self, d.c)
    elseif d.kind == "item" then ItemTooltip(self, d) end
end

local function RowClick(self, button)
    local d = self.d
    if not d then return end
    if d.kind == "vendor" then
        if button == "RightButton" then ArrowTo(d.c.v, VENDOR_ICON); return end
        local npc = d.c.v.npc
        local now = open[npc]
        if now == nil then now = d.c.items ~= nil end
        open[npc] = not now
        Layout(); Fill()
    elseif d.kind == "item" then
        if IsModifiedClick and IsModifiedClick("CHATLINK") then
            local _, il = ((C_Item and C_Item.GetItemInfo) or GetItemInfo)(d.st[1])
            if il and ChatEdit_InsertLink then ChatEdit_InsertLink(il) end
        elseif button == "RightButton" then
            ArrowTo(d.v, ItemIcon(d.st[1]))
        end
    end
end

local function GetRow(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, list)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    r:SetPoint("RIGHT", list, "RIGHT", 0, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetPoint("TOPLEFT", 0, -1); r.bg:SetPoint("BOTTOMRIGHT", 0, 1)
    r.bg:SetColorTexture(1, 1, 1, 0.04)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(14, 14)
    r.dist = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.dist:SetPoint("RIGHT", -4, 0)
    r.dist:SetWidth(64)
    r.dist:SetJustifyH("RIGHT")
    -- arrow button left of the distance
    r.arrow = CreateFrame("Button", nil, r)
    r.arrow:SetSize(16, 16)
    r.arrow:SetPoint("RIGHT", r.dist, "LEFT", -4, 0)
    r.arrow.tex = r.arrow:CreateTexture(nil, "ARTWORK")
    r.arrow.tex:SetAllPoints()
    r.arrow.tex:SetTexture(ARROW_ICON)
    r.arrow:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    r.arrow:SetScript("OnClick", function()
        local d = r.d
        if d and d.kind == "vendor" then ArrowTo(d.c.v, VENDOR_ICON) end
    end)
    r.arrow:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(TX("Arrow", "Richtungspfeil"), 1, 1, 1)
        GameTooltip:AddLine(TX("Sets the arrow to this vendor.", "Setzt den Richtungspfeil zu diesem Händler."), 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    r.arrow:SetScript("OnLeave", GameTooltip_Hide)
    r.rep = r:CreateTexture(nil, "ARTWORK")
    r.rep:SetSize(14, 14)
    r.rep:SetPoint("RIGHT", r.arrow, "LEFT", -4, 0)
    r.rep:SetTexture(REPAIR_ICON)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -4, 0)
    r.right:SetJustifyH("RIGHT")
    r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.left:SetJustifyH("LEFT"); r.left:SetWordWrap(false)
    r:SetScript("OnEnter", RowEnter)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnClick", RowClick)
    rows[i] = r
    return r
end

local function NumRows()
    local h = list:GetHeight()
    if not h or h <= 0 then h = H - 160 end
    return math.max(1, math.floor(h / ROW_H))
end

local function PriceText(st, npc)
    local notes = ""
    if st[4] % 2 == 1 then notes = notes .. ORANGE .. TX("limited", "begrenzt") .. "|r  " end
    if st[4] >= 8 then notes = notes .. ORANGE .. TX("reputation", "Ruf") .. "|r  " end
    if st[4] % 8 >= 4 then return notes .. GOLD .. V.CostText(st[1], npc) .. "|r" end
    if st[2] <= 0 then return notes end
    return notes .. FK().Coins(st[2]) .. (st[3] > 1 and (GREY .. " /" .. st[3] .. "|r") or "")
end

Fill = function()
    local n = NumRows()
    local max = math.max(0, #shown - n)
    if offset > max then offset = max end
    slider:SetMinMaxValues(0, max)
    slider:SetShown(max > 0)
    local pc, px, py = PlayerWorld()
    for i = 1, math.max(n, #rows) do
        local row = GetRow(i)
        local d = (i <= n) and shown[offset + i] or nil
        row.d = d
        row.bg:Hide(); row.icon:Hide(); row.arrow:Hide(); row.rep:Hide()
        row.left:ClearAllPoints()
        row.left:SetText(""); row.right:SetText(""); row.dist:SetText("")
        row.left:SetFontObject("GameFontHighlight")
        if not d then
            row:Hide()
        else
            row:Show()
            if d.kind == "vendor" then
                local c, v = d.c, d.c.v
                row.bg:Show()
                local unfold = open[v.npc]
                if unfold == nil then unfold = c.items ~= nil end
                local col = c.green and GREEN or GREY
                local sub = v.title and ("  " .. GREY .. v.title .. "|r") or ""
                if needle or (S().vendRange or "near") ~= "zone" then
                    local pm = PlayerMap()
                    if pm and v.map ~= pm then sub = sub .. "  |cff707070" .. ZoneName(v.map) .. "|r" end
                end
                row.left:SetPoint("LEFT", 4, 0)
                row.left:SetPoint("RIGHT", row.rep, "LEFT", -4, 0)
                row.left:SetText(GREY .. (unfold and "- " or "+ ") .. "|r" .. col .. v.name .. "|r" .. sub)
                row.arrow:Show()
                if v.repair == true or v.repair == "guess" then
                    row.rep:Show()
                    row.rep:SetDesaturated(v.repair == "guess")
                    row.rep:SetAlpha(v.repair == "guess" and 0.55 or 1)
                end
                c.d = Dist(v, pc, px, py)
                row.dist:SetText(DistText(c.d))
            elseif d.kind == "item" then
                local st = d.st
                row.left:SetFontObject("GameFontHighlightSmall")
                row.icon:Show()
                row.icon:SetTexture(ItemIcon(st[1]))
                row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT", 20, 0)
                local pt = st[5] and ("|cffff7350" .. TX("sold out", "ausverkauft") .. "|r") or PriceText(st, d.v and d.v.npc)
                row.right:SetText(pt)
                row.left:SetPoint("LEFT", 38, 0)
                row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
                local ri = RecipeItems()[st[1]]
                local known = ri and not d.want and FK().Known(ri.key, ri.spell)
                local col = d.want and GREEN or GREY
                row.left:SetText(col .. ItemName(st[1]) .. "|r" .. (known and (" " .. GREY .. TX("(known)", "(bekannt)") .. "|r") or ""))
            elseif d.kind == "info" then
                row.left:SetFontObject("GameFontHighlightSmall")
                row.left:SetPoint("LEFT", 20, 0)
                row.left:SetText(d.text)
            end
        end
    end
    slider:SetValue(offset)
end

local function UpdateButtons()
    local s = S()
    for _, b in ipairs(rangeBtns) do b:SetOn((s.vendRange or "near") == b.v and not needle) end
    facBtn:SetOn(s.vendFaction ~= false)
    repBtn:SetOn(s.vendRepair and true or false)
end

Refresh = function()
    if not f:IsShown() then return end
    offset = 0
    UpdateButtons()
    Layout()
    Fill()
end
V.Refresh = function() V.Dirty(); Refresh() end

slider:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v + 0.5)
    if v ~= offset then offset = v; Fill() end
end)
f:SetScript("OnMouseWheel", function(_, delta)
    local _, max = slider:GetMinMaxValues()
    offset = math.max(0, math.min(max, offset - delta * 3))
    Fill()
end)
list:SetScript("OnSizeChanged", function() if f:IsShown() then Fill() end end)

search:HookScript("OnTextChanged", function(self)
    local t = self:GetText()
    t = t and t:gsub("^%s+", ""):gsub("%s+$", "") or ""
    local nd = (#t >= 2) and t:lower() or nil
    if nd ~= needle then
        needle = nd
        wipe(open)
        Refresh()
    end
end)

-- distances while you walk; the zone list again when you change zone
local tick = 0
f:SetScript("OnUpdate", function(_, el)
    tick = tick + el
    if tick < 1 then return end
    tick = 0
    Fill()
end)
local ev = CreateFrame("Frame")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("MERCHANT_CLOSED")
ev:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_CLOSED" then V.Dirty() end
    if f:IsShown() then Refresh() end
end)

f:SetScript("OnShow", function()
    f:Raise()
    local p = S().vendPos
    if ns.Cascade and ns.Cascade(f) then p = nil end
    if p then
        f:ClearAllPoints()
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    end
    wantedAt = 0
    Refresh()
end)

-- /fk haendler <text>: open the window with a search
function V.Search(text)
    f:Show()
    search:SetText(text or "")
end
V._shown = shown -- Upgrades.lua looks whether the search found something

function V.Toggle()
    if f:IsShown() then f:Hide() else f:Show() end
end
function V.Show() f:Show() end

------------------------------------------------------------
-- Anvils, forges and cooking fires (14 Dec 2026, Andreas): the nearest one with the arrow.
-- Classic positions from CMaNGOS (NexusDB) plus the places Fieldkit saw in Forever:
-- whenever you craft a recipe that needs one, your position is kept in NexusDB.
-- Not for cooking fires (24 Dec 2026, Andreas): the game does not say whether it was a fixed one
-- or a campfire of a player, which is gone after a few minutes. Only fixed fires from the data
-- count; fires kept by older versions are ignored.
-- Wording (Andreas): "Schmiede" and "Amboss", never "Schmiedeesse".
------------------------------------------------------------
local STATION = {
    anvil = { name = TX("Anvil", "Amboss"), to = TX("Arrow to the nearest anvil", "Richtungspfeil zum nächsten Amboss"),
        icon = "Interface\\Icons\\Trade_BlackSmithing", profs = { "blacksmithing", "engineering" } },
    forge = { name = TX("Forge", "Schmiede"), to = TX("Arrow to the nearest forge", "Richtungspfeil zur nächsten Schmiede"),
        icon = "Interface\\Icons\\Spell_Fire_FlameBlades", profs = { "blacksmithing", "mining" } },
    fire = { name = TX("Cooking fire", "Kochfeuer"), to = TX("Arrow to the nearest cooking fire", "Richtungspfeil zum nächsten Kochfeuer"),
        icon = "Interface\\Icons\\Spell_Fire_Fire", profs = { "cooking" } },
    -- 27 Dec 2026 (Andreas): for everybody, by side
    mailbox = { name = TX("Mailbox", "Briefkasten"), to = TX("Arrow to the nearest mailbox", "Richtungspfeil zum nächsten Briefkasten"),
        icon = "Interface\\Minimap\\Tracking\\Mailbox", sides = true },
    auction = { name = TX("Auction house", "Auktionshaus"), to = TX("Arrow to the nearest auction house", "Richtungspfeil zum nächsten Auktionshaus"),
        icon = "Interface\\Minimap\\Tracking\\Auctioneer", sides = true },
}
V.STATION_ORDER = { "mailbox", "auction", "anvil", "forge", "fire" }
V.STATION = STATION
local CONT_MAP = { [0] = 1415, [1] = 1414 } -- Eastern Kingdoms, Kalimdor

-- which kind a requirement of a recipe means ("Amboss", "Schmiedeesse", "Kochfeuer", ...)
local function StationKind(text)
    if type(text) ~= "string" then return nil end
    local t = text:lower()
    if t:find("anvil", 1, true) or t:find("amboss", 1, true) then return "anvil" end
    if t:find("forge", 1, true) or t:find("schmiede", 1, true) then return "forge" end
    if t:find("fire", 1, true) or t:find("feuer", 1, true) then return "fire" end
end

local function Requirements(recipeID)
    local T = C_TradeSkillUI
    if not (recipeID and T and T.GetRecipeRequirements) then return nil end
    local ok, reqs = pcall(T.GetRecipeRequirements, recipeID)
    if ok and type(reqs) == "table" then return reqs end
end

-- does this character need it at all?
function V.StationWanted(kind)
    if not STATION[kind].profs then return true end
    local c = FK() and FK().Char()
    local profs = c and c.profs or {}
    for _, k in ipairs(STATION[kind].profs) do if profs[k] then return true end end
    return false
end

-- fires near a vendor are in a town or camp (not in a camp of hostile creatures): first
local townCache = {}
local vendorCells
local function VendorCells()
    if vendorCells then return vendorCells end
    vendorCells = {}
    for _, n in pairs(VD().npcs or {}) do
        local c, x, y = WorldPos(n[2], n[3], n[4])
        if c then
            local k = c .. ":" .. math.floor(x / 100) .. ":" .. math.floor(y / 100)
            local cell = vendorCells[k]
            if not cell then cell = {}; vendorCells[k] = cell end
            cell[#cell + 1] = { x, y }
        end
    end
    return vendorCells
end
local function InTown(c, x, y)
    local key = c .. ":" .. x .. ":" .. y
    local v = townCache[key]
    if v ~= nil then return v end
    v = false
    local cells = VendorCells()
    local cx, cy = math.floor(x / 100), math.floor(y / 100)
    for dx = -1, 1 do
        for dy = -1, 1 do
            for _, p in ipairs(cells[c .. ":" .. (cx + dx) .. ":" .. (cy + dy)] or {}) do
                if (p[1] - x) ^ 2 + (p[2] - y) ^ 2 < 60 * 60 then v = true; break end
            end
        end
    end
    townCache[key] = v
    return v
end

-- the nearest one on this continent: { cont, wx, wy, dist, seen } or nil
function V.NearestStation(kind)
    local pc, px, py = PlayerWorld()
    if not pc then return nil end
    local best, bestScore
    local function Try(c, x, y, seen)
        if c ~= pc then return end
        local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
        local score = d
        -- fires out in the wild are often in camps of hostile creatures
        if kind == "fire" and not seen and not InTown(c, x, y) then score = score + 250 end
        if not bestScore or score < bestScore then best, bestScore = { cont = c, wx = x, wy = y, dist = d, seen = seen }, score end
    end
    if STATION[kind].sides then
        local side = Faction() or "N"
        local function All(s, near)
            local list = ns.StationData and ns.StationData[kind .. s] or {}
            for i = 1, #list, 3 do
                if not near or list[i] == pc and (list[i + 1] - px) ^ 2 + (list[i + 2] - py) ^ 2 < near * near then
                    Try(list[i], list[i + 1], list[i + 2], false)
                end
            end
        end
        All(side)
        for _, p in ipairs(ns.DB.StationVisits(kind .. side)) do Try(p[1], p[2], p[3], true) end
        -- a neutral auction house has its own goods: only when you are in that town, or there is no other
        All("N", kind == "auction" and best and 400 or nil)
        return best
    end
    local list = ns.StationData and ns.StationData[kind] or {}
    for i = 1, #list, 3 do Try(list[i], list[i + 1], list[i + 2], false) end
    if kind ~= "fire" then
        for _, p in ipairs(ns.DB.StationVisits(kind)) do Try(p[1], p[2], p[3], true) end
    end
    return best
end

-- world position to a map waypoint
local function WayFromWorld(c, x, y)
    if not (C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
    local ok, map, pos = pcall(C_Map.GetMapPosFromWorldPos, c, CreateVector2D(x, y))
    if not ok or not map or not pos then
        ok, map, pos = pcall(C_Map.GetMapPosFromWorldPos, c, CreateVector2D(x, y), CONT_MAP[c])
    end
    if not ok or not map or not pos then return nil end
    local mx, my = pos.x, pos.y
    if pos.GetXY then mx, my = pos:GetXY() end
    if type(mx) ~= "number" then return nil end
    return map, mx * 100, my * 100
end

function V.ArrowStation(kind)
    local st = STATION[kind]
    local n = V.NearestStation(kind)
    local map, x, y
    if n then map, x, y = WayFromWorld(n.cont, n.wx, n.wy) end
    if not map then
        FK().Print(TX("No %s known on this continent.", "Auf diesem Kontinent nicht bekannt: %s."):format(st.name))
        return false
    end
    FK().SetWaypoint({ map = map, x = x, y = y, name = st.name, title = ZoneName(map), icon = st.icon })
    FK().Print(TX("Arrow to the nearest %s (%s).", "Richtungspfeil: %s, %s entfernt."):format(st.name, DistText(n.dist)))
    return true
end

-- learning: a recipe that needs a station was crafted here, so one is close by
local function Learn(spellID)
    local reqs = Requirements(spellID)
    if not reqs then return end
    local pc, px, py = PlayerWorld()
    if not pc then return end
    for _, r in ipairs(reqs) do
        local kind = StationKind(r.name)
        if kind and kind ~= "fire" then -- a fire may be your own campfire
            ns.DB.SeeStation(kind, pc, px, py)
        end
    end
end

------------------------------------------------------------
-- On the recipe page: a small button when the recipe needs a station that is not close by
------------------------------------------------------------
local stBtn, stKind
local function MakeStationButton(form)
    if stBtn then return stBtn end
    stBtn = CreateFrame("Button", "FieldkitStationButton", form, BackdropTemplateMixin and "BackdropTemplate" or nil)
    stBtn:SetHeight(20)
    if stBtn.SetBackdrop then
        stBtn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        stBtn:SetBackdropColor(0.1, 0.09, 0.07, 0.95)
        stBtn:SetBackdropBorderColor(1, 0.82, 0, 0.8)
    end
    stBtn.icon = stBtn:CreateTexture(nil, "ARTWORK")
    stBtn.icon:SetSize(14, 14)
    stBtn.icon:SetPoint("LEFT", 4, 0)
    stBtn.icon:SetTexture(ARROW_ICON)
    stBtn.text = stBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    stBtn.text:SetPoint("LEFT", stBtn.icon, "RIGHT", 4, 0)
    stBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    stBtn:SetScript("OnClick", function() if stKind then V.ArrowStation(stKind) end end)
    stBtn:SetScript("OnEnter", function(self)
        if not stKind then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(TX("This recipe needs close by: %s.", "Dieses Rezept braucht in der Nähe: %s."):format(STATION[stKind].name), 1, 1, 1, true)
        local n = V.NearestStation(stKind)
        if n then GameTooltip:AddDoubleLine(TX("Nearest", "Nächster"), DistText(n.dist), 1, 0.82, 0, 1, 1, 1) end
        GameTooltip:AddLine(TX("Click: set the arrow.", "Klick: Richtungspfeil setzen."), 0.5, 0.75, 1, true)
        GameTooltip:Show()
    end)
    stBtn:SetScript("OnLeave", GameTooltip_Hide)
    stBtn:Hide()
    return stBtn
end

local function UpdateStationButton(form, recipeID)
    local b = MakeStationButton(form)
    stKind = nil
    for _, r in ipairs(Requirements(recipeID) or {}) do
        local kind = StationKind(r.name)
        if kind and not r.met then stKind = kind; break end
    end
    if not stKind then b:Hide(); return end
    local n = V.NearestStation(stKind)
    b.text:SetText(STATION[stKind].name .. (n and ("  |cffd0d0d0" .. DistText(n.dist) .. "|r") or ""))
    b:SetWidth(b.text:GetStringWidth() + 30)
    b:ClearAllPoints()
    local req = form.RequiredTools
    if req and req.IsShown and req:IsShown() then
        b:SetPoint("LEFT", req, "RIGHT", 8, 0)
    else
        b:SetPoint("TOPRIGHT", form, "TOPRIGHT", -14, -14)
    end
    b:Show()
end

local hooked = false
local function HookForm()
    if hooked then return end
    local PF = _G.ProfessionsFrame
    local form = PF and PF.CraftingPage and PF.CraftingPage.SchematicForm
    if not form then return end
    hooked = true
    if form.Init then
        hooksecurefunc(form, "Init", function(self, info)
            local id = type(info) == "table" and info.recipeID or nil
            pcall(UpdateStationButton, self, id)
        end)
    end
    -- walking up to an anvil: check again every two seconds while the page is open
    local t = 0
    form:HookScript("OnUpdate", function(self, el)
        t = t + el
        if t < 2 then return end
        t = 0
        local info = self.GetRecipeInfo and select(2, pcall(self.GetRecipeInfo, self))
        if type(info) == "table" and info.recipeID then pcall(UpdateStationButton, self, info.recipeID) end
    end)
end

-- mailboxes and auction houses you use are kept too, if the data has none close by (new places
-- of Forever), for your side
local function LearnPlace(kind)
    if IsInInstance and IsInInstance() then return end
    local pc, px, py = PlayerWorld()
    if not pc then return end
    for _, s in ipairs({ "A", "H", "N" }) do
        local list = ns.StationData and ns.StationData[kind .. s] or {}
        for i = 1, #list, 3 do
            if list[i] == pc and (list[i + 1] - px) ^ 2 + (list[i + 2] - py) ^ 2 < 30 * 30 then return end
        end
    end
    ns.DB.SeeStation(kind .. (Faction() or "N"), pc, px, py)
end

local sev = CreateFrame("Frame")
sev:RegisterEvent("TRADE_SKILL_SHOW")
sev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player") -- not the casts of everybody around you
sev:RegisterEvent("MAIL_SHOW")
sev:RegisterEvent("AUCTION_HOUSE_SHOW")
sev:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if event == "TRADE_SKILL_SHOW" then
        pcall(HookForm)
    elseif event == "MAIL_SHOW" then
        pcall(LearnPlace, "mailbox")
    elseif event == "AUCTION_HOUSE_SHOW" then
        pcall(LearnPlace, "auction")
    elseif unit == "player" and spellID then
        pcall(Learn, spellID)
    end
end)
