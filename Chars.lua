-- Fieldkit [Forever] - my characters (11 Dec 2026, Andreas)
-- One window with every character Fieldkit has seen on this account: class, level, each
-- profession with its skill, and the learned recipes to look up. A search shows who knows a
-- recipe. Item tooltips say which character makes the item, and the recipe list says which
-- character already knows a recipe this one does not.
-- 11 Dec 2026 (Andreas): other characters can be hidden (eye on hover or right-click menu) and
-- forgotten (deleted characters). Hidden = not in this window and no "Für" block in the
-- gathering list; tooltips still count them. Hidden ones wait at the bottom ("3 ausgeblendet").
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local CH = {}
ns.Chars = CH

local ROW_H = 18
-- 11 Dec 2026 (Andreas): the same size as the Fieldkit window
local W, H = 470, 600
local GOLD, GREY = "|cffffd100", "|cff9d9d9d"
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end
local function FK() return ns.FK end

local function Chars() return (FieldkitDB and FieldkitDB.chars) or {} end
local function MyKey()
    return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
end
local function ShortName(k) return (k:match("^(.-)%-") or k) end

------------------------------------------------------------
-- Who knows what (rebuilt when asked, at most every few seconds)
------------------------------------------------------------
local bySpell, byItem, builtAt = {}, {}, 0
local function Build()
    if GetTime() - builtAt < 3 then return end
    builtAt = GetTime()
    wipe(bySpell); wipe(byItem)
    for ck, c in pairs(Chars()) do
        local name = ShortName(ck)
        for key, rec in pairs(c.recipes or {}) do
            for _, r in ipairs(rec.list or {}) do
                if r.recipeID then
                    bySpell[r.recipeID] = bySpell[r.recipeID] or {}
                    bySpell[r.recipeID][ck] = name
                end
                local id = type(r.link) == "string" and tonumber(r.link:match("item:(%d+)"))
                if id then
                    byItem[id] = byItem[id] or {}
                    byItem[id][ck] = name
                end
            end
        end
    end
end

-- "Thalandor", "Thalandor und Zwergpudel", "Edmund, Thalandor und Zwergpudel"; returns the
-- text and how many names it holds (for "kann" or "können")
local function Names(set, skipMe)
    if not set then return nil end
    local me, out = MyKey(), {}
    for ck, name in pairs(set) do
        if not (skipMe and ck == me) then out[#out + 1] = name end
    end
    table.sort(out)
    if #out == 0 then return nil end
    if #out == 1 then return out[1], 1 end
    local last = table.remove(out)
    return table.concat(out, ", ") .. TX(" and ", " und ") .. last, #out + 1
end

-- other characters who know this recipe ("Kennt: Zwergpudel")
function CH.WhoKnows(spell)
    Build()
    return Names(bySpell[spell], true)
end
-- characters who make this item
function CH.WhoMakes(itemID)
    Build()
    return Names(byItem[itemID], false)
end
-- characters who can gather this item with their skill (herbs, ore, leather, fish)
function CH.WhoGathers(itemID)
    local g = ns.GATHER and ns.GATHER[itemID]
    if not g then return nil end
    local set = {}
    for ck, c in pairs(Chars()) do
        local pr = c.profs and c.profs[g[1]]
        if pr and (pr.rank or 0) >= (g[2] or 0) then set[ck] = ShortName(ck) end
    end
    return Names(set, false)
end
function CH.Dirty() builtAt = 0 end

------------------------------------------------------------
-- Who of my characters would wear it (11 Dec 2026, Andreas): every character keeps the value of
-- what it wears per slot (its own class weights), so a recipe tooltip can say who gains.
------------------------------------------------------------
local function SaveGear()
    local c = FK() and FK().Char()
    if not (c and ns.GearScore and GetInventoryItemLink) then return end
    local _, cls = UnitClass("player")
    c.gear = {}
    for slot = 1, 18 do
        local link = GetInventoryItemLink("player", slot)
        c.gear[slot] = link and ns.GearScore(link, cls) or 0
    end
end

-- { lines } for a wearable item: "wearable from level X" and who gains how much
function CH.GearLines(itemID)
    local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not (itemID and GII and ns.GearCanUse) then return nil end
    local name, link, _, _, minLevel, _, _, _, equipLoc, _, _, classID = GII(itemID)
    if not name or not (classID == 2 or classID == 4) then return nil end
    local slots = D.SLOTS[equipLoc]
    if not slots then return nil end
    local out = {}
    if (minLevel or 0) > 1 then
        out[#out + 1] = { TX("Wearable from level %d", "Tragbar ab Stufe %d"):format(minLevel), 1, 0.82, 0 }
    end
    -- one line per character who can wear it (now or later): green better, red worse, white the same
    local rows = {}
    for ck, c in pairs(Chars()) do
        local info = c.info or {}
        local lvl = info.level or 1
        local canNow = info.class and ns.GearCanUse(info.class, lvl, link)
        -- mail and plate come at level 40 for some classes
        local canLater = canNow or (info.class and ns.GearCanUse(info.class, 60, link))
        if c.gear and canLater then
            local score = ns.GearScore(link, info.class)
            local worst
            for _, sl in ipairs(slots) do
                local v = c.gear[sl] or 0
                if not worst or v < worst then worst = v end
            end
            local gain = math.floor(score - (worst or 0) + 0.5)
            local need = math.max(minLevel or 0, canNow and 0 or 40)
            local right = (gain > 0 and "+" or "") .. gain
            -- 11 Dec 2026 (Andreas): "in 3 levels" instead of the level itself
            if lvl < need then
                local n = need - lvl
                right = right .. "  " .. (n == 1 and TX("(in 1 level)", "(in 1 Stufe)") or TX("(in %d levels)", "(in %d Stufen)"):format(n))
            end
            local r, g, b = 1, 1, 1
            if gain > 0 then r, g, b = 0.25, 1, 0.25 elseif gain < 0 then r, g, b = 1, 0.3, 0.3 end
            rows[#rows + 1] = { left = "  " .. ShortName(ck) .. " (" .. lvl .. ")", right = right, r, g, b, gain = gain }
        end
    end
    table.sort(rows, function(x, y)
        if x.gain ~= y.gain then return x.gain > y.gain end
        return x.left < y.left
    end)
    if #rows > 0 then
        out[#out + 1] = { TX("For your characters:", "Für deine Charaktere:"), 1, 0.82, 0 }
        for _, row in ipairs(rows) do out[#out + 1] = row end
    end
    return out
end

------------------------------------------------------------
-- Class and level of this character (shown in the window)
------------------------------------------------------------
-- Forever characters have a surname (Thalandor Mondsichel). Which call gives it is not known
-- yet, so every likely one is asked; /fk name shows what each returns.
local function NameCalls()
    local out = {}
    local function add(label, fn, ...)
        if type(fn) ~= "function" then return end
        local ok, a, b = pcall(fn, ...)
        if ok then out[#out + 1] = { label, a, b } end
    end
    add("UnitName", UnitName, "player")
    add("UnitFullName", UnitFullName, "player")
    add("GetUnitName", GetUnitName, "player", true)
    add("UnitPVPName", UnitPVPName, "player")
    if C_PlayerInfo then
        for _, k in ipairs({ "GetSurname", "GetPlayerSurname", "GetFullName" }) do add("C_PlayerInfo." .. k, C_PlayerInfo[k]) end
    end
    for _, k in ipairs({ "GetSurname", "GetPlayerSurname", "UnitSurname" }) do add(k, _G[k], "player") end
    return out
end
local function Surname()
    local base = UnitName("player")
    if not base then return nil end
    for _, r in ipairs(NameCalls()) do
        for _, v in ipairs({ r[2], r[3] }) do
            if type(v) == "string" and v ~= "" and v ~= base then
                -- "Thalandor Mondsichel" or "Thalandor-Mondsichel", or the surname alone
                local rest = v:match("^" .. base .. "[%s%-](%S+)$")
                if rest and rest ~= "" then return rest end
                if r[1]:find("urname", 1, true) and not v:find("%s") then return v end
            end
        end
    end
end
function CH.NameDebug()
    for _, r in ipairs(NameCalls()) do
        FK().Print(r[1] .. ": " .. tostring(r[2]) .. (r[3] ~= nil and (", " .. tostring(r[3])) or ""))
    end
end

local function SaveInfo()
    local c = FK() and FK().Char()
    if not c then return end
    local _, class = UnitClass("player")
    c.info = c.info or {}
    c.info.class = class
    c.info.level = UnitLevel("player")
    c.info.faction = UnitFactionGroup("player")
    c.info.t = time()
    c.info.surname = Surname() or c.info.surname
end

------------------------------------------------------------
-- The window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitChars", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
f:SetSize(W, H)
f:SetPoint("CENTER", 0, 40)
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
-- 13 Dec 2026: the window opened (or clicked) last lies on top of the others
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
    FieldkitDB.settings.charsPos = { p, rp, x, y }
end)
f:Hide()
tinsert(UISpecialFrames, "FieldkitChars")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
title:SetText(TX("Fieldkit: professions of all characters", "Fieldkit: Berufe aller Charakter"))
local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)
-- 13 Dec 2026: "?" opens the help right at this window
if ns.HelpButton then ns.HelpButton(f, "chars"):SetPoint("RIGHT", close, "LEFT", -2, 0) end
if ns.HomeButton then ns.HomeButton(f):SetPoint("RIGHT", close, "LEFT", -24, 0) end

local search = CreateFrame("EditBox", "FieldkitCharsSearch", f, "SearchBoxTemplate")
search:SetSize(W - 44, 22)
search:SetPoint("TOPLEFT", 22, -44)
search:SetAutoFocus(false)
if search.Instructions then search.Instructions:SetText(TX("Search a recipe: who knows it?", "Rezept suchen: wer kennt es?")) end

local list = CreateFrame("Frame", nil, f)
list:SetPoint("TOPLEFT", 16, -74)
list:SetPoint("BOTTOMRIGHT", -26, 16)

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

local shown, rows = {}, {}
local open = {}   -- "char|prof" -> open
local offset = 0
local needle
local showHidden = false   -- hidden characters unfolded at the bottom
local Fill, Layout

local EYE = "Interface\\AddOns\\Fieldkit\\Fieldkit_eye"
local EYE_OFF = "Interface\\AddOns\\Fieldkit\\Fieldkit_eye_off"

local function FullName(ck)
    local c = Chars()[ck]
    local info = c and c.info or {}
    return ShortName(ck) .. (info.surname and (" " .. info.surname) or "")
end

-- after hiding, showing or forgetting: this window, tooltips and the gathering list
local function Changed()
    CH.Dirty()
    if f:IsShown() then Layout(); Fill() end
    if ns.Gather and ns.Gather.Refresh then pcall(ns.Gather.Refresh) end
end

function CH.SetHidden(ck, hide)
    local c = Chars()[ck]
    if not c or ck == MyKey() then return end
    c.hidden = hide and true or nil
    Changed()
end

function CH.Forget(ck)
    if ck == MyKey() or not Chars()[ck] then return end
    FieldkitDB.chars[ck] = nil
    Changed()
end

StaticPopupDialogs["FIELDKIT_FORGET_CHAR"] = {
    text = TX("Forget all Fieldkit data of %s?\nThis cannot be undone. If the character logs in again, it is added anew.",
        "Alle Fieldkit-Daten von %s vergessen?\nDas geht nicht rückgängig. Loggt sich der Charakter wieder ein, wird er neu erfasst."),
    button1 = TX("Forget", "Vergessen"),
    button2 = CANCEL or TX("Cancel", "Abbrechen"),
    OnAccept = function(_, ck) CH.Forget(ck) end,
    timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true,
    preferredIndex = 3,
}

local function ProfName(key, pr)
    local p = D.PROFS[key]
    local n = p and p.spell and FK().SpellName(p.spell)
    return n or (pr and pr.name) or key
end

local function ClassColor(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c and c.colorStr then return "|c" .. c.colorStr end
    if c then return string.format("|cff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255) end
    return "|cffffffff"
end

local KIND_HEX = {}
for k, v in pairs(D.DIFF_COLOR or {}) do KIND_HEX[k] = "|cff" .. v end

Layout = function()
    wipe(shown)
    local me = MyKey()
    local keys, hiddenKeys = {}, {}
    for ck, c in pairs(Chars()) do
        if c.hidden and ck ~= me then hiddenKeys[#hiddenKeys + 1] = ck else keys[#keys + 1] = ck end
    end
    table.sort(hiddenKeys)
    table.sort(keys, function(a, b)
        if (a == me) ~= (b == me) then return a == me end
        return a < b
    end)
    for _, ck in ipairs(keys) do
        local c = Chars()[ck]
        local profs = {}
        for _, key in ipairs(D.ORDER) do
            if c.profs and c.profs[key] then profs[#profs + 1] = key end
        end
        -- with a search: only professions with a matching recipe, opened
        local block = {}
        for _, key in ipairs(profs) do
            local pr = c.profs[key]
            local rec = c.recipes and c.recipes[key]
            local recipes = {}
            for _, r in ipairs(rec and rec.list or {}) do
                if not needle or (r.name and r.name:lower():find(needle, 1, true)) then recipes[#recipes + 1] = r end
            end
            table.sort(recipes, function(a, b) return (a.name or "") < (b.name or "") end)
            if not needle or #recipes > 0 then
                local isOpen = needle and true or open[ck .. "|" .. key]
                block[#block + 1] = { kind = "prof", ck = ck, key = key, pr = pr, n = rec and rec.list and #rec.list or 0, open = isOpen }
                if isOpen then
                    for _, r in ipairs(recipes) do block[#block + 1] = { kind = "recipe", r = r } end
                    if #recipes == 0 then block[#block + 1] = { kind = "note", text = TX("Open this profession once with the character.", "Öffne diesen Beruf einmal mit dem Charakter.") } end
                end
            end
        end
        if not needle or #block > 0 then
            shown[#shown + 1] = { kind = "char", ck = ck, c = c }
            if #profs == 0 then shown[#shown + 1] = { kind = "note", text = TX("no professions", "keine Berufe") } end
            for _, b in ipairs(block) do shown[#shown + 1] = b end
            shown[#shown + 1] = { kind = "space" }
        end
    end
    if #shown == 0 then
        shown[1] = { kind = "note", text = needle and TX("None of your characters knows that recipe.", "Keiner deiner Charaktere kennt dieses Rezept.")
            or TX("No characters yet.", "Noch keine Charaktere.") }
    end
    -- hidden characters: one grey line at the bottom, unfolds to their name lines
    if #hiddenKeys > 0 and not needle then
        shown[#shown + 1] = { kind = "hiddenhead", n = #hiddenKeys }
        if showHidden then
            for _, ck in ipairs(hiddenKeys) do shown[#shown + 1] = { kind = "char", ck = ck, c = Chars()[ck], hidden = true } end
        end
    end
end

local function NumRows() return math.max(1, math.floor((list:GetHeight() or 0) / ROW_H)) end

local function RowEnter(self)
    local d = self.d
    if not d then return end
    if d.kind == "recipe" and d.r.link then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if not pcall(GameTooltip.SetHyperlink, GameTooltip, d.r.link) then GameTooltip:SetText(d.r.name or "") end
        GameTooltip:Show()
    elseif d.kind == "prof" then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(TX("%d learned recipes. Click: show or hide them.", "%d gelernte Rezepte. Klick: zeigen oder verbergen."):format(d.n), 1, 1, 1, true)
        GameTooltip:Show()
    elseif d.kind == "char" then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        if d.hidden then
            GameTooltip:AddLine(TX("Hidden: not in this list and not in the gathering list.",
                "Ausgeblendet: nicht in dieser Liste und nicht in der Sammelliste."), 1, 1, 1, true)
        else
            GameTooltip:AddLine(TX("The data is from the last time this character was logged in.",
                "Die Angaben stammen vom letzten Mal, als dieser Charakter eingeloggt war."), 1, 1, 1, true)
        end
        if d.ck ~= MyKey() then
            GameTooltip:AddLine(TX("Right-click: hide, show or forget.", "Rechtsklick: ausblenden, einblenden oder vergessen."), 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    elseif d.kind == "hiddenhead" then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(TX("Click: show or fold the hidden characters. Click the eye to bring one back.",
            "Klick: ausgeblendete Charaktere zeigen oder einklappen. Klick aufs Auge holt einen zurück."), 1, 1, 1, true)
        GameTooltip:Show()
    end
end

------------------------------------------------------------
-- Right-click menu of a character (own flat menu, same look as the window)
------------------------------------------------------------
local menu = CreateFrame("Frame", "FieldkitCharsMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
menu:SetFrameStrata("FULLSCREEN_DIALOG")
menu:SetClampedToScreen(true)
menu:EnableMouse(true)
if menu.SetBackdrop then
    menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    menu:SetBackdropColor(0.06, 0.07, 0.09, 0.97)
    menu:SetBackdropBorderColor(0.22, 0.26, 0.32, 1)
end
menu:Hide()
tinsert(UISpecialFrames, "FieldkitCharsMenu")
menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
menu.title:SetPoint("TOPLEFT", 10, -8)
menu.items = {}
local function MenuItem(i)
    local b = menu.items[i]
    if b then return b end
    b = CreateFrame("Button", nil, menu)
    b:SetHeight(20)
    b:SetPoint("TOPLEFT", 4, -26 - (i - 1) * 20)
    b:SetPoint("RIGHT", menu, "RIGHT", -4, 0)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.t:SetPoint("LEFT", 8, 0)
    b:SetScript("OnClick", function(self) menu:Hide(); self.fn() end)
    menu.items[i] = b
    return b
end
local function OpenMenu(ck)
    local c = Chars()[ck]
    if not c then return end
    local info = c.info or {}
    menu.title:SetText(ClassColor(info.class) .. FullName(ck) .. "|r")
    local list = {
        c.hidden and { TX("Show again", "Wieder einblenden"), function() CH.SetHidden(ck, false) end }
            or { TX("Hide", "Ausblenden"), function() CH.SetHidden(ck, true) end },
        { "|cffff6060" .. TX("Forget character ...", "Charakter vergessen ...") .. "|r", function()
            StaticPopup_Show("FIELDKIT_FORGET_CHAR", FullName(ck), nil, ck)
        end },
    }
    local w = menu.title:GetStringWidth() + 20
    for i, it in ipairs(list) do
        local b = MenuItem(i)
        b.t:SetText(it[1]); b.fn = it[2]; b:Show()
        w = math.max(w, b.t:GetStringWidth() + 24)
    end
    for i = #list + 1, #menu.items do menu.items[i]:Hide() end
    menu:SetSize(math.max(150, w), 26 + #list * 20 + 6)
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - 4, y / s + 4)
    menu:Show()
end
-- a click anywhere else closes the menu
menu:SetScript("OnShow", function(self) pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
menu:SetScript("OnHide", function(self) pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
menu:SetScript("OnEvent", function(self)
    C_Timer.After(0, function() if not self:IsMouseOver() then self:Hide() end end)
end)
f:HookScript("OnHide", function() menu:Hide() end)

local function RowClick(self, button)
    local d = self.d
    if not d then return end
    if button == "RightButton" then
        if d.kind == "char" and d.ck ~= MyKey() then OpenMenu(d.ck) end
        return
    end
    if d.kind == "hiddenhead" then
        showHidden = not showHidden
        Layout(); Fill()
    elseif d.kind == "prof" and not needle then
        local k = d.ck .. "|" .. d.key
        open[k] = (not open[k]) or nil
        Layout(); Fill()
    elseif d.kind == "recipe" and IsModifiedClick and IsModifiedClick("CHATLINK") then
        local link = d.r.link
        if link and link:find("|H", 1, true) and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
    end
end

local function GetRow(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, list)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    r:SetPoint("RIGHT", list, "RIGHT", 0, 0)
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.bg:SetColorTexture(0.3, 0.2, 0.05, 0.5)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(14, 14)
    r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.left:SetJustifyH("LEFT"); r.left:SetWordWrap(false)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -4, 0); r.right:SetJustifyH("RIGHT")
    r.left:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
    -- skill bar of a profession
    r.bar = r:CreateTexture(nil, "ARTWORK")
    r.bar:SetHeight(3)
    r.barBg = r:CreateTexture(nil, "BORDER")
    r.barBg:SetHeight(3)
    r.barBg:SetColorTexture(0, 0, 0, 0.7)
    -- eye on character lines: shows on hover; on hidden lines always (crossed out)
    r.eye = CreateFrame("Button", nil, r)
    r.eye:SetSize(16, 16)
    r.eye:SetPoint("RIGHT", -4, 0)
    r.eye.tex = r.eye:CreateTexture(nil, "ARTWORK")
    r.eye.tex:SetAllPoints()
    r.eye:Hide()
    r.eye:SetScript("OnEnter", function(self)
        local d = self:GetParent().d
        self.tex:SetVertexColor(1, 0.82, 0)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(d and d.hidden and TX("Show again", "Wieder einblenden") or TX("Hide", "Ausblenden"), 1, 1, 1)
        GameTooltip:AddLine(TX("Only this list and the gathering list.", "Nur diese Liste und die Sammelliste."), 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    r.eye:SetScript("OnLeave", function(self)
        GameTooltip_Hide()
        local row = self:GetParent()
        local d = row.d
        self.tex:SetVertexColor(0.75, 0.75, 0.75)
        if not (d and d.hidden) and not row:IsMouseOver() then self:Hide() end
    end)
    r.eye:SetScript("OnClick", function(self)
        local d = self:GetParent().d
        if d and d.kind == "char" then CH.SetHidden(d.ck, not d.hidden) end
    end)
    -- 20 Dec 2026 (Andreas): letter: send this character materials for the profession (Send.lua)
    r.mail = CreateFrame("Button", nil, r)
    r.mail:SetSize(18, 18)
    r.mail:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    r.mail.tex = r.mail:CreateTexture(nil, "ARTWORK")
    r.mail.tex:SetAllPoints()
    r.mail.tex:SetTexture("Interface\\Minimap\\Tracking\\Mailbox")
    r.mail:Hide()
    r.mail:SetScript("OnEnter", function(self)
        local d = self:GetParent().d
        if not d then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if d.kind == "char" then
            GameTooltip:SetText(TX("Send %s materials", "%s Materialien schicken"):format(ShortName(d.ck)), 1, 1, 1)
            GameTooltip:AddLine(TX("Click: all professions that make something, on or off.",
                "Klick: alle Berufe, die etwas herstellen, an oder aus."), 1, 0.82, 0, true)
        else
            GameTooltip:SetText(TX("Send %s materials for %s", "%s Materialien für %s schicken"):format(ShortName(d.ck), ProfName(d.key, d.pr)), 1, 1, 1)
            GameTooltip:AddLine(ns.Send.IsOn(d.ck, d.key) and TX("On. Click: off.", "An. Klick: aus.") or TX("Off. Click: on.", "Aus. Klick: an."), 1, 0.82, 0, true)
        end
        GameTooltip:AddLine(TX("What fits from your bags then shows at the mailbox and beside your bags, whatever the skill.",
            "Was aus deinen Taschen passt, steht dann am Briefkasten und neben deinen Taschen, egal wie hoch der Skill ist."), 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    r.mail:SetScript("OnLeave", GameTooltip_Hide)
    r.mail:SetScript("OnClick", function(self)
        local d = self:GetParent().d
        if not d then return end
        ns.Send.Toggle(d.ck, d.kind == "prof" and d.key or nil)
        Fill()
        self:GetScript("OnEnter")(self)
    end)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnEnter", function(self)
        local d = self.d
        if d and d.kind == "char" and d.ck ~= MyKey() then self.eye:Show() end
        RowEnter(self)
    end)
    r:SetScript("OnLeave", function(self)
        GameTooltip_Hide()
        local d = self.d
        if not (d and d.hidden) and not self.eye:IsMouseOver() then self.eye:Hide() end
    end)
    r:SetScript("OnClick", RowClick)
    rows[i] = r
    return r
end

Fill = function()
    local n = NumRows()
    local max = math.max(0, #shown - n)
    if offset > max then offset = max end
    slider:SetMinMaxValues(0, max)
    slider:SetShown(max > 0)
    for i = 1, math.max(n, #rows) do
        local row = GetRow(i)
        local d = (i <= n) and shown[offset + i] or nil
        row.d = d
        row.bg:Hide(); row.icon:Hide(); row.bar:Hide(); row.barBg:Hide()
        -- "all" and on: bright, "some": half, off: grey
        local st
        if d and ns.Send and not d.hidden then
            if d.kind == "char" then st = ns.Send.State(d.ck)
            elseif d.kind == "prof" and ns.Send.Can(d.key) then st = ns.Send.IsOn(d.ck, d.key) and "all" or "none" end
        end
        row.mail:SetShown(st ~= nil)
        if st then
            row.mail:ClearAllPoints(); row.mail:SetPoint("LEFT", d.kind == "char" and 2 or 10, 0)
            row.mail.tex:SetDesaturated(st == "none")
            row.mail.tex:SetAlpha(st == "all" and 1 or st == "some" and 0.7 or 0.35)
        end
        row:SetAlpha(1)
        row.right:ClearAllPoints(); row.right:SetPoint("RIGHT", -4, 0)
        local other = d and d.kind == "char" and d.ck ~= MyKey()
        if other then
            -- room for the eye
            row.right:ClearAllPoints(); row.right:SetPoint("RIGHT", -24, 0)
            row.eye.tex:SetTexture(d.hidden and EYE_OFF or EYE)
            row.eye.tex:SetVertexColor(0.75, 0.75, 0.75)
            row.eye:SetShown(d.hidden or (row:IsMouseOver() and not menu:IsShown()))
        else
            row.eye:Hide()
        end
        row.left:SetFontObject("GameFontHighlight")
        row.left:ClearAllPoints()
        row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
        row.left:SetText(""); row.right:SetText("")
        if not d or d.kind == "space" then
            row:SetShown(d ~= nil)
            row:EnableMouse(false)
        else
            row:Show()
            row:EnableMouse(true)
            if d.kind == "char" then
                local info = d.c.info or {}
                row.bg:Show()
                row.left:SetFontObject("GameFontNormal")
                row.left:SetPoint("LEFT", d.hidden and 4 or 24, 0)
                row.left:SetText(ClassColor(info.class) .. ShortName(d.ck) .. (info.surname and (" " .. info.surname) or "") .. "|r"
                    .. (info.level and ("  " .. GREY .. TX("level ", "Stufe ") .. info.level .. "|r") or ""))
                local t = info.t
                row.right:SetText(t and (GREY .. TX("as of ", "Stand ") .. date("%d/%m/%y", t) .. "|r") or "")
                if d.hidden then
                    row.bg:Hide()
                    row:SetAlpha(0.55)
                end
            elseif d.kind == "hiddenhead" then
                row.left:SetFontObject("GameFontDisable")
                row.left:SetPoint("LEFT", 4, 0)
                row.left:SetText((showHidden and "- " or "+ ") .. d.n .. " " .. TX("hidden", "ausgeblendet"))
            elseif d.kind == "prof" then
                row.icon:Show()
                row.icon:SetTexture(FK().ProfIcon(d.key))
                row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT", 32, 0)
                row.left:SetPoint("LEFT", 52, 0)
                row.left:SetText((needle and "" or (GREY .. (d.open and "- " or "+ ") .. "|r")) .. ProfName(d.key, d.pr))
                local rank, mx = d.pr.rank or 0, d.pr.max or 0
                row.right:SetText(GOLD .. rank .. "|r" .. (mx > 0 and (GREY .. " / " .. mx .. "|r") or ""))
                if mx > 0 then
                    row.barBg:Show(); row.bar:Show()
                    row.barBg:ClearAllPoints()
                    row.barBg:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 52, 0)
                    row.barBg:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -4, 0)
                    local w = math.max(1, (row:GetWidth() - 56) * math.min(1, rank / mx))
                    row.bar:ClearAllPoints()
                    row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 52, 0)
                    row.bar:SetWidth(w)
                    if rank >= mx then row.bar:SetColorTexture(1, 0.82, 0, 0.9) else row.bar:SetColorTexture(0.25, 0.6, 1, 0.9) end
                end
            elseif d.kind == "recipe" then
                row.left:SetFontObject("GameFontHighlightSmall")
                row.left:SetPoint("LEFT", 68, 0)
                row.left:SetText((KIND_HEX[d.r.kind] or "|cffffffff") .. (d.r.name or "?") .. "|r")
            elseif d.kind == "note" then
                row.left:SetFontObject("GameFontDisableSmall")
                row.left:SetPoint("LEFT", 52, 0)
                row.left:SetText(d.text)
                row:EnableMouse(false)
            end
        end
    end
    slider:SetValue(offset)
end

slider:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v + 0.5)
    if v ~= offset then offset = v; Fill() end
end)
f:SetScript("OnMouseWheel", function(_, delta)
    local _, max = slider:GetMinMaxValues()
    offset = math.max(0, math.min(max, offset - delta * 3))
    Fill()
end)

local typing
search:HookScript("OnTextChanged", function(self)
    local t = (self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    needle = t ~= "" and t or nil
    if typing then typing:Cancel() end
    typing = C_Timer.NewTimer(0.25, function() typing = nil; offset = 0; Layout(); Fill() end)
end)
search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

f:SetScript("OnShow", function()
    f:Raise()
    local pos = FieldkitDB and FieldkitDB.settings and FieldkitDB.settings.charsPos
    -- below the title bar of the window under it (Help.lua), else where you left it
    if not (ns.Cascade and ns.Cascade(f)) then
        f:ClearAllPoints()
        if pos then f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
        else f:SetPoint("CENTER", 0, 40) end
    end
    SaveInfo()
    Layout()
    Fill()
end)

function CH.Toggle()
    if f:IsShown() then f:Hide() else f:Show() end
end

------------------------------------------------------------
-- Item tooltips: who of my characters makes this
------------------------------------------------------------
local function OnItem(tooltip)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
    if tooltip.fieldkitChars or not tooltip.GetItem then return end
    local _, link = tooltip:GetItem()
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if not id then return end
    local make, n1 = CH.WhoMakes(id)
    local gather, n2 = CH.WhoGathers(id)
    if not (make or gather) then return end
    tooltip.fieldkitChars = true
    if make then
        tooltip:AddLine("Fieldkit: " .. (n1 > 1 and TX("%s can make this", "%s können das herstellen")
            or TX("%s can make this", "%s kann das herstellen")):format(make), 0.56, 0.75, 0.35, true)
    end
    if gather then
        tooltip:AddLine("Fieldkit: " .. (n2 > 1 and TX("%s can gather this", "%s können das sammeln")
            or TX("%s can gather this", "%s kann das sammeln")):format(gather), 0.56, 0.75, 0.35, true)
    end
end
if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt) pcall(OnItem, tt) end)
elseif GameTooltip then
    GameTooltip:HookScript("OnTooltipSetItem", function(tt) pcall(OnItem, tt) end)
end
if GameTooltip then GameTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitChars = nil end) end
if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitChars = nil end) end

------------------------------------------------------------
-- Events and /fk chars
------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_LEVEL_UP", "TRADE_SKILL_LIST_UPDATE", "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED",
    "PLAYER_EQUIPMENT_CHANGED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_EQUIPMENT_CHANGED" then
        C_Timer.After(0.5, function() pcall(SaveGear) end)
        return
    end
    if event == "PLAYER_LOGIN" then
        C_Timer.After(2, SaveInfo)
        C_Timer.After(4, function() pcall(SaveGear) end)
        -- /fk chars (also /fk charaktere)
        local old = SlashCmdList and SlashCmdList.FIELDKIT
        if old and not CH.slash then
            CH.slash = true
            SlashCmdList.FIELDKIT = function(msg)
                local m = (msg or ""):lower():match("^%s*(%S*)")
                if m == "chars" or m == "charaktere" or m == "twinks" then CH.Toggle(); return end
                if m == "name" then CH.NameDebug(); return end
                return old(msg)
            end
        end
        return
    end
    if event == "PLAYER_LEVEL_UP" then C_Timer.After(1, SaveInfo) end
    CH.Dirty()
    if f:IsShown() then C_Timer.After(0.5, function() if f:IsShown() then Layout(); Fill() end end) end
end)
