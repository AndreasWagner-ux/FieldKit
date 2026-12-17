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

local loading = false

-- Is an addon in the AddOns folder? (loaded or not)
local function AddonInstalled(name)
    local fn = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
    if not fn then return false end
    local ok, n, _, _, _, reason = pcall(fn, name)
    return ok and n ~= nil and reason ~= "MISSING" or false
end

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
local function ToggleInfo(key)
    -- 11 Dec 2026: the new info window (Help.lua) replaces this one; key = Abschnitt to open at
    if ns.ToggleHelp then return ns.ToggleHelp(type(key) == "string" and key or nil) end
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
local items = {}    -- { widget, height, show = function() -> bool } in order
local profChecks = {}
local noProfs, noGather
local gatherRows = {} -- per gathering profession: { title, checks }
-- 8 Dec 2026: fishing too, with its block of fish in the gathering list
local GATHER_KEYS = { "herbalism", "skinning", "mining", "fishing" }

-- 8 Dec 2026: card layout (Andreas picked "proposal 2"): two columns of cards, each card
-- a framed panel with its title and a small status badge, one switch per row so no label
-- is cut off. Cards that depend on the character's professions take only the room they need.
local COL_W = 420           -- width of a column (card width + gap)
local CARD_W = 404          -- width of a card
local PAD = 12              -- inner margin of a card
local INNER = CARD_W - 2 * PAD
local curCol = 1
local bottomBar
local cards = {}
local curCard

local function Add(widget, height, show, x)
    local it = { w = widget, h = height, show = show, x = x or 0 }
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

-- two short switches side by side on one row (e.g. meters / yards)
local function Side(left, right, height)
    local row = CreateFrame("Frame", nil, win)
    row:SetSize(INNER, height or 24)
    local half = math.floor(INNER / 2)
    left:SetParent(row); left:ClearAllPoints(); left:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0); left:SetWidth(half - 6)
    right:SetParent(row); right:ClearAllPoints(); right:SetPoint("TOPLEFT", row, "TOPLEFT", half, 0); right:SetWidth(half)
    return Add(row, height or 24)
end
local function Pair(left, right, height, showLeft, showRight)
    Row(left, height, showLeft)
    if right then Row(right, height, showRight) end
end

-- a card: framed panel with title (and an optional badge on the right)
local function Section(text, badge)
    local c = { col = curCol, items = {}, badge = badge }
    local f = CreateFrame("Frame", nil, win, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetWidth(CARD_W)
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
    c.frame, c.badgeFrame = f, bg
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

local function GMLoaded()
    local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if fn then
        local ok, loaded = pcall(fn, "GatherMate2")
        if ok then return loaded and true or false end
    end
    return AddonInstalled("GatherMate2")
end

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

local function Layout()
    local ys = { -38, -38 }
    for _, c in ipairs(cards) do
        local col = c.col or 1
        local x0 = 10 + (col - 1) * COL_W
        local any = false
        for _, it in ipairs(c.items) do
            if not it.show or it.show() then any = true break end
        end
        if not any and c.hideEmpty then
            c.frame:Hide()
            for _, it in ipairs(c.items) do it.w:Hide() end
        else
            local top = ys[col]
            local y = top - 30
            for _, it in ipairs(c.items) do
                it.w:ClearAllPoints()
                if not it.show or it.show() then
                    it.w:SetPoint("TOPLEFT", win, "TOPLEFT", x0 + PAD + (it.x or 0), y)
                    it.w:SetFrameLevel(c.frame:GetFrameLevel() + 2)
                    it.w:Show()
                    y = y - it.h
                else
                    it.w:Hide()
                end
            end
            y = y - 6
            c.frame:ClearAllPoints()
            c.frame:SetPoint("TOPLEFT", win, "TOPLEFT", x0, top)
            c.frame:SetHeight(top - y)
            c.frame:Show()
            if c.Update then c.Update() end
            ys[col] = y - 10
        end
    end
    local y = math.min(ys[1], ys[2])
    if bottomBar then
        bottomBar:ClearAllPoints()
        bottomBar:SetPoint("TOPLEFT", win, "TOPLEFT", 0, y)
        bottomBar:Show()
        y = y - 62
    end
    win:SetHeight(-y + 4)
end

local function Build()
    win = Window("FieldkitSettings", COL_W * 2 + 14, 600, "Fieldkit [Forever] " .. Version())
    local function Chk(label, get, set, tip, wide)
        local b = Check(win, label, 0, 0, get, set, tip)
        b:SetWidth(INNER)
        return b
    end

    curCol = 1
    -- Window
    Section(L.SEC_WINDOW)
    Pair(Chk(L.OPT_AUTO, function() return S().autoOpen end, function(v) S().autoOpen = v end, L.TIP_AUTO, true))
    Pair(Chk(L.OPT_FK, function() return S().showFK end, function(v) S().showFK = v; C().UpdateToggleButton() end, L.TIP_FK),
        Chk(L.OPT_MM, function() return S().minimap end, function(v) S().minimap = v; UpdateMinimap() end, L.TIP_MM))

    Pair(Chk(L.OPT_PROFITBOX, function() return S().profitBox ~= false end, function(v)
        S().profitBox = v
        local b = _G.FieldkitProfitBox
        if b and not v then b:Hide() end
    end, L.TIP_PROFITBOX, true))
    -- at a vendor: sell junk and repair (8 Dec 2026, also in SquaredAway). 10 Dec 2026: while
    -- Squared Away has one of them on, it is greyed here and a click says why
    local junk = Chk(L.OPT_JUNK, function() return S().autoJunk ~= false end, function(v) S().autoJunk = v end, L.TIP_JUNK)
    NotInSA(junk, L.OPT_JUNK, "junk", function() S().autoJunk = not (S().autoJunk ~= false) end)
    local repair = Chk(L.OPT_REPAIR, function() return S().autoRepair ~= false end, function(v) S().autoRepair = v end, L.TIP_REPAIR)
    NotInSA(repair, L.OPT_REPAIR, "repair", function() S().autoRepair = not (S().autoRepair ~= false) end)
    Pair(junk, repair)
    -- 13 Dec 2026 (Andreas): bags open with the mailbox
    Pair(Chk(L.OPT_MAILBAGS, function() return S().mailBags ~= false end, function(v) S().mailBags = v end, L.TIP_MAILBAGS, true))

    -- Prices (auction house): source and Fieldkit's own scan (8 Dec 2026)
    Section(L.SEC_PRICES, function()
        local v = S().priceSource or "auto"
        return v == "fieldkit" and L.OPT_SRC_FK or (v == "auctionator" and L.OPT_SRC_AUX or L.BADGE_AUTO)
    end)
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
    Pair(sAux, Chk(L.OPT_AUTOSCAN, function() return S().autoScan == true end, function(v) S().autoScan = v end, L.TIP_AUTOSCAN))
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
    -- 14 Dec 2026 (Andreas): loot text above the character
    Pair(Chk(GetLocale() == "deDE" and "Beute-Text über dem Charakter" or "Loot text above the character",
        function() return S().lootText ~= false end,
        function(v) S().lootText = v; if ns.LootText then ns.LootText.SetMovable(win:IsShown()) end end,
        GetLocale() == "deDE" and "Was du bekommst, schwebt kurz über deinem Charakter nach oben: grün für diesen Charakter, gelb für einen anderen deiner Charaktere, grau der Rest, mit der Anzahl in den Taschen. Solange das Setup offen ist, zeigt ein Rahmen den Startpunkt: ziehen zum Verschieben. Test: /fk beute"
            or "What you get floats up above your character: green for this character, yellow for another of your characters, grey for the rest, with the count in your bags. While the setup is open a frame shows the start point: drag to move. Test: /fk loot",
        true))
    local tt = Chk(L.OPT_TOMTOM, function() return S().tomtom ~= false end, function(v) S().tomtom = v end, L.TIP_TOMTOM, true)
    Needs(tt, L.OPT_TOMTOM, TomTomInstalled, L.TOMTOM_MISSING, function() S().tomtom = not (S().tomtom ~= false) end)
    Pair(tt)
    Pair(Chk(L.OPT_CITIES, function() return S().gatherCities == true end,
        function(v) S().gatherCities = v end, L.TIP_CITIES, true))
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
    -- units: two checks that act like radio buttons
    local meter = Chk(L.OPT_METERS, function() return S().units == "m" end,
        function() S().units = "m" end, L.TIP_UNITS)
    local yards = Chk(L.OPT_YARDS, function() return S().units ~= "m" end,
        function() S().units = "yd" end, L.TIP_UNITS)
    meter:SetScript("OnClick", function() S().units = "m"; meter.Update(); yards.Update() end)
    yards:SetScript("OnClick", function() S().units = "yd"; meter.Update(); yards.Update() end)
    Side(meter, yards)
    Add(Slider(win, L.OPT_ARROWSIZE, 0, 0, INNER, 50, 200,
        function() return S().arrowSize or 100 end,
        function(v) S().arrowSize = v; if ns.Arrow then ns.Arrow.Refresh() end end,
        function(v) return v .. " %" end, L.TIP_ARROWSIZE), 40, nil, 0)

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

    curCol = 2
    -- Gathering list
    Section(L.SEC_LIST, function() return S().gatherShow and L.BADGE_ON or L.BADGE_OFF end)
    Pair(Chk(L.OPT_LIST, function() return S().gatherShow end, function(v) ns.Gather.Toggle(v) end, L.TIP_LIST),
        Chk(L.OPT_COMBAT, function() return S().gatherCombat end, function(v) S().gatherCombat = v; ns.Gather.UpdateShown() end, L.TIP_COMBAT))
    Pair(Chk(L.OPT_BANK, function() return S().bank end, function(v) S().bank = v; ns.Gather.Refresh() end, L.TIP_BANK),
        Chk(L.OPT_RESOLVE, function() return S().resolve end, function(v) S().resolve = v; ns.Gather.Refresh() end, L.TIP_RESOLVE))
    Pair(Chk(L.OPT_SUGGEST, function() return S().suggest end, function(v) S().suggest = v; ns.Gather.Refresh() end, L.TIP_SUGGEST),
        Chk(L.OPT_MATTIP, function() return S().matTip end, function(v) S().matTip = v end, L.TIP_MATTIP))
    Add(Slider(win, L.OPT_STACK, 0, 0, INNER, 1, 20,
        function() return S().stack or 10 end,
        function(v) S().stack = v; ns.Gather.Refresh() end,
        function(v) return tostring(v) end, L.TIP_STACK), 40, nil, 0)
    -- (sliders are placed with an inset of 18)

    -- Professions (crafting): one block each in the gathering list
    Section(L.SEC_PROFS)
    noProfs = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    noProfs:SetTextColor(0.6, 0.6, 0.6)
    noProfs:SetText(L.NO_PROFS)
    do
        local holder = CreateFrame("Frame", nil, win)
        holder:SetSize(INNER, 20)
        noProfs:SetParent(holder); noProfs:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -2)
        Add(holder, 22, function() return #ns.Gather.ProfKeys() == 0 end)
    end
    -- same look as the gatherers (8 Dec 2026, Andreas): name left in gold, skill right,
    -- a full-width bar, the switch below
    for i = 1, 12 do
        local holder = CreateFrame("Frame", nil, win)
        holder:SetSize(INNER, 56)
        local t = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        t:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -2)
        local rk = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rk:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, -2)
        local bar = SkillBar(holder, INNER)
        bar:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -17)
        local b = Chk(L.OPT_SHOWINLIST, function() return false end, function() end, L.TIP_PROF)
        b:SetParent(holder); b:ClearAllPoints(); b:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -30)
        b:SetWidth(INNER)
        b.title, b.rank, b.bar = t, rk, bar
        profChecks[i] = b
        Add(holder, 58, function() return ns.Gather.ProfKeys()[i] ~= nil end)
    end

    -- Gatherers: herbalism, skinning, mining (only those you know)
    Section(L.SEC_GATHER)
    do
        local holder = CreateFrame("Frame", nil, win)
        holder:SetSize(INNER, 20)
        noGather = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        noGather:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -2)
        noGather:SetTextColor(0.6, 0.6, 0.6)
        noGather:SetText(L.NO_GATHER)
        Add(holder, 22, function()
            local p = C().Char().profs
            return not (p.herbalism or p.skinning or p.mining or p.fishing)
        end)
    end
    -- minimap tracking switch (Find Herbs / Find Minerals), per character
    local function TrackChk(key)
        -- shows what the minimap really does; a click switches the minimap search
        return Chk(L.OPT_TRACK, function()
                if ns.Track then
                    local on = ns.Track.IsOn(key)
                    if on ~= nil then return on end
                end
                local t = C().Char().track; return not (t and t[key] == false)
            end,
            function(v)
                if ns.Track then ns.Track.Set(key, v) end
            end, L.TIP_TRACK)
    end
    for _, key in ipairs(GATHER_KEYS) do
        local function Has() return C().Char().profs[key] ~= nil end
        local title = CreateFrame("Frame", nil, win)
        title:SetSize(INNER, 30)
        local t = title:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        t:SetPoint("TOPLEFT", title, "TOPLEFT", 0, -2)
        local rk = title:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rk:SetPoint("TOPRIGHT", title, "TOPRIGHT", 0, -2)
        local bar = SkillBar(title, INNER)
        bar:SetPoint("TOPLEFT", title, "TOPLEFT", 0, -17)
        title.Update = function()
            local pr = C().Char().profs[key]
            if pr then
                t:SetText(pr.name)
                rk:SetText((pr.rank or 0) .. " / " .. (pr.max or 0))
                bar.Set(pr.rank, pr.max)
            end
        end
        checks[#checks + 1] = title
        Add(title, 32, Has)
        -- 8 Dec 2026: the switch shows the block with what you carry in the gathering list
        local count = Chk(L.OPT_SHOWINLIST,
            function() return not C().Char().gather.off["gather_" .. key] end,
            function(v)
                C().Char().gather.off["gather_" .. key] = (not v) or nil
                ns.Gather.Refresh()
            end, L.TIP_SHOWINLIST_GATHER)
        if key == "herbalism" then
            local herb = Chk(L.OPT_HERBARROW, function() return C().Char().herbArrow == true end,
                function(v) if ns.Arrow then ns.Arrow.HerbMode(v) else C().Char().herbArrow = v end end, L.TIP_HERBARROW)
            Needs(herb, L.OPT_HERBARROW, GMLoaded, L.GM_MISSING, function()
                local v = not (C().Char().herbArrow == true)
                if ns.Arrow then ns.Arrow.HerbMode(v) else C().Char().herbArrow = v end
            end)
            Pair(herb, count, 24, Has, Has)
            Pair(TrackChk(key), nil, 24, Has)
        elseif key == "mining" then
            local ore = Chk(L.OPT_OREARROW, function() return C().Char().oreArrow == true end,
                function(v) if ns.Arrow then ns.Arrow.HerbMode(v, "oreArrow") else C().Char().oreArrow = v end end, L.TIP_OREARROW)
            Needs(ore, L.OPT_OREARROW, GMLoaded, L.GM_MISSING, function()
                local v = not (C().Char().oreArrow == true)
                if ns.Arrow then ns.Arrow.HerbMode(v, "oreArrow") else C().Char().oreArrow = v end
            end)
            Pair(ore, count, 24, Has, Has)
            Pair(TrackChk(key), nil, 24, Has)
        elseif count then
            Pair(count, nil, 24, Has)
        end
    end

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
    b3:SetScript("OnClick", function()
        C().ResetMain()
        ns.Gather.ResetPlace()
    end)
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
        if ns.Modal then ns.Modal(true) end
        ns.SettingsRefresh()
        if ns.Arrow then ns.Arrow.SetMovable(true) end
        if ns.LootText then ns.LootText.SetMovable(true) end
    end)
    win:SetScript("OnHide", function()
        if ns.Modal then ns.Modal(false) end
        if ns.Arrow then ns.Arrow.SetMovable(false) end
        if ns.LootText then ns.LootText.SetMovable(false) end
    end)
end

function ns.SettingsRefresh()
    if not win or not win:IsShown() then return end
    -- crafting profession switches
    local keys = ns.Gather.ProfKeys()
    local off = ns.Core.Char().gather.off
    for i, b in ipairs(profChecks) do
        local key = keys[i]
        if key then
            local pr = ns.Core.Char().profs[key]
            b.title:SetText(pr and pr.name or D.PROFS[key].names[GetLocale() == "deDE" and 2 or 1])
            b.rank:SetText(pr and ((pr.rank or 0) .. " / " .. (pr.max or 0)) or "")
            b.bar.Set(pr and pr.rank, pr and pr.max)
            b.get = function() return not off[key] end
            b:SetScript("OnClick", function()
                off[key] = (not off[key]) or nil
                b.Update()
                ns.Gather.Refresh()
            end)
        end
    end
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
    local function BagaShown()
        if not bagaFrames then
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
            if fr.IsVisible and fr:IsVisible() then return true end
        end
        return false
    end
    local function BlizzOpen()
        local cb = _G.ContainerFrameCombinedBags
        if cb and cb:IsShown() then return true end
        for i = 1, 13 do
            local c = _G["ContainerFrame" .. i]
            if c and c:IsShown() then return true end
        end
        return false
    end
    local function AnyOpen()
        if Baganator() then return BagaShown() end
        return BlizzOpen()
    end
    local function Open()
        if AnyOpen() then return end -- already open: leave them as they are
        if Baganator() then
            pcall(ToggleAllBags)
            opened = BagaShown()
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
