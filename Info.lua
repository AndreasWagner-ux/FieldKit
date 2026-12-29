-- Fieldkit [Forever] - the short info window (29 Dec 2026, Andreas)
-- Logo, name, a few list points, two flags for the language, the NexusDB version and the button
-- "Details", which opens the long info window (Help.lua). Opens by itself once per account after
-- the first login, never in combat. Later: the "?" in the profession window or /fk help.
-- The button "Changelog" shows in the same window what is new in the last
-- five versions, the newest on top, with the mouse wheel to scroll (texts in Changelog.lua). After an update the window opens once on that page.
-- The flags count for both info windows only; the rest of Fieldkit speaks the game's language.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local W, M = 850, 28 -- width, margin left and right
local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.97 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local WHITE = "Interface\\Buttons\\WHITE8x8"

local TEXT = {
    de = {
        sub = "Dein Helfer für Berufe und Sammeln in WoW Forever",
        points = {
            { "Upgrades", "bessere Rüstung und Waffen für dich und alle deine Twinks" },
            { "Händler", "was sie anbieten, was es kostet und wo du sie findest" },
            { "Rezepte", "alle Rezepte aller Berufe, auch die ungelernten" },
            { "Übersicht", "was du jetzt lernen kannst, welche Lehrer es dir beibringen und wo du sie findest" },
            { "Werkbank", "was du jetzt herstellen solltest, für Skillpunkte oder Gold" },
            { "Ausbildung", "der Weg eines Berufs, Schritt für Schritt" },
            { "Sammel- und Einkaufsliste", "accountweit, was dir und deinen Twinks noch fehlt" },
            { "Richtungspfeil", "der Weg zu Lehrern, Händlern, Kräutern und Erzen" },
            { nil, "... und vieles mehr" },
        },
        nexus = "Verbunden mit NexusDB %s",
        old = "NexusDB %s ist zu alt, bitte aktualisieren.",
        none = "NexusDB fehlt, bitte installieren.",
        details = "Details",
        changes = "Changelog",
        back = "< Zurück",
    },
    en = {
        sub = "Your helper for professions and gathering in WoW Forever",
        points = {
            { "Upgrades", "better armor and weapons for you and all your alts" },
            { "Vendors", "what they sell, what it costs and where to find them" },
            { "Recipes", "every recipe of every profession, even the ones you have not learned" },
            { "Overview", "what you can learn now, which trainers teach it and where to find them" },
            { "Workbench", "what to craft now, for skill points or for gold" },
            { "Training", "the way of a profession, step by step" },
            { "Gathering and shopping list", "account-wide, what you and your alts still need" },
            { "Arrow", "the way to trainers, vendors, herbs and ore" },
            { nil, "... and much more" },
        },
        nexus = "Connected to NexusDB %s",
        old = "NexusDB %s is too old, please update it.",
        none = "NexusDB is missing, please install it.",
        details = "Details",
        changes = "Changelog",
        back = "< Back",
    },
}

local function Version(addon)
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    return get and get(addon, "Version") or nil
end

local win, sub, nexus, details, changes, flags
local showChanges = false -- the window shows the changelog
local rows, heads = {}, {}
local sf, content, track, thumb -- the scroll area with the points and its narrow bar
local TOP, BOTTOM, MAX_H = 152, 50, 560 -- space above and below the points, highest window height

local function Backdrop(f, c)
    if not f.SetBackdrop then return end
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(c[1], c[2], c[3], c[4] or 1)
    f:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
end

-- text in the game's own font, a little larger than usual
local function Text(parent, size, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local file, _, flag = fs:GetFont()
    if file then fs:SetFont(file, size, flag or "") end
    fs:SetTextColor(r or 1, g or 1, b or 1)
    fs:SetJustifyH("LEFT")
    return fs
end

local function Row(i)
    if not rows[i] then
        local r = { dot = Text(content, 15, 0.56, 0.75, 0.35), text = Text(content, 15) }
        r.dot:SetText("•")
        r.text:SetWidth(W - 2 * M - 18)
        rows[i] = r
    end
    return rows[i]
end
local function Head(i)
    heads[i] = heads[i] or Text(content, 16, ACCENT[1], ACCENT[2], ACCENT[3])
    return heads[i]
end

local function Scroll(y)
    local h = sf:GetHeight()
    local max = math.max(0, content:GetHeight() - h)
    y = math.min(max, math.max(0, y))
    sf:SetVerticalScroll(y)
    track:SetShown(max > 0)
    thumb:SetShown(max > 0)
    if max > 0 then
        local th = math.max(24, h * h / content:GetHeight())
        thumb:SetHeight(th)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", track, "TOP", 0, -(h - th) * y / max)
    end
end

local function Fill()
    local lang = ns.InfoLang()
    local t = TEXT[lang]
    sub:SetText(showChanges and "Changelog" or t.sub)
    for _, r in ipairs(rows) do r.dot:Hide() r.text:Hide() end
    for _, h in ipairs(heads) do h:Hide() end
    local y, n = -6, 0
    local function Points(points)
        for _, p in ipairs(points) do
            n = n + 1
            local r = Row(n)
            r.dot:Show()
            r.text:Show()
            r.text:SetText(p[1] and ("|cffffd100" .. p[1] .. ":|r " .. p[2]) or p[2])
            r.dot:ClearAllPoints()
            r.dot:SetPoint("TOPLEFT", M, y)
            r.text:ClearAllPoints()
            r.text:SetPoint("TOPLEFT", M + 18, y)
            y = y - math.max(16, r.text:GetStringHeight()) - 11
        end
    end
    if showChanges then
        for i, c in ipairs(ns.Changelog) do
            if i > 5 then break end
            local h = Head(i)
            h:SetText("Version " .. c.version .. "|cff9d9d9d, " .. c[lang].date .. "|r")
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", M, y)
            h:Show()
            y = y - 28
            Points(c[lang].points)
            y = y - 12
        end
    else
        Points(t.points)
    end
    content:SetHeight(-y)
    local v = Version("NexusDB")
    if not v then
        nexus:SetText(t.none)
    else
        nexus:SetText((ns.NexusOld and t.old or t.nexus):format(v))
    end
    if v and not ns.NexusOld then nexus:SetTextColor(0.62, 0.62, 0.62) else nexus:SetTextColor(1, 0.4, 0.4) end
    details.text:SetText(t.details)
    changes.text:SetText(showChanges and t.back or t.changes)
    flags.Update()
    local h = math.min(MAX_H, -y + TOP + BOTTOM)
    win:SetHeight(h)
    sf:SetHeight(h - TOP - BOTTOM)
    Scroll(sf:GetVerticalScroll()) -- a flag was clicked: stay about where you are
end

local function Build()
    local f = CreateFrame("Frame", "FieldkitInfo", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    win = f
    f:Hide()
    f:SetSize(W, 500)
    f:SetPoint("CENTER")
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    Backdrop(f, BG)
    local bar = f:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(26)
    bar:SetColorTexture(0.10, 0.12, 0.15, 1)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    title:SetText("Fieldkit [Forever] " .. (Version(ADDON) or "") .. ": Info")
    local x = CreateFrame("Button", nil, f)
    x:SetSize(22, 22)
    x:SetPoint("TOPRIGHT", -3, -3)
    x.t = x:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    x.t:SetPoint("CENTER")
    x.t:SetText("x")
    x:SetScript("OnEnter", function(self) self.t:SetTextColor(1, 0.4, 0.4) end)
    x:SetScript("OnLeave", function(self) self.t:SetTextColor(1, 1, 1) end)
    x:SetScript("OnClick", function() f:Hide() end)

    local logo = f:CreateTexture(nil, "ARTWORK")
    logo:SetSize(96, 96)
    logo:SetPoint("TOPLEFT", M, -38)
    logo:SetTexture("Interface\\AddOns\\Fieldkit\\Fieldkit_logo")
    local name = Text(f, 34, 0.56, 0.75, 0.35)
    name:SetPoint("TOPLEFT", logo, "TOPRIGHT", 22, -18)
    name:SetText("Fieldkit")
    sub = Text(f, 15, 0.76, 0.80, 0.84)
    sub:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -8)
    flags = ns.FlagButtons(f, 48, 29)
    flags:SetPoint("TOPRIGHT", -M, -42)

    local line = f:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", M, -144)
    line:SetPoint("TOPRIGHT", -M, -144)
    line:SetHeight(1)
    line:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)

    sf = CreateFrame("ScrollFrame", nil, f)
    sf:SetPoint("TOPLEFT", 1, -TOP)
    sf:SetSize(W - 2, 300)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta) Scroll(self:GetVerticalScroll() - delta * 60) end)
    content = CreateFrame("Frame", nil, sf)
    content:SetSize(W - 2, 300)
    sf:SetScrollChild(content)
    track = f:CreateTexture(nil, "ARTWORK")
    track:SetPoint("TOPRIGHT", sf, "TOPRIGHT", -9, 0)
    track:SetPoint("BOTTOMRIGHT", sf, "BOTTOMRIGHT", -9, 0)
    track:SetWidth(4)
    track:SetColorTexture(0.12, 0.15, 0.19, 1)
    thumb = f:CreateTexture(nil, "OVERLAY")
    thumb:SetWidth(4)
    thumb:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.7)

    nexus = Text(f, 12, 0.62, 0.62, 0.62)
    nexus:SetPoint("BOTTOMLEFT", M, 21)
    local function BottomButton(onClick)
        local b = CreateFrame("Button", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
        b:SetSize(120, 26)
        Backdrop(b, { 0.12, 0.15, 0.19, 1 })
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.text:SetPoint("CENTER")
        b:SetScript("OnEnter", function(self)
            if self.SetBackdropBorderColor then self:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 1) end
        end)
        b:SetScript("OnLeave", function(self)
            if self.SetBackdropBorderColor then self:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1) end
        end)
        b:SetScript("OnClick", onClick)
        return b
    end
    details = BottomButton(function()
        f:Hide() -- the long window takes its place
        ns.ShowHelp()
    end)
    details:SetPoint("BOTTOMRIGHT", -M, 14)
    changes = BottomButton(function()
        showChanges = not showChanges
        sf:SetVerticalScroll(0)
        Fill()
    end)
    changes:SetPoint("RIGHT", details, "LEFT", -10, 0)

    f:SetScript("OnShow", function(self)
        Fill()
        self:Raise()
        ns.Cascade(self)
    end)
    tinsert(UISpecialFrames, "FieldkitInfo")
end

ns.Info = {}
-- changelog: true = open on the changelog
function ns.Info.Show(changelog)
    if not win then Build() end
    showChanges = changelog and true or false
    sf:SetVerticalScroll(0)
    if win:IsShown() then Fill() else win:Show() end
    local s = FieldkitDB and FieldkitDB.settings
    if s then s.infoSeen, s.infoVersion = true, ns.Changelog[1].version end
end
function ns.Info.Toggle()
    if win and win:IsShown() then win:Hide() else ns.Info.Show() end
end
-- a flag was clicked in one of the two windows
function ns.Info.Refresh()
    if win and win:IsShown() then Fill() end
end

------------------------------------------------------------
-- After login, once per account: the very first time the info, after every update the changelog.
-- Not in combat, not during the intro of a new character.
------------------------------------------------------------
local ev = CreateFrame("Frame")
local function First()
    local s = FieldkitDB and FieldkitDB.settings
    if not s or s.infoVersion == ns.Changelog[1].version then return end
    if InCombatLockdown() then ev:RegisterEvent("PLAYER_REGEN_ENABLED") return end
    if not UIParent:IsShown() then C_Timer.After(3, First) return end
    ns.Info.Show(s.infoSeen)
end
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event)
    self:UnregisterEvent(event)
    C_Timer.After(event == "PLAYER_LOGIN" and 4 or 1, First)
end)
