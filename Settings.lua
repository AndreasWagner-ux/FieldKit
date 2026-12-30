-- Fieldkit [Forever] - settings window, info window, minimap button, options panel (0.4.0)
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data
local L = ns.L

local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.97 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local WHITE = "Interface\\Buttons\\WHITE8x8"

local function C() return ns.Core end
local function S() return ns.Core.DB().settings end
local function Version()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return get and get(ADDON, "Version") or ""
end

------------------------------------------------------------
-- Building blocks (same flat look as SquaredAway)
------------------------------------------------------------
local function Window(name, w, h, title)
    local f = CreateFrame("Frame", name, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        f:SetBackdropColor(BG[1], BG[2], BG[3], BG[4])
        f:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
    end
    local bar = f:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(26)
    bar:SetColorTexture(0.10, 0.12, 0.15, 1)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.title:SetPoint("TOPLEFT", 12, -8)
    f.title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    f.title:SetText(title)
    local x = CreateFrame("Button", nil, f)
    x:SetSize(22, 22)
    x:SetPoint("TOPRIGHT", -3, -3)
    x.t = x:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x.t:SetPoint("CENTER")
    x.t:SetText("x")
    x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.4, 0.4) end)
    x:SetScript("OnLeave", function(self) self.t:SetTextColor(1, 1, 1) end)
    x:SetScript("OnClick", function() f:Hide() end)
    if ns.HomeButton then ns.HomeButton(f):SetPoint("RIGHT", x, "LEFT", -4, 0) end
    f:Hide()
    tinsert(UISpecialFrames, name)
    return f
end

local function Tip(w, title, text)
    if not text then return w end
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(title, 1, 1, 1)
        GameTooltip:AddLine(text, 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
    return w
end

local checks = {}

-- Toggle switch in SquaredAway's style (6 Dec 2026, Andreas: no check boxes): a small
-- rounded track, grey when off and blue when on, with a white knob that sits right when on.
-- b.fill stays as a small object with SetShown/Hide, so callers can switch the look.
local KREIS = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local function Check(parent, label, x, y, get, set, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(176, 22)
    b:SetPoint("TOPLEFT", x, y)
    local H, B = 14, 28
    local function Part(w)
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetSize(w, H)
        return t
    end
    local left, mid, right = Part(H), Part(B - H), Part(H)
    left:SetTexture(KREIS); right:SetTexture(KREIS)
    mid:SetTexture(WHITE)
    left:SetPoint("LEFT", b, "LEFT", 0, 0)
    mid:SetPoint("LEFT", b, "LEFT", H / 2, 0)
    right:SetPoint("LEFT", b, "LEFT", B - H, 0)
    local knob = b:CreateTexture(nil, "OVERLAY")
    knob:SetTexture(KREIS)
    knob:SetSize(H - 4, H - 4)
    knob:SetVertexColor(1, 1, 1)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b, "LEFT", B + 8, 0)
    b.text:SetPoint("RIGHT", 0, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    b.text:SetText(label)
    local function Render(on)
        local r, g, bl = 0.30, 0.32, 0.36
        if on then r, g, bl = ACCENT[1] * 0.75, ACCENT[2] * 0.75, ACCENT[3] * 0.9 end
        for _, t in ipairs({ left, mid, right }) do t:SetVertexColor(r, g, bl) end
        knob:ClearAllPoints()
        knob:SetPoint("CENTER", b, "LEFT", on and (B - H / 2) or (H / 2), 0)
        b.text:SetTextColor(on and 1 or 0.65, on and 1 or 0.65, on and 1 or 0.65)
    end
    b.fill = {
        SetShown = function(_, on) Render(on and true or false) end,
        Hide = function() Render(false) end,
        Show = function() Render(true) end,
    }
    b.get = get
    function b.Update() Render(b.get() and true or false) end
    b:SetScript("OnClick", function()
        set(not b.get())
        b.Update()
        -- badges on the cards follow the switches
        if ns.SettingsRefresh then ns.SettingsRefresh() end
    end)
    Tip(b, label, tip)
    checks[#checks + 1] = b
    return b
end

ns.Switch = Check -- the same switch in other windows (Upgrades.lua)

local loading = false

-- Is TomTom in the AddOns folder? (loaded or not)
local function TomTomInstalled()
    if _G.TomTom then return true end
    local fn = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    if not fn then return false end
    local ok, name, _, _, _, reason = pcall(fn, "TomTom")
    return ok and name ~= nil and reason ~= "MISSING" or false
end

local function Slider(parent, label, x, y, width, minV, maxV, get, set, show, tip)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width, 34)
    holder:SetPoint("TOPLEFT", x, y)
    local text = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("TOPLEFT", 0, 0)
    text:SetText(label)
    local value = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    value:SetPoint("TOPRIGHT", 0, 0)
    value:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local s = CreateFrame("Slider", nil, holder)
    s:SetOrientation("HORIZONTAL")
    s:SetPoint("TOPLEFT", 0, -16)
    s:SetPoint("TOPRIGHT", 0, -16)
    s:SetHeight(14)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(1)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    track:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
    s:SetThumbTexture(WHITE)
    local thumb = s:GetThumbTexture()
    thumb:SetSize(10, 14)
    thumb:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    s:EnableMouseWheel(true)
    s:SetScript("OnMouseWheel", function(self, d) self:SetValue(self:GetValue() + d) end)
    s:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v + 0.5)
        value:SetText(show(v))
        if not loading then set(v) end
    end)
    Tip(s, label, tip)
    holder.dy = 6 -- a little air above the label
    holder.Update = function()
        loading = true
        s:SetValue(get())
        value:SetText(show(get()))
        loading = false
    end
    checks[#checks + 1] = holder
    return holder
end

local function FlatButton(parent, text, w)
    local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(w, 22)
    if b.SetBackdrop then
        b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        b:SetBackdropColor(0.12, 0.15, 0.19, 1)
        b:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
    end
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(text)
    b:SetScript("OnEnter", function(self)
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 1) end
    end)
    b:SetScript("OnLeave", function(self)
        if self.SetBackdropBorderColor then self:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1) end
    end)
    return b
end

------------------------------------------------------------
-- Info window
------------------------------------------------------------
-- without a key the short window (Info.lua), with a key the long one at that Abschnitt (Help.lua)
local function ToggleInfo(key)
    if type(key) == "string" then return ns.ToggleHelp(key) end
    ns.Info.Toggle()
end
ns.ToggleInfo = ToggleInfo

------------------------------------------------------------
-- Minimap button
------------------------------------------------------------
local mm = CreateFrame("Button", "FieldkitMinimapButton", Minimap)
mm:SetSize(31, 31)
mm:SetFrameStrata("MEDIUM")
mm:SetFrameLevel(8)
mm:RegisterForClicks("LeftButtonUp", "RightButtonUp")
mm:RegisterForDrag("LeftButton")
mm:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
do
    local bg = mm:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetPoint("TOPLEFT", 7, -5)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    local icon = mm:CreateTexture(nil, "ARTWORK")
    icon:SetSize(21, 21)
    icon:SetPoint("TOPLEFT", 6, -5)
    -- own round icon (11 Dec 2026, Andreas): ring, Arrow, pickaxe, leaf
    icon:SetTexture("Interface\\AddOns\\Fieldkit\\Fieldkit_minimap")
    local border = mm:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
end
mm:Hide()

local function PlaceMinimap()
    local a = math.rad(S().mmAngle or 200)
    local r = (Minimap:GetWidth() / 2) + 10
    mm:ClearAllPoints()
    mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function UpdateMinimap()
    if S().minimap then PlaceMinimap(); mm:Show() else mm:Hide() end
end

mm:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        S().mmAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
        PlaceMinimap()
    end)
end)
mm:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
mm:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Fieldkit", ACCENT[1], ACCENT[2], ACCENT[3])
    GameTooltip:AddLine(L.MM_LEFT, 1, 1, 1)
    GameTooltip:AddLine(L.MM_RIGHT, 1, 1, 1)
    GameTooltip:AddLine(L.MM_SHIFT, 1, 1, 1)
    GameTooltip:AddLine(L.MM_CTRL or "Ctrl + click: my characters", 1, 1, 1)
    GameTooltip:AddLine(L.MM_DRAG, 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
mm:SetScript("OnLeave", GameTooltip_Hide)

------------------------------------------------------------
-- Settings window (rebuilt 6 Dec 2026: sections Window, Gathering list, Professions,
-- Gatherers, Guide, Learning; laid out from top to bottom on every show, so sections
-- that depend on the character's professions take only the room they need)
------------------------------------------------------------
local win
-- 8 Dec 2026: card layout (Andreas picked "proposal 2"): two columns of cards, each card
-- a framed panel with its title and a small status badge, one switch per row so no label
-- is cut off. Cards that depend on the character's professions take only the room they need.
local COL_W = 420           -- width of a column (card width + gap)
local CARD_W = 404          -- width of a card
local PAD = 12              -- inner margin of a card
local INNER = CARD_W - 2 * PAD
local side, group = 1, nil -- column of the next rows; rows of one block (professions)
local bottomBar
local cards = {}
local curCard

local function Add(widget, height, show)
    local it = { w = widget, h = height, show = show, side = side, group = group or {} }
    if curCard then curCard.items[#curCard.items + 1] = it end
    return widget
end

-- one widget per row (the second one, if given, gets its own row below)
local function Row(widget, height, show)
    local row = CreateFrame("Frame", nil, win)
    row:SetSize(INNER, height or 24)
    widget:SetParent(row); widget:ClearAllPoints(); widget:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    if widget.SetWidth and widget.text then widget:SetWidth(INNER) end
    row.Update = function() widget:SetShown(not show or show()) end
    checks[#checks + 1] = row
    return Add(row, height or 24, show)
end
-- skill bar of a profession (8 Dec 2026): dark track, fill in the colour of the progress,
-- "68 / 150" at the right end
local function SkillBar(parent, width)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(width, 8)
    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.55)
    local fill = f:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT"); fill:SetPoint("BOTTOMLEFT")
    local edge = f:CreateTexture(nil, "OVERLAY")
    edge:SetPoint("TOPLEFT", -1, 1); edge:SetPoint("BOTTOMRIGHT", 1, -1)
    edge:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 0.6)
    edge:SetDrawLayer("BACKGROUND", -1)
    f.Set = function(rank, max)
        rank, max = rank or 0, max or 0
        local frac = max > 0 and math.min(1, rank / max) or 0
        fill:SetWidth(math.max(1, f:GetWidth() * frac))
        -- full = gold (visit the trainer), else green
        if max > 0 and rank >= max then fill:SetColorTexture(0.95, 0.75, 0.2, 0.95)
        else fill:SetColorTexture(0.25, 0.75, 0.3, 0.95) end
        fill:SetShown(frac > 0)
    end
    return f
end

local function Pair(left, right, height, showLeft, showRight)
    Row(left, height, showLeft)
    if right then Row(right, height, showRight) end
end

-- a card: framed panel with title (and an optional badge on the right), tab = text of its tab
local function Section(text, badge, tab)
    side, group = 1, nil
    local c = { items = {}, badge = badge, tab = tab or text }
    local f = CreateFrame("Frame", nil, win, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetWidth(COL_W * 2 - 6)
    f:SetFrameLevel(win:GetFrameLevel() + 1)
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        f:SetBackdropColor(0.09, 0.11, 0.14, 0.95)
        f:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
    end
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("TOPLEFT", PAD, -9)
    t:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    t:SetText(text)
    -- badge: a small rounded label with a status ("Active", "Fieldkit scan", ...)
    local bg = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    bg:SetHeight(16)
    bg:SetPoint("TOPRIGHT", -PAD + 2, -8)
    if bg.SetBackdrop then
        bg:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        bg:SetBackdropColor(ACCENT[1] * 0.18, ACCENT[2] * 0.18, ACCENT[3] * 0.22, 1)
        bg:SetBackdropBorderColor(ACCENT[1] * 0.5, ACCENT[2] * 0.5, ACCENT[3] * 0.6, 1)
    end
    bg.t = bg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bg.t:SetPoint("CENTER", 0, 0)
    bg.t:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    bg:Hide()
    c.frame = f
    c.Update = function()
        local txt = c.badge and c.badge()
        if txt and txt ~= "" then
            bg.t:SetText(txt)
            bg:SetWidth(math.floor(bg.t:GetStringWidth() + 14))
            bg:Show()
        else
            bg:Hide()
        end
    end
    cards[#cards + 1] = c
    curCard = c
    return c
end

-- are there herb and ore spots? (NexusDB has them since 25 Dec 2026, GatherMate2 is no longer needed)
local function GMLoaded() return ns.Arrow and ns.Arrow.GatherMateOn() or false end

-- a check that only works when a condition holds (greyed out with a note otherwise)
local function Needs(b, label, has, missing, toggle)
    local base = b.Update
    b.Update = function()
        local ok = has()
        b.text:SetText(ok and label or (label .. " |cff999999(" .. missing .. ")|r"))
        b:SetAlpha(ok and 1 or 0.45)
        if ok then base() else b.fill:Hide() end
    end
    b:SetScript("OnClick", function()
        if not has() then return end
        toggle()
        b.Update()
    end)
end

-- off while Squared Away has the same switch on (10 Dec 2026, Andreas): greyed with a note,
-- a click says to switch it off there
local function SAMsg()
    DEFAULT_CHAT_FRAME:AddMessage("|cff8fbf5aFieldkit:|r " .. L.MSG_IN_SA)
end
local function NotInSA(b, label, key, toggle)
    Needs(b, label, function() return not ns.SAOn(key) end, L.IN_SA, toggle)
    b:SetScript("OnClick", function()
        if ns.SAOn(key) then SAMsg(); return end
        toggle()
        b.Update()
    end)
end

-- 17 Dec 2026 (Andreas): tabs like Squared Away's setup, one per card. Only the open card is
-- shown, over the full width with its switches in two columns; the window is as tall as the
-- tallest tab, so it does not jump. The buttons at the bottom belong to every tab.
local FULL_W = COL_W * 2 - 6
local TAB_TOP, TAB_H = -38, 30
local activeTab = 1
local tabBar
local function CardUsed(c)
    for _, it in ipairs(c.items) do
        if not it.show or it.show() then return true end
    end
    return not c.hideEmpty
end
local function HideItems(c)
    c.frame:Hide()
    for _, it in ipairs(c.items) do it.w:Hide() end
end
-- places the rows of a card (draw = false: only measure), gives its height
local function PlaceCard(c, top, draw)
    local list, total = {}, 0
    for _, it in ipairs(c.items) do
        if not it.show or it.show() then
            list[#list + 1] = it
            total = total + it.h
        elseif draw then
            it.w:Hide()
        end
    end
    local ys = { top - 32, top - 32 }
    local side, used, last = 1, 0, nil
    local block = {} -- height of each block
    for _, it in ipairs(list) do block[it.group] = (block[it.group] or 0) + it.h end
    for _, it in ipairs(list) do
        if c.auto then
            -- professions: blocks stay whole, the second column starts where both
            -- columns come out closest to the same height
            if side == 1 and last and it.group ~= last and used * 2 + block[it.group] > total then side = 2 end
            used, last = used + it.h, it.group
        else
            side = it.side
        end
        if draw then
            it.w:ClearAllPoints()
            it.w:SetPoint("TOPLEFT", win, "TOPLEFT", 10 + PAD + (side - 1) * (COL_W + 6), ys[side] - (it.w.dy or 0))
            it.w:SetFrameLevel(c.frame:GetFrameLevel() + 2)
            it.w:Show()
        end
        ys[side] = ys[side] - it.h
    end
    return top - math.min(ys[1], ys[2]) + 8
end

local function TabColors()
    for i, b in ipairs(tabBar.tabs) do
        local on = i == activeTab
        if b.SetBackdropColor then b:SetBackdropColor(0.09, 0.11, 0.14, on and 1 or 0.5) end
        if on then b.text:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3]) else b.text:SetTextColor(0.7, 0.7, 0.7) end
        b.line:SetShown(on)
    end
end

local function Layout()
    if not CardUsed(cards[activeTab]) then activeTab = 1 end
    -- tabs: as wide as their text, a card without anything for this character has none
    local x = 0
    for i, b in ipairs(tabBar.tabs) do
        local used = CardUsed(cards[i])
        b:SetShown(used)
        if used then
            local w = math.max(82, math.ceil(b.text:GetStringWidth()) + 24)
            b:SetWidth(w)
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", tabBar, "BOTTOMLEFT", x, 1)
            x = x + w + 5
        end
    end
    TabColors()
    local top = TAB_TOP - TAB_H - 10
    local height = 0
    for i, c in ipairs(cards) do
        if CardUsed(c) then height = math.max(height, PlaceCard(c, top, false)) end
        if i ~= activeTab then HideItems(c) end
    end
    local c = cards[activeTab]
    c.frame:ClearAllPoints()
    c.frame:SetPoint("TOPLEFT", win, "TOPLEFT", 10, top)
    c.frame:SetHeight(height)
    c.frame:Show()
    PlaceCard(c, top, true)
    if c.Update then c.Update() end
    local y = top - height - 10
    bottomBar:ClearAllPoints()
    bottomBar:SetPoint("TOPLEFT", win, "TOPLEFT", 0, y)
    bottomBar:Show()
    win:SetHeight(-y + 62 + 4)
end

local function BuildTabs()
    tabBar = CreateFrame("Frame", nil, win)
    tabBar:SetSize(FULL_W, TAB_H)
    tabBar:SetPoint("TOPLEFT", win, "TOPLEFT", 10, TAB_TOP)
    local line = tabBar:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", 0, 0)
    tabBar.tabs = {}
    for i, c in ipairs(cards) do
        local b = CreateFrame("Button", nil, tabBar, BackdropTemplateMixin and "BackdropTemplate" or nil)
        b:SetSize(90, 28)
        if b.SetBackdrop then
            b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
            b:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
        end
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.text:SetPoint("CENTER")
        b.text:SetText(c.tab)
        b.line = b:CreateTexture(nil, "OVERLAY")
        b.line:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
        b.line:SetHeight(2)
        b.line:SetPoint("BOTTOMLEFT", 0, 0)
        b.line:SetPoint("BOTTOMRIGHT", 0, 0)
        b:SetScript("OnEnter", function(self) if i ~= activeTab then self.text:SetTextColor(1, 1, 1) end end)
        b:SetScript("OnLeave", TabColors)
        b:SetScript("OnClick", function()
            activeTab = i
            ns.SettingsRefresh()
        end)
        tabBar.tabs[i] = b
    end
end

-- "Reset windows" (17 Dec 2026): every Fieldkit window back to the middle, also the closed ones
local function ResetWindows()
    ns.Gather.ResetPlace()
    if ns.Send then ns.Send.ResetPlace() end
    local s = S()
    s.bookPos, s.charsPos, s.ovPos, s.teachPos, s.vendPos, s.wbPos, s.upPos, s.trPos, s.huntPos, s.farmPos = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
    local n = 0
    for _, name in ipairs({ "FieldkitOverview", "FieldkitBook", "FieldkitChars", "FieldkitTeachers", "FieldkitVendors", "FieldkitWorkbench", "FieldkitUpgrades", "FieldkitTraining", "FieldkitHunt" }) do
        local w = _G[name]
        -- beside the profession window it has its fixed place
        if w and not (w:IsShown() and w.docked) and not (InCombatLockdown() and w:IsProtected()) then
            w.fkUndo, w.fkBase, w.fkCascaded = nil, nil, nil
            w:ClearAllPoints()
            -- several open ones: each a title bar lower, so none hides another
            if w:IsShown() then
                w:SetPoint("CENTER", n * 40, -n * 40)
                n = n + 1
            else
                w:SetPoint("CENTER")
            end
        end
    end
end

ns.ResetWindows = function(...) ResetWindows(...); if ns.Farm then ns.Farm.ResetPlace() end; if ns.Better then ns.Better.ResetPlace() end end

local function Build()
    win = Window("FieldkitSettings", COL_W * 2 + 14, 600, "Fieldkit [Forever] " .. Version())
    local function Chk(label, get, set, tip, wide)
        local b = Check(win, label, 0, 0, get, set, tip)
        b:SetWidth(INNER)
        return b
    end

    -- General
    Section(L.SEC_WINDOW, nil, L.SEC_WINDOW)
    Pair(Chk(L.OPT_AUTO, function() return S().autoOpen end, function(v) S().autoOpen = v end, L.TIP_AUTO, true))
    Pair(Chk(L.OPT_FK, function() return S().showFK end, function(v) S().showFK = v; C().UpdateToggleButton() end, L.TIP_FK),
        Chk(L.OPT_MM, function() return S().minimap end, function(v) S().minimap = v; UpdateMinimap() end, L.TIP_MM))

    Pair(Chk(L.OPT_PROFITBOX, function() return S().profitBox ~= false end, function(v)
        S().profitBox = v
        local b = _G.FieldkitProfitBox
        if b and not v then b:Hide() end
    end, L.TIP_PROFITBOX, true))
    side = 2
    -- at a vendor: sell junk and repair (8 Dec 2026, also in SquaredAway). 10 Dec 2026: while
    -- Squared Away has one of them on, it is greyed here and a click says why
    local junk = Chk(L.OPT_JUNK, function() return S().autoJunk ~= false end, function(v) S().autoJunk = v end, L.TIP_JUNK)
    NotInSA(junk, L.OPT_JUNK, "junk", function() S().autoJunk = not (S().autoJunk ~= false) end)
    local repair = Chk(L.OPT_REPAIR, function() return S().autoRepair ~= false end, function(v) S().autoRepair = v end, L.TIP_REPAIR)
    NotInSA(repair, L.OPT_REPAIR, "repair", function() S().autoRepair = not (S().autoRepair ~= false) end)
    Pair(junk, repair)
    -- 13 Dec 2026 (Andreas): bags open with the mailbox
    Pair(Chk(L.OPT_MAILBAGS, function() return S().mailBags ~= false end, function(v) S().mailBags = v end, L.TIP_MAILBAGS, true))
    -- 20 Dec 2026 (Andreas): what my other characters can use (Send.lua)
    do
        local de = GetLocale() == "deDE"
        Pair(Chk(de and "Versandliste am Briefkasten" or "Send list at the mailbox", function() return S().sendMail ~= false end,
                function(v) S().sendMail = v end,
                de and "Zeigt am Briefkasten, was aus deinen Taschen deine anderen Charaktere brauchen können. Wer was bekommt, wählst du in \"Berufe aller Charaktere\" mit dem Brief-Icon an einem Beruf."
                    or "Shows at the mailbox what your other characters can use from your bags. Choose who gets what in \"Professions of all characters\" with the letter at a profession."),
            Chk(de and "Versandliste an der Tasche" or "Send list beside the bags", function() return S().sendBag ~= false end,
                function(v) S().sendBag = v end,
                de and "Dieselbe Liste neben den offenen Taschen, damit du unterwegs siehst, was du verschicken kannst. Im Kampf, beim Händler, im Auktionshaus, beim Handeln und an der Bank bleibt sie weg."
                    or "The same list beside your open bags, so you see on the way what you can send. It stays away in combat, at vendors, the auction house, trades and the bank."))
    end

    -- 29 Dec 2026 (Andreas): something better to wear in the bags (Better.lua)
    do
        local de = GetLocale() == "deDE"
        Pair(Chk(de and "Besseres in der Tasche melden" or "Tell me about better gear in my bags", function() return S().bagBetter ~= false end,
            function(v) S().bagBetter = v; if ns.Better then ns.Better.Switched() end end,
            de and "Liegt nach dem Looten, einer Quest oder einem Einkauf etwas in der Tasche, das mindestens 5 % besser ist als das, was du trägst, zeigt ein kleines Fenster, was sich ändert, mit \"Anziehen\" und \"In der Tasche lassen\". Nicht im Kampf. Jedes Teil nur einmal, alle auf einmal mit /fk tasche."
                or "If something in your bags is at least 5 % better than what you wear, after looting, a quest or shopping, a small window shows what changes, with \"Equip\" and \"Leave in the bag\". Not in combat. Every item only once, all of them with /fk bags.", true))
    end

    -- Prices (auction house): source and Fieldkit's own scan (8 Dec 2026)
    Section(L.SEC_PRICES, function()
        local v = S().priceSource or "auto"
        return v == "fieldkit" and L.OPT_SRC_FK or (v == "auctionator" and L.OPT_SRC_AUX or L.BADGE_AUTO)
    end, L.TAB_PRICES)
    local src = {}
    local function Src(value, label)
        local b = Chk(label, function() return (S().priceSource or "auto") == value end,
            function() end, L.TIP_SRC)
        b:SetScript("OnClick", function()
            S().priceSource = value
            for _, x in ipairs(src) do x.Update() end
            C().RefreshMain()
        end)
        src[#src + 1] = b
        return b
    end
    local sAuto, sFk = Src("auto", L.OPT_SRC_AUTO), Src("fieldkit", L.OPT_SRC_FK)
    local sAux = Src("auctionator", L.OPT_SRC_AUX)
    Needs(sAux, L.OPT_SRC_AUX, function() return ns.Prices and ns.Prices.HasAuctionator() end, L.AUX_MISSING, function()
        S().priceSource = "auctionator"
        for _, x in ipairs(src) do x.Update() end
        C().RefreshMain()
    end)
    Pair(sAuto, sFk)
    Pair(sAux)
    side = 2
    Pair(Chk(L.OPT_AUTOSCAN, function() return S().autoScan == true end, function(v) S().autoScan = v end, L.TIP_AUTOSCAN))
    do
        local holder = CreateFrame("Frame", nil, win)
        holder:SetSize(INNER, 30)
        local st = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        st:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -2)
        st:SetWidth(INNER)
        st:SetJustifyH("LEFT")
        st:SetTextColor(0.6, 0.75, 0.9)
        holder.Update = function()
            -- both values: "a and f()" would keep only the first (8 Dec 2026: showed 0 prices)
            local t, n
            if ns.Prices then t, n = ns.Prices.Status() end
            st:SetText(t and L.SCAN_STATUS:format(date("%d.%m. %H:%M", t), n or 0) or L.SCAN_NONE)
        end
        checks[#checks + 1] = holder
        Add(holder, 32)
    end

    -- Learning
    Section(L.SEC_LEARN)
    Pair(Chk(L.OPT_TRAINER, function() return S().trainerNote end, function(v) S().trainerNote = v end, L.TIP_TRAINER, true))
    side = 2
    Add(Slider(win, L.OPT_SOON, 0, 0, INNER, 5, 50,
        function() return S().soon or 25 end,
        function(v) S().soon = v; C().RefreshMain() end,
        function(v) return L.SKILL_POINTS:format(v) end, L.TIP_SOON), 44, nil, 0)

    -- Guide: Fieldkit's arrow, sounds, TomTom, units, size
    Section(L.SEC_GUIDE, function() return S().arrow ~= false and L.BADGE_ON or L.BADGE_OFF end)
    Pair(Chk(L.OPT_ARROW, function() return S().arrow ~= false end,
            function(v)
                S().arrow = v
                if not v and ns.Arrow then ns.Arrow.Clear() end
                if ns.Arrow then ns.Arrow.SetMovable(win:IsShown()) end
            end, L.TIP_ARROW),
        Chk(L.OPT_ARROWSOUND, function() return S().arrowSound ~= false end,
            function(v) S().arrowSound = v end, L.TIP_ARROWSOUND))
    -- 20 Dec 2026 (Andreas): always there, for its menu; as a ghost to the corpse
    local DE = GetLocale() == "deDE"
    Pair(Chk(DE and "Immer anzeigen" or "Always show it", function() return S().arrowIdle ~= false end,
            function(v) S().arrowIdle = v; if ns.Arrow then ns.Arrow.Wake() end end,
            DE and "Ohne Ziel bleibt ein blasses rundes Icon stehen, damit du sein Menü immer öffnen kannst (Umschalt + Rechtsklick). Im Kampf, in Dungeons, Schlachtzügen und Schlachtfeldern, beim Fliegen mit dem Flugmeister und wenn du tot bist, verschwindet es von selbst."
                or "Without a target a pale round icon stays, so you can always open its menu (Shift + right-click). In combat, in dungeons, raids and battlegrounds, on a flight path and while you are dead it goes away by itself."),
        Chk(DE and "Als Geist zur Leiche" or "As a ghost to the corpse", function() return S().arrowCorpse ~= false end,
            function(v) S().arrowCorpse = v; if ns.Arrow then ns.Arrow.Wake() end end,
            DE and "Bist du gestorben und als Geist unterwegs, zeigt der Richtungspfeil den Weg zu deiner Leiche. Danach gilt dein voriges Ziel wieder."
                or "When you died and walk as a ghost, the arrow shows the way to your corpse. Afterwards your last target is back."))
    -- 30 Dec 2026 (Andreas): the target on the world map
    Pair(Chk(DE and "Ziel auf der Karte zeigen" or "Show the target on the map", function() return S().mapPin ~= false end,
        function(v) S().mapPin = v; if ns.Arrow then ns.Arrow.MapPin() end end,
        DE and "Zeigt der Richtungspfeil zu einem Händler, Lehrer oder einem anderen Ziel, steht dort auf der Weltkarte ein rundes Icon mit Goldrand. Es verschwindet, wenn du ankommst oder das Ziel entfernst."
            or "While the arrow points to a vendor, trainer or another target, a round icon with a gold rim stands there on the world map. It goes away when you arrive or remove the target.", true))
    -- 14 Dec 2026 (Andreas): loot text above the character
    side = 2
    Pair(Chk(GetLocale() == "deDE" and "Beute-Text über dem Charakter" or "Loot text above the character",
        function() return S().lootText ~= false end,
        function(v) S().lootText = v; if ns.LootText then ns.LootText.SetMovable(win:IsShown()) end end,
        GetLocale() == "deDE" and "Was du bekommst, schwebt kurz über deinem Charakter nach oben: grün für diesen Charakter, gelb für einen anderen deiner Charaktere, grau der Rest, mit der Anzahl in den Taschen. Auch erbeutetes Geld. Solange das Setup offen ist, zeigt ein Rahmen den Startpunkt: ziehen zum Verschieben. Test: /fk beute"
            or "What you get floats up above your character: green for this character, yellow for another of your characters, grey for the rest, with the count in your bags. Looted money too. While the setup is open a frame shows the start point: drag to move. Test: /fk loot",
        true))
    side = 1
    local tt = Chk(L.OPT_TOMTOM, function() return S().tomtom ~= false end, function(v) S().tomtom = v end, L.TIP_TOMTOM, true)
    Needs(tt, L.OPT_TOMTOM, TomTomInstalled, L.TOMTOM_MISSING, function() S().tomtom = not (S().tomtom ~= false) end)
    Pair(tt)
    Pair(Chk(L.OPT_CITIES, function() return S().gatherCities == true end,
        function(v) S().gatherCities = v end, L.TIP_CITIES, true))
    side = 2
    -- 8 Dec 2026: class trainer in the minimap tracking menu, per character
    Pair(Chk(L.OPT_CLASSTRAINER or "Class trainer on the minimap", function()
            if ns.Track then
                local on = ns.Track.IsOn("trainer")
                if on ~= nil then return on end
            end
            local t = C().Char().track; return not (t and t.trainer == false)
        end,
        function(v) if ns.Track then ns.Track.Set("trainer", v) end end, L.TIP_CLASSTRAINER, true))
    Pair(Chk(L.OPT_PROFTRAINER or "Profession trainers on the minimap", function()
            if ns.Track then
                local on = ns.Track.IsOn("proftrainer")
                if on ~= nil then return on end
            end
            local t = C().Char().track; return not (t and t.proftrainer == false)
        end,
        function(v) if ns.Track then ns.Track.Set("proftrainer", v) end end, L.TIP_PROFTRAINER, true))
    side = 1
    -- one switch for the unit, the same as in Where to Train? (20 Dec 2026, Andreas)
    Pair(Chk(L.OPT_METERS, function() return S().units == "m" end,
        function(v) S().units = v and "m" or "yd" end, L.TIP_UNITS, true))
    Add(Slider(win, L.OPT_ARROWSIZE, 0, 0, INNER, 50, 200,
        function() return S().arrowSize or 100 end,
        function(v) S().arrowSize = v; if ns.Arrow then ns.Arrow.Refresh() end end,
        function(v) return v .. " %" end, L.TIP_ARROWSIZE), 40, nil, 0)
    -- 20 Dec 2026 (Andreas): one click back to the normal size, one back to the first place
    do
        local row = CreateFrame("Frame", nil, win)
        row:SetSize(INNER, 22)
        local w = 120
        local size = Tip(FlatButton(row, DE and "Größe auf 100 %" or "Size to 100 %", w), DE and "Größe auf 100 %" or "Size to 100 %",
            DE and "Der Richtungspfeil bekommt wieder seine normale Größe. Er bleibt, wo er ist."
                or "The arrow gets its normal size back. It stays where it is.")
        size:SetPoint("LEFT")
        size:SetScript("OnClick", function()
            S().arrowSize = 100
            if ns.Arrow then ns.Arrow.Refresh() end
            ns.SettingsRefresh()
        end)
        local place = Tip(FlatButton(row, DE and "Richtungspfeil wiederherstellen" or "Restore the arrow", INNER - 8 - w), DE and "Richtungspfeil wiederherstellen" or "Restore the arrow",
            DE and "Setzt den Richtungspfeil wieder an seinen ersten Platz: oben in der Mitte des Bildschirms. Hilft, wenn du ihn nicht mehr findest."
                or "Puts the arrow back to its first place: at the top, in the middle of the screen. Helps when you cannot find it any more.")
        place:SetPoint("RIGHT")
        place:SetScript("OnClick", function()
            S().arrowX, S().arrowY = nil, nil
            if ns.Arrow then ns.Arrow.Refresh() end
        end)
        Add(row, 30)
    end

    -- Gathering list
    Section(L.SEC_LIST, function() return S().gatherShow and L.BADGE_ON or L.BADGE_OFF end)
    Pair(Chk(L.OPT_LIST, function() return S().gatherShow end, function(v) ns.Gather.Toggle(v) end, L.TIP_LIST),
        Chk(L.OPT_COMBAT, function() return S().gatherCombat end, function(v) S().gatherCombat = v; ns.Gather.UpdateShown() end, L.TIP_COMBAT))
    Pair(Chk(L.OPT_BANK, function() return S().bank end, function(v) S().bank = v; ns.Gather.Refresh() end, L.TIP_BANK),
        Chk(L.OPT_RESOLVE, function() return S().resolve end, function(v) S().resolve = v; ns.Gather.Refresh() end, L.TIP_RESOLVE))
    side = 2
    Pair(Chk(L.OPT_MATTIP, function() return S().matTip end, function(v) S().matTip = v end, L.TIP_MATTIP, true))
    Add(Slider(win, L.OPT_STACK, 0, 0, INNER, 1, 20,
        function() return S().stack or 10 end,
        function(v) S().stack = v; ns.Gather.Refresh() end,
        function(v) return tostring(v) end, L.TIP_STACK), 40, nil, 0)
    -- (sliders are placed with an inset of 18)

    -- Professions (17 Dec 2026, Andreas: one tab for crafting and gathering, every profession
    -- once): name and skill, a bar, then its switches
    Section(L.TAB_PROFS).auto = true
    local function Crafts(key)
        for _, k in ipairs(ns.Gather.ProfKeys()) do if k == key then return true end end
        return false
    end
    local GATHERS = { herbalism = true, skinning = true, mining = true, fishing = true }
    local function Gathers(key) return GATHERS[key] and C().Char().profs[key] ~= nil or false end
    do
        local holder = CreateFrame("Frame", nil, win)
        holder:SetSize(INNER, 20)
        local t = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        t:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -2)
        t:SetTextColor(0.6, 0.6, 0.6)
        t:SetText(L.NO_PROFS_FOUND)
        Add(holder, 22, function()
            for _, key in ipairs(D.ORDER) do if Crafts(key) or Gathers(key) then return false end end
            return true
        end)
    end
    for _, key in ipairs(D.ORDER) do
        group = key -- title, bar and switches stay together
        local function CraftsIt() return Crafts(key) end
        local function GathersIt() return Gathers(key) end
        local function Has() return Crafts(key) or Gathers(key) end
        local title = CreateFrame("Frame", nil, win)
        title:SetSize(INNER, 30)
        title.dy = 8 -- air above each profession
        local t = title:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        t:SetPoint("TOPLEFT", title, "TOPLEFT", 0, -2)
        local rk = title:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rk:SetPoint("TOPRIGHT", title, "TOPRIGHT", 0, -2)
        local bar = SkillBar(title, INNER)
        bar:SetPoint("TOPLEFT", title, "TOPLEFT", 0, -17)
        title.Update = function()
            local pr = C().Char().profs[key]
            t:SetText(pr and pr.name or D.PROFS[key].names[GetLocale() == "deDE" and 2 or 1])
            rk:SetText(pr and ((pr.rank or 0) .. " / " .. (pr.max or 0)) or "")
            bar.Set(pr and pr.rank, pr and pr.max)
        end
        checks[#checks + 1] = title
        Add(title, 40, Has)
        -- show it in the gathering list: its recipes, and what you gathered and carry
        local function ListChk(label, offKey, tip)
            return Chk(label, function() return not C().Char().gather.off[offKey] end,
                function(v)
                    C().Char().gather.off[offKey] = (not v) or nil
                    ns.Gather.Refresh()
                end, tip)
        end
        Pair(ListChk(L.OPT_LIST_RECIPES, key, L.TIP_PROF), nil, 24, CraftsIt)
        if GATHERS[key] then
            Pair(ListChk(L.OPT_LIST_GATHERED, "gather_" .. key, L.TIP_SHOWINLIST_GATHER), nil, 24, GathersIt)
        end
        local field = key == "herbalism" and "herbArrow" or (key == "mining" and "oreArrow") or nil
        if field then
            local label = field == "herbArrow" and L.OPT_HERBARROW or L.OPT_OREARROW
            local function Set(v)
                if ns.Arrow then ns.Arrow.HerbMode(v, field == "oreArrow" and field or nil) else C().Char()[field] = v end
            end
            local arrow = Chk(label, function() return C().Char()[field] == true end, Set,
                field == "herbArrow" and L.TIP_HERBARROW or L.TIP_OREARROW)
            Needs(arrow, label, GMLoaded, L.GM_MISSING, function() Set(not (C().Char()[field] == true)) end)
            Pair(arrow, nil, 24, GathersIt)
            -- minimap tracking (Find Herbs / Find Minerals), per character: shows what the
            -- minimap really does; a click switches the minimap search
            Pair(Chk(L.OPT_TRACK, function()
                    if ns.Track then
                        local on = ns.Track.IsOn(key)
                        if on ~= nil then return on end
                    end
                    local tr = C().Char().track; return not (tr and tr[key] == false)
                end,
                function(v) if ns.Track then ns.Track.Set(key, v) end end, L.TIP_TRACK), nil, 24, GathersIt)
        end
    end

    -- Skyborne: leyline arrow (10 Dec 2026, the same as Squared Away's), only for characters
    -- with the racial; needs Skyborne Leyline & Convergence Marker; off while on in Squared Away
    local sky = Section(L.SEC_SKY)
    sky.hideEmpty = true
    do
        local function Known() return ns.Ley and ns.Ley.Known() end
        local ley = Chk(L.OPT_LEY, function() return ns.Ley and ns.Ley.IsOn() end,
            function(v) if ns.Ley then ns.Ley.Set(v) end end, L.TIP_LEY)
        local base = ley.Update
        ley.Update = function()
            local marker = ns.Ley and ns.Ley.MarkerOn()
            local inSA = ns.Ley and ns.Ley.InSA()
            local note = (not marker and L.LEY_MISSING) or (inSA and L.IN_SA) or nil
            ley.text:SetText(note and (L.OPT_LEY .. " |cff999999(" .. note .. ")|r") or L.OPT_LEY)
            ley:SetAlpha(note and 0.45 or 1)
            if note then ley.fill:Hide() else base() end
        end
        ley:SetScript("OnClick", function()
            if not ns.Ley then return end
            if ns.Ley.InSA() then SAMsg(); return end
            ns.Ley.Set(not ns.Ley.IsOn())
            ley.Update()
        end)
        Pair(ley, nil, 24, Known)
    end

    BuildTabs()

    -- Buttons and credit
    local bottom = CreateFrame("Frame", nil, win)
    bottom:SetSize(400, 50)
    local b1 = Tip(FlatButton(bottom, L.BTN_LIST, 112), L.BTN_LIST, L.TIP_BTN_LIST)
    b1:SetPoint("TOPLEFT", 18, -4)
    b1:SetScript("OnClick", function() ns.Gather.Toggle() end)
    local b2 = Tip(FlatButton(bottom, L.BTN_INFO, 112), L.BTN_INFO, L.TIP_BTN_INFO)
    b2:SetPoint("LEFT", b1, "RIGHT", 8, 0)
    b2:SetScript("OnClick", function() ToggleInfo("settings") end)
    local b3 = Tip(FlatButton(bottom, L.BTN_RESET, 132), L.BTN_RESET, L.TIP_BTN_RESET)
    b3:SetPoint("LEFT", b2, "RIGHT", 8, 0)
    b3:SetScript("OnClick", function() ns.ResetWindows() end)
    local credit = bottom:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    credit:SetPoint("TOPLEFT", 18, -36)
    credit:SetPoint("TOPRIGHT", -18, -36)
    credit:SetJustifyH("LEFT")
    credit:SetText(L.CREDIT)
    bottom:SetWidth(COL_W * 2 + 14)
    bottomBar = bottom

    win:SetScript("OnShow", function(self)
        -- 15 Dec 2026 (Andreas): always centered and modal, above every Fieldkit window
        self:ClearAllPoints()
        self:SetPoint("CENTER")
        self:Raise()
        ns.SettingsRefresh()
        if ns.Arrow then ns.Arrow.SetMovable(true) end
        if ns.LootText then ns.LootText.SetMovable(true) end
    end)
    win:SetScript("OnHide", function()
        local h = _G.FieldkitHelp -- it lay above the setup
        if h then h:SetFrameStrata("HIGH") end
        if ns.Arrow then ns.Arrow.SetMovable(false) end
        if ns.LootText then ns.LootText.SetMovable(false) end
    end)
    ns.MakeModal(win)
end

function ns.SettingsRefresh()
    if not win or not win:IsShown() then return end
    for _, c in ipairs(checks) do
        if c.Update then c.Update() end
    end
    Layout()
end

function ns.ToggleSettings()
    if not ns.Core or not ns.Core.Char() then return end
    if not win then Build() end
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
    win:SetShown(not win:IsShown())
end

-- left-click Fieldkit window, right-click gathering list, shift + click settings (7 Dec 2026)
mm:SetScript("OnClick", function(_, button)
    if IsControlKeyDown() and ns.Chars then
        -- 11 Dec 2026: Ctrl + click: my characters, their professions and recipes
        ns.Chars.Toggle()
    elseif IsShiftKeyDown() then
        ns.ToggleSettings()
    elseif button == "RightButton" then
        ns.Gather.Toggle()
    else
        ns.Core.ToggleMain()
    end
end)

------------------------------------------------------------
-- Esc > Options > AddOns: a small page with a button to the settings window
------------------------------------------------------------
local function OptionsPanel()
    local panel = CreateFrame("Frame")
    panel.name = "Fieldkit"
    local t = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 16, -16)
    t:SetText("Fieldkit [Forever] " .. Version())
    local d = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -10)
    d:SetText(L.PANEL_TEXT)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(180, 24)
    b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -12)
    b:SetText(L.PANEL_BUTTON)
    b:SetScript("OnClick", function()
        if not win or not win:IsShown() then ns.ToggleSettings() end
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
    end)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local cat = Settings.RegisterCanvasLayoutCategory(panel, "Fieldkit")
        Settings.RegisterAddOnCategory(cat)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    if not ns.Core or not ns.Core.Char() then return end
    UpdateMinimap()
    pcall(OptionsPanel)
end)

-- 13 Dec 2026 (Andreas): open the bags with the mailbox (switch in the setup, on by default);
-- closes them again on leaving, but only if Fieldkit opened them.
-- Blizzard's bags: opened and closed in the name of the mail window (Blizzard remembers the opener).
-- Baganator: it ignores CloseAllBags on purpose and replaces ToggleAllBags with its own
-- toggle, so with Baganator Fieldkit checks its backpack window and toggles that.
do
    local opened = false
    local function Baganator()
        return _G.Baganator ~= nil and type(ToggleAllBags) == "function"
    end
    -- Baganator's backpack windows: "Baganator_SingleViewBackpackViewFrame<group>" and the
    -- category view; the group name is not fixed, so look them up by name
    local bagaFrames
    local lastLook = -100
    local function BagaShown(quick)
        -- found none yet: look again (quick = often asked: at most every 5 seconds)
        if not bagaFrames or (#bagaFrames == 0 and not (quick and GetTime() - lastLook < 5)) then
            lastLook = GetTime()
            bagaFrames = {}
            for k, v in pairs(_G) do
                if type(k) == "string" and k:find("^Baganator_.*BackpackViewFrame") and type(v) == "table" and v.IsShown then
                    bagaFrames[#bagaFrames + 1] = v
                end
            end
        end
        -- IsVisible, not IsShown: child frames carry the same name start and count as
        -- "shown" even while the bag window itself is closed (13 Dec 2026: bags never opened)
        for _, fr in ipairs(bagaFrames) do
            if fr.IsVisible and fr:IsVisible() then return fr end
        end
        return false
    end
    local function BlizzOpen()
        local cb = _G.ContainerFrameCombinedBags
        if cb and cb:IsShown() then return cb end
        for i = 1, 13 do
            local c = _G["ContainerFrame" .. i]
            if c and c:IsShown() then return c end
        end
        return false
    end
    -- the open bag window, for the send list beside it (Send.lua)
    function ns.BagFrame()
        -- BagaShown may find a part of the window (the close button has the same name start, and
        -- pairs() has no fixed order): go up to the window itself (20 Dec 2026: the list stood
        -- beside the close button, over the bags)
        local w = Baganator() and BagaShown(true) or not Baganator() and BlizzOpen()
        for _ = 1, 20 do
            local p = w and w.GetParent and w:GetParent()
            if not p or p == UIParent or p == _G.WorldFrame then break end
            w = p
        end
        return w or nil
    end
    local function AnyOpen()
        if Baganator() then return BagaShown() end
        return BlizzOpen()
    end
    local function Open()
        if AnyOpen() then return end -- already open: leave them as they are
        if Baganator() then
            pcall(ToggleAllBags)
            opened = BagaShown() and true or false
        elseif OpenAllBags then
            pcall(OpenAllBags, _G.MailFrame)
            opened = true
        end
    end
    local function Close()
        if not opened then return end
        opened = false
        if Baganator() then
            if BagaShown() then pcall(ToggleAllBags) end
            return
        end
        if CloseAllBags then
            pcall(CloseAllBags, _G.MailFrame)
            if BlizzOpen() then pcall(CloseAllBags) end
        end
        if BlizzOpen() and CloseBackpack then pcall(CloseBackpack) end
    end
    local hooked = false
    local mev = CreateFrame("Frame")
    mev:RegisterEvent("MAIL_SHOW")
    mev:RegisterEvent("MAIL_CLOSED")
    mev:SetScript("OnEvent", function(_, event)
        local db = FieldkitDB and FieldkitDB.settings
        if event == "MAIL_SHOW" then
            -- the mail window closing is the surest sign (MAIL_CLOSED does not always come)
            if not hooked and _G.MailFrame and MailFrame.HookScript then
                hooked = true
                MailFrame:HookScript("OnHide", function() C_Timer.After(0, Close) end)
            end
            if db and db.mailBags == false then return end
            -- a moment later, so Baganator's own "open at the mailbox" (if on) goes first
            C_Timer.After(0.1, Open)
        else
            C_Timer.After(0, Close)
        end
    end)
end
