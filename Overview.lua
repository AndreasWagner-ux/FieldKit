-- Fieldkit [Forever] - overview (13 Dec 2026, Andreas)
-- Replaces the old Fieldkit window. Page 1: one badge per profession, always two main and three
-- secondary ones (First Aid, Fishing, Cooking); a profession you do not have gets an empty badge
-- ("not learned"). Page 2 (click a badge): what you can learn next for that profession, tidy.
-- Opened by the FieldKit button, the minimap button and /fk.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local OV = {}
ns.Overview = OV

local W, H = 820, 590 -- 15 Dec 2026 (Andreas): both pages as big as the workbench
local GOLD, GREY, GREEN, ORANGE, YELLOW, BLUE = "|cffffd100", "|cff9d9d9d", "|cff40ff40", "|cffff8040", "|cffffff00", "|cff80c0ff"
local SECONDARY = { "firstaid", "fishing", "cooking" }

local function FK() return ns.FK end
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end
local function S()
    FieldkitDB = FieldkitDB or {}
    FieldkitDB.settings = FieldkitDB.settings or {}
    return FieldkitDB.settings
end
local function ProfName(key)
    local p = D.PROFS[key]
    local n = p and p.spell and FK().SpellName(p.spell)
    if n then return n end
    return p and p.names and (DE and p.names[2] or p.names[1]) or key
end
local RANK_NAME = {
    [75] = TX("Apprentice", "Lehrling"), [150] = TX("Journeyman", "Geselle"),
    [225] = TX("Expert", "Experte"), [300] = TX("Artisan", "Fachmann"),
}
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
end
local function QColor(q)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    return 0.4, 0.35, 0.25
end
-- status of a profession: text and colour (cap reached, close to it, recipes to learn, fine)
local function Status(key, pr)
    local rank, max = pr.rank or 0, pr.max or 0
    if max > 0 and max < 300 and rank >= max then
        return ORANGE .. TX("Cap reached: next rank", "Limit erreicht: nächster Rang") .. "|r", 1, 0.5, 0.25
    elseif max > 0 and max < 300 and max - rank <= 10 then
        return YELLOW .. TX("Close to the cap", "Limit fast erreicht") .. "|r", 1, 0.85, 0.1
    end
    local n = FK().OvStats(key).learn or 0
    if n > 0 then
        return GREEN .. (n == 1 and TX("1 recipe to learn", "1 Rezept lernbar")
            or TX("%d recipes to learn", "%d Rezepte lernbar"):format(n)) .. "|r", 0.25, 1, 0.25
    end
    return GREY .. TX("All fine", "Alles in Ordnung") .. "|r", 0.25, 0.75, 0.25
end

------------------------------------------------------------
-- window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitOverview", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
    S().ovPos = { p, rp, x, y }
end)
f:Hide()
tinsert(UISpecialFrames, "FieldkitOverview")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)
-- 23 Dec 2026 (Andreas): a main window takes its children with it, also without a profession window
close:HookScript("OnClick", function()
    if ns.CloseProfWindow then ns.CloseProfWindow() end
    if ns.CloseWindows then ns.CloseWindows() end
end)
if ns.HelpButton then ns.HelpButton(f, "overview"):SetPoint("RIGHT", close, "LEFT", -2, 0) end

local state = { page = 1, key = nil, offset = 0, more = {}, tabs = {} } -- tabs[profession]: "places" or "learn"; more[profession]: vendors, drops, quests unfolded
local Refresh -- set below

local function Tip(w, head, text)
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(type(head) == "function" and head(self) or head, 1, 1, 1)
        local t = type(text) == "function" and text(self) or text
        if t then GameTooltip:AddLine(t, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end
local function Button(parent, text, w)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 100, 22)
    b:SetText(text)
    return b
end
local function Bar(parent)
    local bg = parent:CreateTexture(nil, "ARTWORK")
    bg:SetHeight(6)
    bg:SetColorTexture(0.16, 0.14, 0.11, 1)
    local fill = parent:CreateTexture(nil, "OVERLAY")
    fill:SetPoint("TOPLEFT", bg, "TOPLEFT"); fill:SetHeight(6)
    return bg, fill
end
local function SetBar(bg, fill, frac, r, g, b, width)
    fill:SetColorTexture(r, g, b, 0.9)
    fill:SetWidth(math.max(1, width * math.max(0, math.min(1, frac))))
end

------------------------------------------------------------
-- page 1: badges
------------------------------------------------------------
local page1 = CreateFrame("Frame", nil, f)
page1:SetAllPoints()
local function Label(text, y)
    local l = page1:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    l:SetPoint("TOPLEFT", 24, y)
    l:SetText(text)
    return l
end
Label(TX("Main professions", "Hauptberufe"), -46)
Label(TX("Secondary professions", "Nebenberufe"), -302)
local hint1 = page1:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint1:SetPoint("BOTTOM", 0, 20)
hint1:SetText(TX("Click a profession: what you can learn next.", "Klick auf einen Beruf: was du als Nächstes lernen kannst."))

-- page 2 of this profession. The profession window may close and open again while it switches,
-- and the overview with it: for a moment it comes back on this page.
function OV.Choose(key)
    state.page, state.key, state.offset = 2, key, 0
    state.back = GetTime() + 2
    Refresh()
end

-- another profession was chosen in Blizzard's window
function OV.Follow(key)
    local c = FK().Char()
    if f:IsShown() and state.page == 2 and state.key ~= key and c and c.profs and c.profs[key] then
        state.key, state.offset = key, 0
        Refresh()
    end
end

local BADGE_H = 222 -- 15 Dec 2026: the two rows fill the window
local function MakeBadge(w)
    local b = CreateFrame("Button", nil, page1, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(w, BADGE_H)
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(60, 60); b.icon:SetPoint("TOP", 0, -16)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.name = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    b.name:SetPoint("TOP", b.icon, "BOTTOM", 0, -9)
    b.name:SetWidth(w - 16); b.name:SetWordWrap(false)
    b.rank = b:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    b.rank:SetPoint("TOP", b.name, "BOTTOM", 0, -5)
    b.rank:SetWidth(w - 16); b.rank:SetWordWrap(false)
    b.barBg, b.bar = Bar(b)
    b.barBg:SetPoint("TOPLEFT", 20, -134); b.barBg:SetPoint("TOPRIGHT", -20, -134)
    b.status = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.status:SetPoint("TOP", 0, -150)
    b.status:SetWidth(w - 16); b.status:SetWordWrap(false)
    b.trainer = Button(b, TX("Trainer Arrow", "Richtungspfeil"), 110)
    b.trainer:SetHeight(24)
    b.trainer:SetPoint("BOTTOM", 0, 16)
    b.trainer:SetScript("OnClick", function(self)
        -- 14 Dec 2026: cap reached, the trainer of the next rank
        if self.way then
            FK().SetWaypoint(self.way)
            FK().Print(TX("Arrow to %s.", "Richtungspfeil zu %s."):format(self.way.name or "?"))
            return
        end
        local key = self:GetParent().emptyKey
        if key and ns.Sources and ns.Sources.TrainerCommand then ns.Sources.TrainerCommand(ProfName(key)) end
    end)
    b.trainer:SetScript("OnEnter", function(self)
        local w = self.way
        if not w then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.nextRank and TX("Trainer for the next rank", "Lehrer für den nächsten Rang")
            or TX("Nearest trainer with recipes for you", "Nächster Lehrer mit Rezepten für dich"), 1, 1, 1)
        local zone = ""
        if C_Map and C_Map.GetMapInfo then
            local ok, info = pcall(C_Map.GetMapInfo, w.map)
            if ok and info and info.name then zone = info.name end
        end
        GameTooltip:AddDoubleLine(w.name or "?", zone, 1, 0.82, 0, 0.8, 0.8, 0.8)
        if self.dist and self.dist ~= "" then GameTooltip:AddDoubleLine(TX("Distance", "Entfernung"), self.dist, 0.8, 0.8, 0.8, 1, 1, 1) end
        GameTooltip:AddLine(TX("Click: set the arrow.", "Klick: Richtungspfeil setzen."), 0.5, 0.75, 1, true)
        GameTooltip:Show()
    end)
    b.trainer:SetScript("OnLeave", GameTooltip_Hide)
    -- 25 Dec 2026 (Andreas): the training of the profession right from its badge
    b.train = Button(b, TX("Training", "Ausbildung"), 106)
    b.train:SetHeight(24)
    b.train:Hide()
    b.train:SetScript("OnClick", function(self)
        local key = self:GetParent().key
        if key and ns.Training then ns.Training.Toggle(key) end
    end)
    b.train:SetScript("OnEnter", function(self)
        local key = self:GetParent().key
        if not key then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(TX("Training", "Ausbildung"), 1, 1, 1)
        GameTooltip:AddLine(TX("Step by step up to a goal: what to make, what to learn where, and one shopping list.",
            "Schritt für Schritt bis zu einem Ziel: was herstellen, was wo lernen, und eine Einkaufsliste."), 1, 0.82, 0, true)
        GameTooltip:Show()
        -- the profession window switches with it, as with the badge itself
        if ns.ProfSwitch and ns.Training then ns.ProfSwitch.Cover(self, f, key, ns.Training.Open, TX("Training", "Ausbildung")) end
    end)
    b.train:SetScript("OnLeave", GameTooltip_Hide)
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    b:GetHighlightTexture():SetAlpha(0.25)
    b:SetScript("OnClick", function(self) if self.key then OV.Choose(self.key) end end)
    -- 20 Dec 2026 (Andreas): the profession window switches with it (Workbench.lua, ProfSwitch).
    -- The strip with the buttons (trainer, training) is not part of the badge.
    b:SetScript("OnEnter", function(self)
        local low = self.low or 0
        self:SetHitRectInsets(0, 0, 0, low)
        if ns.ProfSwitch then ns.ProfSwitch.Cover(self, f, self.key, OV.Choose, nil, low) end
    end)
    b.w = w
    return b
end

local MAIN_W = math.floor((W - 44 - 12) / 2)
local SEC_W = math.floor((W - 44 - 24) / 3)
local mainBadges, secBadges = {}, {}
for i = 1, 2 do
    local b = MakeBadge(MAIN_W)
    b:SetPoint("TOPLEFT", 22 + (i - 1) * (MAIN_W + 12), -64)
    mainBadges[i] = b
end
for i = 1, 3 do
    local b = MakeBadge(SEC_W)
    b:SetPoint("TOPLEFT", 22 + (i - 1) * (SEC_W + 12), -320)
    secBadges[i] = b
end

-- nearest trainer of my faction who still teaches recipes above my skill (known ones first)
local function CurrentTrainer(key, rank)
    local TD = ns.TrainerData
    local data = TD and TD.profs and TD.profs[key]
    if not (data and ns.Src and ns.Src.PickTrainers) then return nil end
    local fac = FK().Faction and FK().Faction()
    -- only trainers who teach your current rank (RankData.lua), if ForeverDB knows them
    local rankName
    for _, rk in ipairs(data.ranks or {}) do
        if rk[2] == (FK().Char().profs[key].max or 0) then rankName = rk[1]; break end
    end
    local teach
    local rt = rankName and ns.RankTrainers and ns.RankTrainers[key] and ns.RankTrainers[key][rankName]
    if rt and #rt > 0 then
        teach = {}
        for _, id in ipairs(rt) do teach[id] = true end
    end
    local function Gather(only)
        local ids, unknown = {}, {}
        for _, t in ipairs(data.trainers or {}) do
            local info = TD.trainers[t[1]]
            if info and (not fac or info[5] == fac or info[5] == "B") and (not only or only[t[1]]) then
                local id = info[6] and t[1] or -t[1]
                if t[2] and t[2] > rank then ids[#ids + 1] = id
                elseif not t[2] or t[2] == 0 then unknown[#unknown + 1] = id end
            end
        end
        if #ids == 0 then ids = unknown end
        return ids
    end
    local ids = Gather(teach)
    if #ids == 0 and teach then ids = Gather(nil) end
    if #ids == 0 then return nil end
    local ok, pick = pcall(ns.Src.PickTrainers, ids, 1, key, rank)
    local p = ok and pick and pick[1]
    if not (p and p.way) then return nil end
    p.way.prof = ProfName(key)
    p.way.icon = FK().ProfIcon(key)
    return p.way
end

local function FillBadge(b, key)
    local pr = FK().Char().profs[key]
    local rank, max = pr.rank or 0, pr.max or 0
    b.key, b.emptyKey = key, nil
    b:SetBackdropColor(0.11, 0.09, 0.07, 0.95)
    b:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
    b.icon:SetTexture(FK().ProfIcon(key) or "Interface\\Icons\\INV_Misc_QuestionMark")
    b.icon:SetDesaturated(false); b.icon:SetAlpha(1)
    b.name:SetText(ProfName(key))
    b.rank:SetText((RANK_NAME[max] and (RANK_NAME[max] .. "  ") or "") .. rank .. " / " .. max)
    local text, r, g, bl = Status(key, pr)
    b.barBg:Show(); b.bar:Show()
    SetBar(b.barBg, b.bar, max > 0 and rank / max or 0, r, g, bl, b.w - 40)
    b.status:SetText(text)
    b.trainer:Hide()
    b.trainer.way, b.trainer.dist = nil, nil
    -- with a training: both buttons side by side, on the narrow badges one above the other,
    -- else the trainer in the middle
    local trains = ns.Training ~= nil and ns.Training.Has(key)
    local narrow = b.w < 300
    b.train:SetShown(trains)
    b.trainer:ClearAllPoints()
    if trains and not narrow then b.trainer:SetPoint("BOTTOMLEFT", 12, 16)
    else b.trainer:SetPoint("BOTTOM", 0, trains and 9 or 16) end
    b.trainer:SetHeight(trains and narrow and 22 or 24)
    -- 14 Dec 2026 (Andreas): always the trainer that fits now: cap reached or close = the
    -- nearest trainer of the next rank, else the nearest one who still teaches recipes above
    -- your skill
    do
        local way, isNext
        if max > 0 and max < 300 and max - rank <= 10 then
            for _, l in ipairs(FK().RankInfo(key) or {}) do
                if type(l) == "table" and l.way then way, isNext = l.way, true; break end
            end
        end
        if not way then way = CurrentTrainer(key, rank) end
        if way then
            local d = ns.Src and ns.Src.WayScore and ns.Src.WayScore(way)
            local dt = (d and ns.Vendors and ns.Vendors.DistText) and ns.Vendors.DistText(d) or ""
            b.trainer.way, b.trainer.dist, b.trainer.nextRank = way, dt, isNext
            b.trainer:SetWidth(trains and not narrow and b.w - 24 - 106 - 6 or math.min(b.w - 24, 280))
            b.trainer:SetText((way.name or "?") .. (dt ~= "" and ("  |cffd0d0d0" .. dt .. "|r") or ""))
            b.trainer:Show()
        end
    end
    b.train:ClearAllPoints()
    local both = b.trainer:IsShown()
    if both and narrow then b.train:SetPoint("BOTTOM", 0, 33)
    elseif both then b.train:SetPoint("BOTTOMRIGHT", -12, 16)
    else b.train:SetPoint("BOTTOM", 0, 16) end
    b.train:SetSize(narrow and b.w - 24 or 106, narrow and 22 or 24)
    b.low = (both and trains and narrow) and 58 or (both or trains) and 46 or 0
    b:Show()
end
-- not learned: grey badge with a hint ("1. main profession not learned", "Fishing not learned")
local function EmptyBadge(b, text, key)
    b.key, b.emptyKey = nil, key
    b:SetBackdropColor(0.06, 0.05, 0.04, 0.9)
    b:SetBackdropBorderColor(0.3, 0.27, 0.2, 0.8)
    b.icon:SetTexture(key and FK().ProfIcon(key) or "Interface\\Icons\\INV_Misc_QuestionMark")
    b.icon:SetDesaturated(true); b.icon:SetAlpha(0.45)
    b.name:SetText(GREY .. (key and ProfName(key) or TX("Main profession", "Hauptberuf")) .. "|r")
    b.rank:SetText(GREY .. text .. "|r")
    b.barBg:Hide(); b.bar:Hide()
    b.status:SetText("")
    -- a secondary one can be learned anywhere: Arrow to its trainer
    b.trainer.way, b.trainer.dist = nil, nil
    b.train:Hide()
    b.trainer:ClearAllPoints()
    b.trainer:SetPoint("BOTTOM", 0, 16)
    b.trainer:SetHeight(24)
    b.low = key and 46 or 0
    b.trainer:SetWidth(140)
    b.trainer:SetText(TX("Trainer Arrow", "Richtungspfeil"))
    b.trainer:SetShown(key ~= nil)
    b:Show()
end

------------------------------------------------------------
-- page 2: what to learn next
------------------------------------------------------------
local page2 = CreateFrame("Frame", nil, f)
page2:SetAllPoints()
page2:Hide()
local back = Button(page2, TX("< Overview", "< Übersicht"), 110)
back:SetPoint("TOPLEFT", 18, -14)
back:SetScript("OnClick", function() state.page, state.offset = 1, 0; Refresh() end)

local hIcon = page2:CreateTexture(nil, "ARTWORK")
hIcon:SetSize(40, 40); hIcon:SetPoint("TOPLEFT", 22, -46)
hIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
local hName = page2:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
hName:SetPoint("TOPLEFT", hIcon, "TOPRIGHT", 10, 0)
local hRank = page2:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hRank:SetPoint("TOPLEFT", hName, "BOTTOMLEFT", 0, -3)
local hBarBg, hBar = Bar(page2)
hBarBg:SetPoint("TOPLEFT", hIcon, "BOTTOMRIGHT", 10, 8); hBarBg:SetPoint("RIGHT", -22, 0)

-- next rank
local rankBox = CreateFrame("Frame", nil, page2, BackdropTemplateMixin and "BackdropTemplate" or nil)
rankBox:SetPoint("TOPLEFT", 22, -96); rankBox:SetPoint("TOPRIGHT", -22, -96); rankBox:SetHeight(40)
rankBox:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
rankBox:SetBackdropColor(0.1, 0.08, 0.05, 0.9)
rankBox:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
local rank1 = rankBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
rank1:SetPoint("TOPLEFT", 10, -7); rank1:SetPoint("RIGHT", -126, 0); rank1:SetJustifyH("LEFT"); rank1:SetWordWrap(false)
local rank2 = rankBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
rank2:SetPoint("TOPLEFT", rank1, "BOTTOMLEFT", 0, -3); rank2:SetPoint("RIGHT", -126, 0); rank2:SetJustifyH("LEFT"); rank2:SetWordWrap(false)
local rankArrow = Button(rankBox, TX("Trainer Arrow", "Richtungspfeil"), 112)
rankArrow:SetHeight(20)
rankArrow:SetPoint("RIGHT", -8, 0)
Tip(rankArrow, TX("Trainer Arrow", "Richtungspfeil"), TX("Arrow to the nearest trainer of this profession.", "Richtungspfeil zum nächsten Lehrer dieses Berufs."))

-- the list
local LIST_TOP = -144
local LROW = 26
local LIST_H = H + LIST_TOP - 50
local NROWS = math.floor(LIST_H / LROW)
local listFrame = CreateFrame("Frame", nil, page2)
listFrame:SetPoint("TOPLEFT", 22, LIST_TOP)
listFrame:SetSize(W - 56, LIST_H)
listFrame:EnableMouseWheel(true)
local slider = CreateFrame("Slider", nil, page2)
slider:SetOrientation("VERTICAL")
slider:SetPoint("TOPLEFT", listFrame, "TOPRIGHT", 4, 0)
slider:SetPoint("BOTTOMLEFT", listFrame, "BOTTOMRIGHT", 4, 0)
slider:SetWidth(8)
local track = slider:CreateTexture(nil, "BACKGROUND")
track:SetAllPoints(); track:SetColorTexture(0, 0, 0, 0.5)
slider:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
slider:GetThumbTexture():SetSize(8, 30)
slider:GetThumbTexture():SetVertexColor(1, 0.82, 0, 0.6)
slider:SetMinMaxValues(0, 0)
slider:SetValueStep(1)
slider:SetObeyStepOnDrag(true)

local items = {}
local rows = {}
local FillRows -- set below
slider:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v + 0.5)
    if v ~= state.offset then state.offset = v; FillRows() end
end)
listFrame:SetScript("OnMouseWheel", function(_, delta)
    local _, mx = slider:GetMinMaxValues()
    slider:SetValue(math.max(0, math.min(mx, state.offset - delta * 3)))
end)

-- tooltip lines of the old Learn tab: { left =, right = } or { text, r, g, b, wrap }
local function AddTipLines(list)
    for _, l in ipairs(list or {}) do
        if l.left then
            GameTooltip:AddDoubleLine(l.left, l.right or "", 1, 0.82, 0, 1, 1, 1)
        elseif type(l[1]) == "string" then
            GameTooltip:AddLine(l[1], l[2] or 1, l[3] or 1, l[4] or 1, l[5] and true or false)
        end
    end
end

for i = 1, NROWS do
    local row = CreateFrame("Button", nil, listFrame)
    row:SetSize(W - 56, LROW)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * LROW)
    row.hl = row:CreateTexture(nil, "HIGHLIGHT")
    row.hl:SetAllPoints(); row.hl:SetColorTexture(1, 0.82, 0, 0.08)
    row.line = row:CreateTexture(nil, "BACKGROUND")
    row.line:SetPoint("BOTTOMLEFT"); row.line:SetPoint("BOTTOMRIGHT"); row.line:SetHeight(1)
    row.line:SetColorTexture(1, 1, 1, 0.05)
    row.border = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    row.border:SetSize(24, 24); row.border:SetPoint("LEFT", 4, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(22, 22); row.icon:SetPoint("CENTER", row.border)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 36, 0); row.name:SetWidth(W - 56 - 36 - 360)
    row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)
    row.head = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.head:SetPoint("LEFT", 2, -2); row.head:SetPoint("RIGHT", -4, 0); row.head:SetJustifyH("LEFT")
    row.chip = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.chip:SetPoint("RIGHT", -50, 0); row.chip:SetWidth(300); row.chip:SetJustifyH("RIGHT"); row.chip:SetWordWrap(false)
    row.skill = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.skill:SetPoint("RIGHT", -6, 0); row.skill:SetWidth(40); row.skill:SetJustifyH("RIGHT")
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        local it = self.it
        if not it then return end
        if it.fold then
            state.more[state.key] = not state.more[state.key]
            Refresh()
            return
        end
        local e = it.e
        if not e then return end
        if IsModifiedClick and IsModifiedClick("CHATLINK") and e.link and ChatEdit_InsertLink then
            local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
            local _, link = GII(e.link)
            if link then ChatEdit_InsertLink(link) end
            return
        end
        if button == "RightButton" then
            if FK().ClearWaypoint then FK().ClearWaypoint() end
            return
        end
        if e.way then
            FK().SetWaypoint(e.way)
            FK().Print(TX("Arrow to %s.", "Richtungspfeil zu %s."):format(e.way.name or "?"))
        end
    end)
    row:SetScript("OnEnter", function(self)
        local e = self.it and self.it.e
        if not e then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if e.link then
            pcall(GameTooltip.SetHyperlink, GameTooltip, e.link)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("|cff8fbf5aFieldkit|r")
        else
            GameTooltip:SetText(e.name or "", 1, 1, 1)
            GameTooltip:AddLine("|cff8fbf5aFieldkit|r")
        end
        AddTipLines(e.rate and e.rate.lines)
        for _, chip in ipairs(e.chips or {}) do
            GameTooltip:AddLine(" ")
            AddTipLines(chip.lines)
        end
        if e.way then
            GameTooltip:AddLine(TX("Click: Arrow. Right-click: remove the Arrow.", "Klick: Richtungspfeil. Rechtsklick: Richtungspfeil entfernen."), 0.5, 0.75, 1, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    rows[i] = row
end

FillRows = function()
    local mx = math.max(0, #items - NROWS)
    slider:SetMinMaxValues(0, mx)
    if state.offset > mx then state.offset = mx end
    slider:SetShown(mx > 0)
    for i, row in ipairs(rows) do
        local it = items[state.offset + i]
        row.it = it
        if not it then
            row:Hide()
        elseif it.head then
            row.head:SetText(it.head)
            row.head:Show()
            row.border:Hide(); row.icon:Hide(); row.name:Hide(); row.chip:Hide(); row.skill:Hide()
            row.line:Hide()
            row:Show()
        else
            row.head:Hide()
            local e = it.e
            local id = e.link and tonumber(e.link:match("item:(%d+)"))
            row.icon:SetTexture(ItemIcon(id) or FK().ProfIcon(state.key) or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.border:SetColorTexture(QColor(Quality(id)))
            row.icon:Show(); row.border:Show()
            -- the old list indents with spaces; the "+" mark (good for you) stays
            row.name:SetText(((e.text or e.name or ""):gsub("^%s+", "")))
            row.name:Show()
            local chip = e.chips and e.chips[1]
            row.chip:SetText(chip and (chip.who or chip.label) or "")
            row.chip:Show()
            row.skill:SetText("|cff" .. (e.countColor or "ffffff") .. tostring(e.count or "") .. "|r")
            row.skill:Show()
            row.line:Show()
            row:Show()
        end
    end
end

-- bottom buttons
local benchBtn = Button(page2, TX("Workbench", "Werkbank"), 110)
benchBtn:SetPoint("BOTTOMRIGHT", -22, 16)
-- 24 Dec 2026 (Andreas): the whole way of the profession (Training.lua)
local trainBtn = Button(page2, TX("Training", "Ausbildung"), 110)
trainBtn:SetPoint("RIGHT", benchBtn, "LEFT", -6, 0)
trainBtn:SetScript("OnClick", function() if ns.Training then ns.Training.Toggle(state.key) end end)
benchBtn:SetScript("OnClick", function()
    if not (state.key and ns.Workbench) then return end
    -- 15 Dec 2026: the overview stays open, the workbench lies below its title bar
    ns.Workbench.OpenFor(state.key)
end)
local ARROW_FIELD = { herbalism = "herbArrow", mining = "oreArrow" }
local gatherBtn = Button(page2, "", DE and 210 or 130)
gatherBtn:SetPoint("RIGHT", benchBtn, "LEFT", -6, 0)
gatherBtn:SetScript("OnClick", function()
    local field = ARROW_FIELD[state.key]
    local ch = FK().Char()
    if field and ns.Arrow and ns.Arrow.HerbMode then
        ns.Arrow.HerbMode(not (ch[field] == true), field)
        Refresh()
    end
end)
local hint2 = page2:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint2:SetPoint("BOTTOMLEFT", 24, 22)
hint2:SetText(TX("Number = skill to learn it. Click: Arrow.", "Zahl = Skill zum Lernen. Klick: Richtungspfeil."))

-- 25 Dec 2026 (Andreas): gathering professions have little to learn, their page says where to find
-- everything (Places.lua). Two buttons at the top switch between that and the list of recipes.
local tabs = {}
for i, t in ipairs({ { "places", TX("Where do I find it?", "Wo finde ich was?"), 160 }, { "learn", TX("Learn", "Lernen"), 100 } }) do
    local b = Button(page2, t[2], t[3])
    if i == 1 then b:SetPoint("LEFT", back, "RIGHT", 12, 0) else b:SetPoint("LEFT", tabs[i - 1], "RIGHT", 4, 0) end
    b:SetScript("OnClick", function() state.tabs[state.key], state.offset = t[1], 0; Refresh() end)
    b.tab = t[1]
    tabs[i] = b
end

-- what can be learned next in one profession, sorted into tidy sections
local function BuildItems(key, pr)
    local list, count, more = FK().LearnFor(key, state.more[key])
    local rank, max = pr.rank or 0, pr.max or 0
    local now, soon, later = {}, {}, {}
    for _, e in ipairs(list) do
        local to = e.sortSkill <= rank and now or e.sortSkill <= max and soon or later
        to[#to + 1] = e
    end
    local out = {}
    local function add(head, list)
        if #list == 0 then return end
        out[#out + 1] = { head = head }
        for _, e in ipairs(list) do out[#out + 1] = { e = e } end
    end
    add(GREEN .. TX("Learn now", "Jetzt lernbar") .. "|r", now)
    -- 13 Dec 2026 (Andreas): the exact number of skill points until the next recipe, not the look-ahead
    local first
    for _, e in ipairs(soon) do if not first or e.sortSkill < first then first = e.sortSkill end end
    local need = first and math.max(1, first - rank) or 0
    add(YELLOW .. (need == 1 and TX("Soon learnable (the next one in 1 skill point)", "Bald lernbar (das nächste in 1 Skillpunkt)")
        or TX("Soon learnable (the next one in %d skill points)", "Bald lernbar (das nächste in %d Skillpunkten)"):format(need)) .. "|r", soon)
    add(ORANGE .. TX("After the next rank", "Nach dem nächsten Rang") .. "|r", later)
    if count > 0 then
        out[#out + 1] = { head = BLUE .. (more and "- " or "+ ") .. TX("More from vendors, drops and quests", "Weitere von Händlern, Drops und Quests")
            .. " (" .. count .. ")|r", fold = true }
        for _, e in ipairs(more or {}) do out[#out + 1] = { e = e } end
    end
    if #out == 0 then
        out[1] = { head = GREY .. TX("Nothing new in the next %d skill points.", "Nichts Neues in den nächsten %d Punkten."):format(FK().Soon()) .. "|r" }
    end
    return out
end

------------------------------------------------------------
-- build
------------------------------------------------------------
local function ShowPage1()
    local ch = FK().Char()
    page2:Hide(); page1:Show()
    title:SetText(TX("Fieldkit: Overview", "Fieldkit: Übersicht"))
    local main = {}
    for _, key in ipairs(D.ORDER) do
        if ch.profs[key] and not (D.PROFS[key] and D.PROFS[key].secondary) then main[#main + 1] = key end
    end
    for i, b in ipairs(mainBadges) do
        if main[i] then FillBadge(b, main[i])
        else EmptyBadge(b, i == 1 and TX("1st main profession not learned", "1. Hauptberuf nicht gelernt")
            or TX("2nd main profession not learned", "2. Hauptberuf nicht gelernt")) end
    end
    for i, key in ipairs(SECONDARY) do
        if ch.profs[key] then FillBadge(secBadges[i], key)
        else EmptyBadge(secBadges[i], TX("not learned", "nicht gelernt"), key) end
    end
end

local function ShowPage2()
    local ch = FK().Char()
    local key = state.key
    local pr = key and ch.profs[key]
    if not pr then state.page = 1; return ShowPage1() end
    page1:Hide(); page2:Show()
    title:SetText("")
    local rank, max = pr.rank or 0, pr.max or 0
    hIcon:SetTexture(FK().ProfIcon(key) or "Interface\\Icons\\INV_Misc_QuestionMark")
    hName:SetText(ProfName(key))
    hRank:SetText((RANK_NAME[max] and (RANK_NAME[max] .. "  ") or "") .. rank .. " / " .. max)
    local _, r, g, b = Status(key, pr)
    SetBar(hBarBg, hBar, max > 0 and rank / max or 0, r, g, b, W - 72 - 22)

    -- next rank: the first two text lines of the old tab, the first trainer for the Arrow
    local info = FK().RankInfo(key)
    local texts, way = {}, nil
    for _, l in ipairs(info) do
        if type(l) == "string" then texts[#texts + 1] = l:gsub("^%s+", "")
        elseif type(l) == "table" and l.way and not way then way = l.way end
    end
    if #texts > 0 then
        rank1:SetText(texts[1]); rank2:SetText(texts[2] or "")
    elseif max >= 300 then
        rank1:SetText(GREEN .. TX("Highest rank reached", "Höchster Rang erreicht") .. "|r"); rank2:SetText("")
    else
        rank1:SetText(GREY .. TX("Rank: ", "Rang: ") .. (RANK_NAME[max] or "?") .. "|r"); rank2:SetText("")
    end
    rankArrow:SetScript("OnClick", function()
        if way then
            FK().SetWaypoint(way)
            FK().Print(TX("Arrow to %s.", "Richtungspfeil zu %s."):format(way.name or "?"))
        elseif ns.Sources and ns.Sources.TrainerCommand then
            ns.Sources.TrainerCommand(ProfName(key))
        end
    end)

    local places = ns.Places ~= nil and ns.Places.Has(key)
    -- gathering professions start with the places, the others (Cooking, Tailoring, First Aid) with the recipes
    local now = state.tabs[key] or ((key == "skinning" or key == "herbalism" or key == "mining" or key == "fishing") and "places" or "learn")
    for _, b in ipairs(tabs) do
        b:SetShown(places)
        if b.tab == now then b:LockHighlight() else b:UnlockHighlight() end
    end
    places = places and now == "places"
    listFrame:SetShown(not places)
    hint2:SetShown(not places)
    items = BuildItems(key, pr)
    FillRows()
    if places then slider:Hide() end
    if ns.Places then ns.Places.Show(places and key or nil, page2, listFrame) end

    local rec = ch.recipes[key]
    benchBtn:SetShown(rec and rec.list and #rec.list > 0 and ns.Workbench ~= nil)
    trainBtn:SetShown(ns.Training ~= nil and ns.Training.Has(key))
    local field = ARROW_FIELD[key]
    if field and ns.Arrow and ns.Arrow.HerbMode then
        local on = ch[field] == true
        gatherBtn:SetText(key == "mining" and (on and TX("Ore Arrow off", "Erz-Richtungspfeil aus") or TX("Ore Arrow on", "Erz-Richtungspfeil an"))
            or (on and TX("Herb Arrow off", "Kräuter-Richtungspfeil aus") or TX("Herb Arrow on", "Kräuter-Richtungspfeil an")))
        gatherBtn:ClearAllPoints()
        if benchBtn:IsShown() then gatherBtn:SetPoint("RIGHT", benchBtn, "LEFT", -6, 0)
        else gatherBtn:SetPoint("BOTTOMRIGHT", -22, 16) end
        gatherBtn:Show()
    else
        gatherBtn:Hide()
    end
end

Refresh = function()
    if not f:IsShown() then return end
    if not FK().Char() then return end
    if state.page == 2 then ShowPage2() else ShowPage1() end
end
OV.Refresh = function() Refresh() end

local soon
local function Soon()
    if soon or not f:IsShown() then return end
    soon = true
    C_Timer.After(0.4, function() soon = nil; Refresh() end)
end
local ev = CreateFrame("Frame")
for _, e in ipairs({ "SKILL_LINES_CHANGED", "TRAINER_CLOSED", "NEW_RECIPE_LEARNED", "PLAYER_LEVEL_UP" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", Soon)

local function Place(host)
    -- 15 Dec 2026: over another Fieldkit window: below its title bar (Help.lua)
    if not host and ns.Cascade and ns.Cascade(f) then f.docked = false; return end
    f.fkUndo, f.fkBase = nil, nil
    f:ClearAllPoints()
    host = host or (_G.ProfessionsFrame and ProfessionsFrame:IsShown() and ProfessionsFrame)
    if host and host:IsShown() then
        f.docked = true
        local ok, dx = pcall(FK().DockX, host)
        f:SetPoint("TOPLEFT", host, "TOPRIGHT", ok and dx or 0, 0)
    else
        f.docked = false
        local pos = S().ovPos
        if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else f:SetPoint("CENTER") end
    end
end

f:SetScript("OnShow", function()
    f:Raise()
    -- always start on the badges
    state.page, state.offset = (state.back and GetTime() < state.back) and 2 or 1, 0
    state.back = nil
    Refresh()
end)
f:HookScript("OnHide", function() if ns.ProfSwitch then ns.ProfSwitch.Uncover() end end)

function OV.Toggle()
    if f:IsShown() then f:Hide(); ns.CloseWindows(); return end
    Place()
    f:Show()
end
-- 15 Dec 2026 (Andreas): from the Fieldkit icon in every other window: always page 1, on top
function OV.Home()
    if f:IsShown() then f:Hide() end
    state.back = nil
    Place()
    f:Show()
end
-- the badges again, without moving a window that is open
function OV.First()
    state.back = nil
    if not f:IsShown() then return OV.Home() end
    state.page, state.offset = 1, 0
    if not (ns.OtherWindowOpen and ns.OtherWindowOpen(f)) then f:Raise() end
    Refresh()
end
-- with the profession window (auto open): docked beside it
function OV.ShowDocked(host)
    -- 13 Dec 2026 (Andreas): while the workbench is open (e.g. "Open recipe" switched the
    -- profession window), the overview must not open or come up over it
    if ns.Workbench and ns.Workbench.IsShown and ns.Workbench.IsShown() then
        if f:IsShown() then Refresh() end
        return
    end
    -- other Fieldkit windows lie on it: it stays where it is
    if f:IsShown() and ns.OtherWindowOpen and ns.OtherWindowOpen(f) then Refresh(); return end
    Place(host)
    if f:IsShown() then Refresh() else f:Show() end
end
function OV.HideDocked()
    if f.docked then f:Hide() end
end
function OV.IsShown() return f:IsShown() end
-- straight to page 2 of one profession
function OV.OpenProf(key)
    if not f:IsShown() then Place(); f:Show() end
    state.page, state.key, state.offset = 2, key, 0
    Refresh()
end
