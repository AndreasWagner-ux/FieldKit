-- Fieldkit [Forever] - on the way: the small window while you gather (25 Dec 2026, Andreas)
-- Started with "Take me there" or "Start the round" (Hunt.lua). It leads with the arrow from one good spot
-- to the next, counts what you pick up, how much per hour and how long it still takes, and says when
-- something one of your characters needs is complete. It stays open when the other windows close.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local PL, HU = ns.Places, ns.Hunt

local FA = {}
ns.Farm = FA

local DE = GetLocale() == "deDE"
local TX = ns.TX
local function FK() return ns.FK end
local function S() return FieldkitDB and FieldkitDB.settings or {} end
local GREY, GREEN = "|cff9d9d9d", "|cff5fd75f"
local MEDIA = "Interface\\AddOns\\Fieldkit\\"

local NEAR = 45      -- yards: at the spot, the arrow goes on to the next one when you leave it or gather there
local PAUSE = 180    -- seconds without a find that still count as gathering
local KEEP = 1800    -- seconds: a round older than this is not continued after logging in

local f, run, ticker
local mine = false   -- the arrow is being set by this file
local Refresh

local function Save() local c = FK().Char(); if c then c.farm = run end end

------------------------------------------------------------
-- how much is needed: what the characters miss, and what is in the bags already
------------------------------------------------------------
-- what is always inside of something (clam meat): the closed ones count as well
local function Inside(id)
    local f = ns.DB and rawget(ns.DB, "Inside")
    local ok, t = pcall(f or error)
    return ok and t or {}, ok and t and t[id]
end
local function Bags(id)
    local _, box = Inside(id)
    return (FK().BagCount(id) or 0) + (box and FK().BagCount(box) or 0)
end
local function Goal(id)
    local goal, who, me = 0, {}, false
    for _, n in ipairs(PL.Needs({ id }, true)) do
        goal = goal + n[2]
        if n[3] then me = true else who[#who + 1] = n[1] end
    end
    -- your own number is what is still missing, the bags are not in it
    if me then goal = goal + Bags(id); table.insert(who, 1, TX("you", "dich")) end
    return goal > 0 and goal or nil, table.concat(who, ", ")
end

------------------------------------------------------------
-- window
------------------------------------------------------------
local WIDE = 264
local function Build()
    f = CreateFrame("Frame", "FieldkitFarm", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(WIDE, 240)
    HU.Box(f, 0.07, 0.06, 0.04, 0.94)
    f:SetFrameStrata("MEDIUM"); f:SetMovable(true); f:EnableMouse(true); f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        S().farmPos = { p, rp, x, y }
    end)
    f:Hide()
    local bar = f:CreateTexture(nil, "BACKGROUND", nil, 2)
    bar:SetPoint("TOPLEFT", 1, -1); bar:SetPoint("TOPRIGHT", -1, -1); bar:SetHeight(28)
    bar:SetColorTexture(0.15, 0.115, 0.07, 1)
    f.title = HU.Text(f, "GameFontNormal"); f.title:SetPoint("TOPLEFT", 12, -9); f.title:SetPoint("RIGHT", -30, 0)
    local x = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    x:SetPoint("TOPRIGHT", 2, 2)
    if x.SetScale then x:SetScale(0.85) end
    x:SetScript("OnClick", function() FA.Stop() end)

    local ring = CreateFrame("Frame", nil, f)
    ring:SetPoint("TOPLEFT", 12, -38); ring:SetSize(84, 84)
    f.ring = ring
    f.back = ring:CreateTexture(nil, "BACKGROUND"); f.back:SetAllPoints()
    f.back:SetTexture(MEDIA .. "Fieldkit_ring"); f.back:SetTexCoord(7 / 8, 1, 3 / 4, 1); f.back:SetVertexColor(0.02, 0.02, 0.02, 0.9)
    f.fill = ring:CreateTexture(nil, "ARTWORK"); f.fill:SetAllPoints()
    f.fill:SetTexture(MEDIA .. "Fieldkit_ring"); f.fill:SetVertexColor(1, 0.71, 0.18, 1)
    f.icon = ring:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(44, 44); f.icon:SetPoint("CENTER"); f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.num = HU.Text(ring, "GameFontHighlightHuge", "CENTER"); f.num:SetPoint("CENTER", 0, 5)
    f.of = HU.Text(ring, nil, "CENTER"); f.of:SetPoint("CENTER", 0, -13)

    f.item = HU.Text(f, "GameFontHighlight"); f.item:SetPoint("TOPLEFT", 108, -42); f.item:SetPoint("RIGHT", -8, 0)
    f.who = HU.Text(f); f.who:SetPoint("TOPLEFT", 108, -60); f.who:SetPoint("RIGHT", -8, 0)
    f.left = HU.Text(f); f.left:SetPoint("TOPLEFT", 108, -78); f.left:SetPoint("RIGHT", -8, 0)
    f.spot = HU.Text(f); f.spot:SetPoint("TOPLEFT", 108, -100); f.spot:SetPoint("RIGHT", -8, 0)

    f.tiles = {}
    for i = 1, 2 do
        local t = HU.Panel(f, 0.13, 0.105, 0.065, 1, 0.3, 0.25, 0.15)
        t:SetSize((WIDE - 32) / 2, 42)
        t:SetPoint("TOPLEFT", 12 + (i - 1) * ((WIDE - 32) / 2 + 8), -130)
        t.big = HU.Text(t, "GameFontNormalLarge"); t.big:SetPoint("TOPLEFT", 8, -6); t.big:SetPoint("RIGHT", -4, 0)
        t.small = HU.Text(t, "GameFontDisableSmall"); t.small:SetPoint("TOPLEFT", 8, -26); t.small:SetPoint("RIGHT", -4, 0)
        f.tiles[i] = t
    end
    f.lines = {}
    for i = 1, 6 do -- five finds and the money
        local l = CreateFrame("Frame", nil, f)
        l:SetSize(WIDE - 24, 18); l:SetPoint("TOPLEFT", 12, -180 - (i - 1) * 18)
        l.icon = l:CreateTexture(nil, "ARTWORK"); l.icon:SetSize(15, 15); l.icon:SetPoint("LEFT"); l.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        l.name = HU.Text(l); l.name:SetPoint("LEFT", 21, 0); l.name:SetWidth(WIDE - 110)
        l.num = HU.Text(l, nil, "RIGHT"); l.num:SetPoint("RIGHT")
        f.lines[i] = l
    end
    f.map = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.map:SetSize((WIDE - 32) / 2, 24); f.map:SetText(TX("Map", "Karte"))
    f.map:SetPoint("BOTTOMLEFT", 12, 10)
    f.map:SetScript("OnClick", function() if run then FA.OpenMap() end end)
    f.next = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.next:SetSize((WIDE - 32) / 2, 24)
    f.next:SetPoint("BOTTOMRIGHT", -12, 10)
    f.next:SetScript("OnClick", function()
        if not run then return end
        if run.quiet then run.quiet = nil else run.at = run.at % #run.spots + 1 end
        run.been = nil
        FA.Point(); Refresh()
    end)
    f.next:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(run and run.quiet and TX("The arrow leads you on the round again", "Der Richtungspfeil führt dich wieder auf der Runde")
            or TX("The arrow leads you to the next spot", "Der Richtungspfeil führt dich zur nächsten Stelle"), 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    f.next:SetScript("OnLeave", GameTooltip_Hide)
end

local function Place()
    local p = S().farmPos
    f:ClearAllPoints()
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("RIGHT", -40, 60) end
end

------------------------------------------------------------
-- complete: a short message in the lower middle of the screen
------------------------------------------------------------
local toast
local function Toast(head, text, icon)
    if not toast then
        toast = HU.Panel(UIParent, 0.07, 0.06, 0.04, 0.96, 1, 0.82, 0)
        toast:SetSize(400, 58); toast:SetPoint("BOTTOM", 0, 210); toast:SetFrameStrata("HIGH")
        toast.icon = toast:CreateTexture(nil, "ARTWORK"); toast.icon:SetSize(38, 38); toast.icon:SetPoint("LEFT", 11, 0)
        toast.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        toast.head = HU.Text(toast, "GameFontNormalLarge"); toast.head:SetPoint("TOPLEFT", 60, -11); toast.head:SetPoint("RIGHT", -8, 0)
        toast.text = HU.Text(toast, "GameFontHighlight"); toast.text:SetPoint("TOPLEFT", 60, -33); toast.text:SetPoint("RIGHT", -8, 0)
        toast:SetScript("OnUpdate", function(self, dt)
            self.t = self.t - dt
            if self.t <= 0 then self:Hide() elseif self.t < 1 then self:SetAlpha(self.t) end
        end)
    end
    toast.head:SetText(head); toast.text:SetText(text); toast.icon:SetTexture(icon)
    toast.t = 7
    toast:SetAlpha(1); toast:Show()
    if PlaySound and SOUNDKIT then
        local s = SOUNDKIT.UI_EPICLOOT_TOAST or SOUNDKIT.IG_QUEST_LIST_COMPLETE or SOUNDKIT.READY_CHECK
        if s then pcall(PlaySound, s, "Master") end
    end
end

------------------------------------------------------------
-- the arrow
------------------------------------------------------------
local function Name() return run.zone and PL.ItemName(run.items[1]) or run.title end
local function Dist()
    local u, s = ns.Vendors and ns.Vendors.Util, run and run.spots[run.at]
    if not (u and s) then return end
    local c, x, y = u.PlayerWorld()
    local d = u.Dist({ map = run.map, x = s.x * 100, y = s.y * 100 }, c, x, y)
    return d, u.DistText(d)
end
function FA.Point(first)
    local s = run and run.spots[run.at]
    if not s or run.quiet then return end
    local w = { map = run.map, x = s.x * 100, y = s.y * 100, name = Name(), icon = FK().ProfIcon(run.key) }
    mine = true
    -- the first one with TomTom and message, the others only on Fieldkit's arrow, without filling the chat
    if first or not (ns.Arrow and ns.Arrow.IsOn()) then pcall(FK().SetWaypoint, w) else pcall(ns.Arrow.Set, w) end
    mine = false
end

local function Tick()
    if not run then return end
    local d = Dist()
    if d and #run.spots > 1 and not run.quiet and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
        if d <= NEAR then
            -- arrived: gather in peace, the arrow goes on once you have found something or move away
            if not run.been then run.been = GetTime(); run.foundAt = nil end
        elseif run.been and (d > NEAR * 2 or run.foundAt) then
            run.been, run.foundAt = nil, nil
            run.at = run.at % #run.spots + 1
            FA.Point()
        end
    end
    Refresh()
end

------------------------------------------------------------
-- what is shown
------------------------------------------------------------
local function Active()
    -- time since the last find counts only for a few minutes: a break does not spoil the numbers
    return run.active + math.min(PAUSE, math.max(0, time() - run.last))
end
local function Minutes(m)
    if m >= 90 then return (TX("about %.1f hours", "etwa %.1f Stunden"):format(m / 60):gsub("%.", DE and "," or ".")) end
    m = math.max(1, math.floor(m + 0.5))
    return m == 1 and TX("about a minute", "etwa eine Minute") or TX("about %d minutes", "etwa %d Minuten"):format(m)
end
local function Worth()
    local sum = run.money -- looted money counts too (30 Dec 2026, Andreas)
    for id, n in pairs(run.count) do
        local p = ns.Prices and ns.Prices.Get(id)
        if p then sum = (sum or 0) + p * n end
    end
    return sum
end

Refresh = function()
    if not (run and f and f:IsShown()) then return end
    local id = run.items[1]
    local have, got = Bags(id), run.count[id] or 0
    f.title:SetText(TX("On the way: ", "Unterwegs: ") .. PL.Zone(run.map))
    f.item:SetText(PL.ItemName(id))
    local done = run.goal and have >= run.goal
    f.fill:SetShown(run.goal ~= nil and have > 0); f.num:SetShown(run.goal ~= nil); f.of:SetShown(run.goal ~= nil); f.icon:SetShown(run.goal == nil)
    if run.goal then
        local i = math.max(1, math.min(32, math.floor(have / run.goal * 32)))
        local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
        f.fill:SetTexCoord(col / 8, (col + 1) / 8, row / 4, (row + 1) / 4)
        if done then f.fill:SetVertexColor(0.31, 0.75, 0.42, 1) else f.fill:SetVertexColor(1, 0.71, 0.18, 1) end
        f.num:SetText(have); f.of:SetText(TX("of ", "von ") .. run.goal)
        f.who:SetText(TX("for ", "für ") .. (run.who or ""))
    else
        f.icon:SetTexture(HU.Icon(id))
        f.who:SetText(TX("%d so far", "%d bisher"):format(got))
    end
    local t = Active()
    local rate = t >= 90 and got > 0 and got / t * 3600 or nil
    if done then f.left:SetText(GREEN .. TX("Complete!", "Komplett!") .. "|r")
    elseif run.goal and rate then f.left:SetText(GREEN .. TX("still ", "noch ") .. Minutes((run.goal - have) / rate * 60) .. "|r")
    else f.left:SetText("") end
    local _, d = Dist()
    f.spot:SetText(run.quiet and (GREY .. TX("Arrow is elsewhere", "Richtungspfeil ist woanders") .. "|r")
        or (TX("Spot %d of %d", "Stelle %d von %d"):format(run.at, #run.spots) .. (d and d ~= "" and (", " .. d) or "")))
    f.next:SetText(run.quiet and TX("Lead me", "Weiter führen") or TX("Next spot", "Nächste Stelle"))
    f.tiles[1].big:SetText(rate and math.floor(rate + 0.5) or "...")
    f.tiles[1].small:SetText(TX("per hour", "Stück pro Stunde"))
    local worth = Worth()
    f.tiles[2].big:SetText(worth and worth > 0 and FK().Money(math.floor(worth)) or "...")
    f.tiles[2].small:SetText(TX("worth so far", "Wert bisher"))
    -- everything else picked up, first what is needed
    local list = {}
    for k, n in pairs(run.count) do
        if k ~= id then list[#list + 1] = { k, n, run.goals[k] } end
    end
    table.sort(list, function(a, b)
        if (a[3] ~= nil) ~= (b[3] ~= nil) then return a[3] ~= nil end
        if a[2] ~= b[2] then return a[2] > b[2] end
        return a[1] < b[1]
    end)
    local shown = 0
    local money = run.money and math.min(#list, 5) + 1 -- the money stands last
    for i, l in ipairs(f.lines) do
        local e = i <= 5 and i ~= money and list[i] or nil
        l:SetShown(e ~= nil or i == money)
        if i == money then
            shown = i
            l.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
            l.name:SetText(TX("Money", "Geld"))
            l.num:SetText("+" .. FK().Money(run.money))
        elseif e then
            shown = i
            l.icon:SetTexture(HU.Icon(e[1]))
            local g = e[3]
            l.name:SetText(PL.ItemName(e[1]) .. (g and g.who ~= "" and (GREY .. TX(" for ", " für ") .. g.who .. "|r") or ""))
            local b = Bags(e[1])
            l.num:SetText(g and ((b >= g.goal and GREEN or "|cffffffff") .. b .. " / " .. g.goal .. "|r") or ("+" .. e[2]))
        end
    end
    f:SetHeight(180 + shown * 18 + (shown > 0 and 8 or 0) + 38)
end

------------------------------------------------------------
-- counting: called for everything you loot (LootText.lua)
------------------------------------------------------------
local function Check(id)
    -- the bags count it a moment later
    if not run then return end
    local goal, who = nil, nil
    if id == run.items[1] then goal, who = run.goal, run.who
    elseif run.goals[id] then goal, who = run.goals[id].goal, run.goals[id].who end
    if goal and not run.told[id] and Bags(id) >= goal then
        run.told[id] = true
        local others = who and who ~= TX("you", "dich")
        Toast(TX("%s: complete", "%s: komplett"):format(PL.ItemName(id)),
            others and TX("For %s. Send it at the next mailbox.", "Für %s. Am nächsten Briefkasten schicken."):format(who)
                or TX("You have everything you need.", "Du hast alles, was du brauchst."), HU.Icon(id))
    end
    Refresh()
end
function FA.Loot(id, qty)
    if not run or not (PL.WATCH[id] or (ns.GATHER and ns.GATHER[id]) or HU.IsDrop(id)) then return end
    -- a clam counts as its meat, opening it later does not count again
    local boxes, box = Inside(id)
    if box then return end
    for meat, b in pairs(boxes) do if b == id then id = meat break end end
    local now = time()
    run.active = run.active + math.min(PAUSE, math.max(0, now - run.last))
    run.last = now
    run.foundAt = GetTime()
    run.count[id] = (run.count[id] or 0) + qty
    if id ~= run.items[1] and run.goals[id] == nil then
        local goal, who = Goal(id)
        run.goals[id] = goal and { goal = goal, who = who } or nil
    end
    C_Timer.After(0.6, function() pcall(Check, id) end)
end

-- looted money, called by LootText.lua
function FA.Money(copper)
    if not run then return end
    run.money = (run.money or 0) + copper
    Refresh()
end

------------------------------------------------------------
-- start, stop, continue
------------------------------------------------------------
local function Open()
    if not f then Build() end
    Place()
    f:Show()
    if not ticker then ticker = C_Timer.NewTicker(1, function() pcall(Tick) end) end
    Refresh()
end

function FA.Start(key, row, card)
    local x, y = HU.MyPlace(card.map)
    local spots = {}
    for i, s in ipairs(HU.Round(card.spots, x, y)) do spots[i] = { x = s.x, y = s.y, n = s.n } end
    if #spots == 0 then return end
    local same = run and run.items[1] == row.items[1] and run.map == card.map
    local old = run
    run = { key = key, items = { row.items[1], row.items[2] }, map = card.map, title = card.title, zone = card.zone,
        spots = spots, at = 1, last = time(), active = 0, count = {}, goals = {}, told = {} }
    if same then run.last, run.active, run.count, run.told, run.money = old.last, old.active, old.count, old.told, old.money end
    run.goal, run.who = Goal(row.items[1])
    -- only from the page of a profession: what its training still misses
    if not run.goal and (row.need or 0) > 0 then run.goal, run.who = Bags(row.items[1]) + row.need, TX("you", "dich") end
    if run.goal and Bags(row.items[1]) >= run.goal then run.told[row.items[1]] = true end
    Save()
    FA.Point(true)
    Open()
end

function FA.Stop()
    if f then f:Hide() end
    if ticker then ticker:Cancel(); ticker = nil end
    if run then
        local n = run.count[run.items[1]] or 0
        if n > 0 then
            FK().Print(TX("Round finished: %d %s in %s.", "Runde beendet: %d %s in %s."):format(n, PL.ItemName(run.items[1]), Minutes(run.active / 60):gsub("^etwa ", ""):gsub("^about ", "")))
        end
        if not run.quiet and ns.Arrow then mine = true; pcall(FK().ClearWaypoint, true); mine = false end
    end
    run = nil
    Save()
end
function FA.ResetPlace() if f and f:IsShown() then Place() end end
function FA.IsOn() return run ~= nil end
function FA.OpenMap()
    HU.Dirty()
    HU.OpenItem(run.items[1], run.map, run.title)
end

-- another target on the arrow (a trainer, a vendor) or removed with a right-click: the round lets go of it
-- until "Lead me" is clicked
local function Other() if run and not mine and not run.quiet then run.quiet = true; Refresh() end end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    ns.OnLoot = ns.OnLoot or {}
    ns.OnLoot[#ns.OnLoot + 1] = FA.Loot
    if ns.Arrow and hooksecurefunc then
        hooksecurefunc(ns.Arrow, "Set", Other)
        -- arriving clears the arrow too: only a removed one counts
        hooksecurefunc(ns.Arrow, "Clear", function()
            local d = run and Dist()
            if not (d and d <= NEAR) then Other() end
        end)
    end
    C_Timer.After(3, function()
        local c = FK().Char()
        local old = c and c.farm
        if type(old) == "table" and old.last and old.spots and old.items and time() - old.last < KEEP then
            run = old
            run.been, run.foundAt = nil, nil
            FA.Point(); Open()
        elseif c then c.farm = nil end
    end)
end)
