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

local function Heading(parent, text, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fs:SetPoint("TOPLEFT", 16, y)
    fs:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    fs:SetText(text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", 16, y - 16)
    line:SetPoint("TOPRIGHT", -16, y - 16)
    line:SetHeight(1)
    line:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
    return fs, line
end

local checks = {}

local function Check(parent, label, x, y, get, set, tip)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(176, 20)
    b:SetPoint("TOPLEFT", x, y)
    b.box = b:CreateTexture(nil, "ARTWORK")
    b.box:SetSize(14, 14)
    b.box:SetPoint("LEFT", 0, 0)
    b.box:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
    b.fill = b:CreateTexture(nil, "OVERLAY")
    b.fill:SetSize(8, 8)
    b.fill:SetPoint("CENTER", b.box, "CENTER")
    b.fill:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b.box, "RIGHT", 6, 0)
    b.text:SetPoint("RIGHT", 0, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    b.text:SetText(label)
    b.get = get
    function b.Update() b.fill:SetShown(b.get() and true or false) end
    b:SetScript("OnClick", function()
        set(not b.get())
        b.Update()
    end)
    Tip(b, label, tip)
    checks[#checks + 1] = b
    return b
end

local loading = false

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
local info
local function ToggleInfo()
    if not info then
        info = Window("FieldkitInfo", 440, 200, L.INFO_TITLE)
        local y = -38
        for _, line in ipairs(L.INFO) do
            local fs = info:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("TOPLEFT", 16, y)
            fs:SetWidth(408)
            fs:SetJustifyH("LEFT")
            fs:SetText(line)
            y = y - math.max(10, fs:GetStringHeight()) - 3
        end
        info:SetHeight(-y + 16)
    end
    info:SetShown(not info:IsShown())
end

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
    icon:SetSize(18, 18)
    icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexture("Interface\\Icons\\INV_Pick_02")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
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
    GameTooltip:AddLine(L.MM_DRAG, 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
mm:SetScript("OnLeave", GameTooltip_Hide)

------------------------------------------------------------
-- Settings window
------------------------------------------------------------
local win
local profChecks = {}
local lower -- everything below the profession switches
local noProfs

local function Build()
    win = Window("FieldkitSettings", 400, 560, "Fieldkit [Forever] " .. Version())

    -- Window
    Heading(win, L.SEC_WINDOW, -38)
    Check(win, L.OPT_AUTO, 18, -60, function() return S().autoOpen end,
        function(v) S().autoOpen = v end, L.TIP_AUTO):SetWidth(360)
    Check(win, L.OPT_FK, 18, -84, function() return S().showFK end,
        function(v) S().showFK = v; C().UpdateToggleButton() end, L.TIP_FK)
    Check(win, L.OPT_MM, 210, -84, function() return S().minimap end,
        function(v) S().minimap = v; UpdateMinimap() end, L.TIP_MM)

    -- Gathering list
    Heading(win, L.SEC_LIST, -116)
    Check(win, L.OPT_LIST, 18, -138, function() return S().gatherShow end,
        function(v) ns.Gather.Toggle(v) end, L.TIP_LIST)
    Check(win, L.OPT_COMBAT, 210, -138, function() return S().gatherCombat end,
        function(v) S().gatherCombat = v; ns.Gather.UpdateShown() end, L.TIP_COMBAT)
    Check(win, L.OPT_BANK, 18, -162, function() return S().bank end,
        function(v) S().bank = v; ns.Gather.Refresh() end, L.TIP_BANK)
    Check(win, L.OPT_RESOLVE, 210, -162, function() return S().resolve end,
        function(v) S().resolve = v; ns.Gather.Refresh() end, L.TIP_RESOLVE)
    Check(win, L.OPT_SUGGEST, 18, -186, function() return S().suggest end,
        function(v) S().suggest = v; ns.Gather.Refresh() end, L.TIP_SUGGEST):SetWidth(360)
    Slider(win, L.OPT_STACK, 18, -216, 364, 1, 20,
        function() return S().stack or 10 end,
        function(v) S().stack = v; ns.Gather.Refresh() end,
        function(v) return tostring(v) end, L.TIP_STACK)

    -- Professions on the list (filled in on show)
    Heading(win, L.SEC_PROFS, -260)
    noProfs = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    noProfs:SetPoint("TOPLEFT", 18, -284)
    noProfs:SetTextColor(0.6, 0.6, 0.6)
    noProfs:SetText(L.NO_PROFS)
    for i = 1, 12 do
        local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
        local b = Check(win, "", 18 + col * 192, -282 - row * 24,
            function() return false end, function() end, L.TIP_PROF)
        b:Hide()
        profChecks[i] = b
    end

    -- Hints and buttons sit in a frame that moves down with the number of professions
    lower = CreateFrame("Frame", nil, win)
    lower:SetPoint("TOPLEFT", 0, -304)
    lower:SetPoint("TOPRIGHT", 0, -304)
    lower:SetHeight(200)
    Heading(lower, L.SEC_HINTS, 0)
    Check(lower, L.OPT_TRAINER, 18, -22, function() return S().trainerNote end,
        function(v) S().trainerNote = v end, L.TIP_TRAINER):SetWidth(360)
    Check(lower, L.OPT_MATTIP, 18, -46, function() return S().matTip end,
        function(v) S().matTip = v end, L.TIP_MATTIP):SetWidth(360)
    Slider(lower, L.OPT_SOON, 18, -76, 364, 5, 50,
        function() return S().soon or 25 end,
        function(v) S().soon = v; C().RefreshMain() end,
        function(v) return L.SKILL_POINTS:format(v) end, L.TIP_SOON)

    local b1 = Tip(FlatButton(lower, L.BTN_LIST, 112), L.BTN_LIST, L.TIP_BTN_LIST)
    b1:SetPoint("TOPLEFT", 18, -124)
    b1:SetScript("OnClick", function() ns.Gather.Toggle() end)
    local b2 = Tip(FlatButton(lower, L.BTN_INFO, 112), L.BTN_INFO, L.TIP_BTN_INFO)
    b2:SetPoint("LEFT", b1, "RIGHT", 8, 0)
    b2:SetScript("OnClick", ToggleInfo)
    local b3 = Tip(FlatButton(lower, L.BTN_RESET, 132), L.BTN_RESET, L.TIP_BTN_RESET)
    b3:SetPoint("LEFT", b2, "RIGHT", 8, 0)
    b3:SetScript("OnClick", function()
        C().ResetMain()
        ns.Gather.ResetPlace()
    end)

    local credit = lower:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    credit:SetPoint("TOPLEFT", 18, -160)
    credit:SetText(L.CREDIT)

    win:SetScript("OnShow", function() ns.SettingsRefresh() end)
end

function ns.SettingsRefresh()
    if not win or not win:IsShown() then return end
    -- profession switches
    local keys = ns.Gather.ProfKeys()
    local off = ns.Core.Char().gather.off
    for i, b in ipairs(profChecks) do
        local key = keys[i]
        if key then
            local pr = ns.Core.Char().profs[key]
            b.text:SetText(pr and pr.name or D.PROFS[key].names[GetLocale() == "deDE" and 2 or 1])
            b.get = function() return not off[key] end
            b:SetScript("OnClick", function()
                off[key] = (not off[key]) or nil
                b.Update()
                ns.Gather.Refresh()
            end)
            b:Show()
        else
            b:Hide()
        end
    end
    noProfs:SetShown(#keys == 0)
    local rowsUsed = math.max(1, math.ceil(#keys / 2))
    local top = -286 - rowsUsed * 24
    lower:ClearAllPoints()
    lower:SetPoint("TOPLEFT", 0, top)
    lower:SetPoint("TOPRIGHT", 0, top)
    win:SetHeight(-top + 182)
    for _, c in ipairs(checks) do
        if c.Update then c.Update() end
    end
end

function ns.ToggleSettings()
    if not ns.Core or not ns.Core.Char() then return end
    if not win then Build() end
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
    win:SetShown(not win:IsShown())
end

mm:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
        ns.ToggleSettings()
    else
        ns.Gather.Toggle()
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
