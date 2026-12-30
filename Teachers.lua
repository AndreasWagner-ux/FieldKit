-- Fieldkit [Forever] - teachers (15 Dec 2026, Andreas): the same window as the vendors, for the
-- profession trainers. In German they are called "Lehrer", never "Trainer".
-- This zone, the area around it or the whole continent, nearest first, with the distance.
-- Green = teaches something this character can still learn in one of its professions.
-- A click unfolds what the teacher teaches: ranks and recipes with skill and cost.
-- "up to 150" is the rank a teacher really teaches (RankData.lua), not the title under the name.
-- Data from ForeverDB.net (https://foreverdb.net) plus every teacher you visit yourself.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local M = {}
ns.Teachers = M

local ROW_H = 18
local W, H = 470, 600
local GOLD, GREY, GREEN, ORANGE = "|cffffd100", "|cff9d9d9d", "|cff40ff40", "|cffff8040"
local DE = GetLocale() == "deDE"
local TX = ns.TX
local function FK() return ns.FK end
local function S() return FieldkitDB.settings end
local U = ns.Vendors.Util -- positions and distances, shared with the vendor window

local ARROW_ICON = "Interface\\Minimap\\MiniMap-QuestArrow"
local AROUND = 2000 -- yards, as in the vendor window

local RANKS = { "Apprentice", "Journeyman", "Expert", "Artisan" }
local RANK_MAX = { Apprentice = 75, Journeyman = 150, Expert = 225, Artisan = 300 }
local RANK_NAME = {
    Apprentice = TX("Apprentice", "Lehrling"), Journeyman = TX("Journeyman", "Geselle"),
    Expert = TX("Expert", "Experte"), Artisan = TX("Artisan", "Fachmann"),
}
-- skill, level for crafting, level for gathering (the same as in Core.lua)
local RANK_REQ = { Journeyman = { 50, 10, 0 }, Expert = { 125, 20, 10 }, Artisan = { 200, 35, 25 } }

local function ProfName(key)
    local p = D.PROFS[key]
    local n = p and p.spell and FK().SpellName(p.spell)
    return (n and n ~= "") and n or (p and p.names and (DE and p.names[2] or p.names[1])) or key
end

------------------------------------------------------------
-- The icon: the spellbook of Forever's own menu bar, without the empty edge around it
------------------------------------------------------------
M.ICON = "Interface\\Spellbook\\Spellbook-Icon" -- the same book as a plain file (menus)
function M.SetIcon(tex)
    local get = C_Texture and C_Texture.GetAtlasInfo
    local ok, a = pcall(function() return get and get("UI-HUD-MicroMenu-SpellbookAbilities-Up") end)
    local file = ok and a and (a.file or a.filename)
    if file and a.leftTexCoord and a.rightTexCoord and a.topTexCoord and a.bottomTexCoord then
        local l, t = a.leftTexCoord, a.topTexCoord
        local w, h = a.rightTexCoord - l, a.bottomTexCoord - t
        tex:SetTexture(file)
        tex:SetTexCoord(l + w * 7 / 64, l + w * 56 / 64, t + h * 13 / 82, t + h * 71 / 82)
    else
        tex:SetTexture(M.ICON)
        tex:SetTexCoord(0, 1, 0, 1)
    end
end

------------------------------------------------------------
-- What each teacher teaches (fixed data, built once)
------------------------------------------------------------
local teaches -- npc -> { [key] = { ranks = { name, ... }, max = 150 or nil, recipes = { r, ... } } }
local function Teaches()
    if teaches then return teaches end
    teaches = {}
    local TD = ns.TrainerData
    local function Slot(npc, key)
        local t = teaches[npc]
        if not t then t = {}; teaches[npc] = t end
        local p = t[key]
        if not p then p = { ranks = {}, recipes = {} }; t[key] = p end
        return p
    end
    for key, p in pairs((TD and TD.profs) or {}) do
        for _, t in ipairs(p.trainers or {}) do Slot(t[1], key) end
        for _, r in ipairs(p.recipes or {}) do
            local done = {}
            for _, ids in ipairs({ r[7] or {}, r[8] or {} }) do
                for _, sid in ipairs(ids) do
                    local id = math.abs(sid)
                    if not done[id] then
                        done[id] = true
                        local s = Slot(id, key)
                        s.recipes[#s.recipes + 1] = r
                    end
                end
            end
        end
    end
    for key, byRank in pairs(ns.RankTrainers or {}) do
        for _, rk in ipairs(RANKS) do
            for _, id in ipairs(byRank[rk] or {}) do
                local s = Slot(id, key)
                s.ranks[#s.ranks + 1] = rk
                s.max = RANK_MAX[rk]
            end
        end
    end
    return teaches
end

local function RecipeName(r)
    local n = FK().SpellName(r[1])
    return (n and n ~= "") and n or r[9] or ("Spell " .. r[1])
end

-- one entry per teacher and profession: { npc, key, name, map, x, y, side, seen, ranks, max, recipes, own }
local all, allAt = nil, 0
local function Build()
    if all and GetTime() - allAt < 300 then return all end
    allAt = GetTime()
    all = {}
    local TD = ns.TrainerData
    local mine = ns.DB.TrainerVisits()
    local function Add(npc, key, p)
        local n, m = TD and TD.trainers[npc], mine[npc]
        local map = (m and m.map) or (n and n[2])
        local x, y = (m and m.x) or (n and n[3]), (m and m.y) or (n and n[4])
        if not (map and map > 0 and x and y) then return end
        all[#all + 1] = {
            npc = npc, key = key, id = npc .. key, map = map, x = x, y = y,
            name = (m and m.name) or (n and n[1]) or ("NPC " .. npc),
            side = n and n[5] or m and m.side or "B", seen = (m or (n and n[6])) and true or false, own = m,
            ranks = p.ranks, max = p.max, recipes = p.recipes,
        }
    end
    local known = Teaches()
    for npc, profs in pairs(known) do
        for key, p in pairs(profs) do Add(npc, key, p) end
    end
    -- teachers you visited that the data does not have: what they showed you
    for npc, m in pairs(mine) do
        for key in pairs(m.shown or {}) do
            if not (known[npc] and known[npc][key]) then
                local list = {}
                for _, r in ipairs(TD and TD.profs[key] and TD.profs[key].recipes or {}) do
                    if m.teach and m.teach[r[1]] then list[#list + 1] = r end
                end
                Add(npc, key, { ranks = {}, recipes = list })
            end
        end
    end
    return all
end
function M.Dirty() all = nil end

------------------------------------------------------------
-- What this character can learn there
------------------------------------------------------------
local knownCache, knownAt = {}, 0
local function IsKnown(key, spell)
    if GetTime() - knownAt > 10 then knownAt = GetTime(); wipe(knownCache) end
    local v = knownCache[spell]
    if v == nil then v = FK().Known(key, spell) and true or false; knownCache[spell] = v end
    return v
end

local function MyProf(key)
    local c = FK() and FK().Char()
    return c and c.profs and c.profs[key]
end

-- skill and cost: what this teacher showed you, else the data
local function SkillCost(t, r)
    local s = t.own and t.own.teach and t.own.teach[r[1]] and ns.DB.SeenSpell(r[1])
    return (s and s.skill and s.skill > 0 and s.skill) or r[2] or 0, (s and s.cost) or r[3] or 0
end

-- "have", "now" (you can learn it), "later" or "no" (you do not have the profession)
local function RankState(key, rk)
    local pr = MyProf(key)
    if not pr then return "no" end
    local max = pr.max or 0
    if max >= RANK_MAX[rk] then return "have" end
    local req = RANK_REQ[rk]
    if not req then return "now" end
    local level = (D.PROFS[key].gather and req[3]) or req[2]
    if max >= RANK_MAX[rk] - 75 and (pr.rank or 0) >= req[1] and (UnitLevel("player") or 1) >= level then return "now" end
    return "later"
end
local function RecipeState(t, r)
    local pr = MyProf(t.key)
    if not pr then return "no" end
    if IsKnown(t.key, r[1]) then return "have" end
    if ns.TrainerNeeds(t.key, t.npc) > (pr.rank or 0) then return "later" end -- sends you away
    return (SkillCost(t, r)) <= (pr.rank or 0) and "now" or "later"
end

-- number you can learn now, number for later
local function Learnable(t)
    if not MyProf(t.key) then return 0, 0 end
    local now, later = 0, 0
    local function Count(st)
        if st == "now" then now = now + 1 elseif st == "later" then later = later + 1 end
    end
    for _, rk in ipairs(t.ranks) do Count(RankState(t.key, rk)) end
    for _, r in ipairs(t.recipes) do Count(RecipeState(t, r)) end
    return now, later
end

------------------------------------------------------------
-- Arrow
------------------------------------------------------------
local function ArrowTo(t)
    if not t then return end
    FK().SetWaypoint({ map = t.map, x = t.x, y = t.y, name = t.name, prof = ProfName(t.key), icon = FK().ProfIcon(t.key) })
end

local function MySide(t)
    local fac = U.Faction()
    return not fac or t.side == "B" or t.side == fac
end

-- nearest teacher of my faction where I can learn something right now
function M.NearestNow()
    local pc, px, py = U.PlayerWorld()
    local best, bestD
    for _, t in ipairs(Build()) do
        if MySide(t) and MyProf(t.key) then
            local d = U.Dist(t, pc, px, py) + (t.seen and 0 or 300)
            if d < 1e6 and (not bestD or d < bestD) and Learnable(t) > 0 then best, bestD = t, d end
        end
    end
    return best
end
function M.ArrowNow()
    local t = M.NearestNow()
    if not t then
        FK().Print(TX("No trainer on this continent has something new for you right now.",
            "Auf diesem Kontinent hat gerade kein Lehrer etwas Neues für dich."))
        return
    end
    ArrowTo(t)
    FK().Print(TX("Arrow to %s (%s).", "Richtungspfeil zu %s (%s)."):format(t.name, ProfName(t.key)))
end

------------------------------------------------------------
-- The window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitTeachers", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
f:SetSize(W, H)
f:SetPoint("CENTER", 70, 0)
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
    S().teachPos = { p, rp, x, y }
end)
f:Hide()
tinsert(UISpecialFrames, "FieldkitTeachers")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
title:SetText(TX("Fieldkit: trainers", "Fieldkit: Lehrer"))
local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)
if ns.HelpButton then ns.HelpButton(f, "teachers"):SetPoint("RIGHT", close, "LEFT", -2, 0) end
if ns.HomeButton then ns.HomeButton(f):SetPoint("RIGHT", close, "LEFT", -24, 0) end

local search = CreateFrame("EditBox", "FieldkitTeachersSearch", f, "SearchBoxTemplate")
search:SetSize(W - 44, 22)
search:SetPoint("TOPLEFT", 22, -44)
search:SetAutoFocus(false)
if search.Instructions then search.Instructions:SetText(TX("Search a trainer, a profession or a recipe", "Lehrer, Beruf oder Rezept suchen")) end

local function Tip(w, head, text)
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(type(head) == "function" and head() or head, 1, 1, 1)
        if text then GameTooltip:AddLine(text, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end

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
    { v = "zone", l = TX("Zone", "Zone"), tip = TX("Only trainers in this zone.", "Nur Lehrer in dieser Zone.") },
    { v = "near", l = TX("Around", "Umgebung"), tip = TX("This zone and the zones next to it (about 2000 yards).", "Diese Zone und die Zonen daneben (etwa 1800 Meter).") },
    { v = "cont", l = TX("Continent", "Kontinent"), tip = TX("Every trainer on this continent.", "Alle Lehrer auf diesem Kontinent.") },
}
local rangeBtns = {}
local x0 = 22
for _, r in ipairs(RANGES) do
    local b = Flat(r.l, 66)
    b:SetPoint("TOPLEFT", x0, -72)
    x0 = x0 + 70
    b.v = r.v
    b:SetScript("OnClick", function() S().teachRange = r.v; Refresh() end)
    Tip(b, r.l, r.tip)
    rangeBtns[#rangeBtns + 1] = b
end
local facBtn = Flat(TX("My faction", "Meine Fraktion"), 100)
facBtn:SetPoint("TOPLEFT", x0 + 8, -72)
facBtn:SetScript("OnClick", function() S().teachFaction = (S().teachFaction == false); Refresh() end)
Tip(facBtn, TX("Only my faction", "Nur meine Fraktion"),
    TX("On: only trainers of your faction and neutral ones.", "An: nur Lehrer deiner Fraktion und neutrale."))
local mineBtn = Flat(TX("My professions", "Meine Berufe"), 94)
mineBtn:SetPoint("TOPLEFT", facBtn, "TOPRIGHT", 4, 0)

-- one profession: a row of icons, a second click shows all again
local picked
local profBtns = {}
for i, key in ipairs(D.ORDER) do
    local b = CreateFrame("Button", nil, f)
    b:SetSize(24, 24)
    b:SetPoint("TOPLEFT", 22 + (i - 1) * 29, -101)
    b.key = key
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetPoint("TOPLEFT", -2, 2); b.edge:SetPoint("BOTTOMRIGHT", 2, -2)
    b.edge:SetColorTexture(1, 0.82, 0, 1)
    b.edge:Hide()
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetScript("OnClick", function()
        picked = picked ~= key and key or nil
        Refresh()
    end)
    Tip(b, function() return ProfName(key) end,
        TX("Click: only trainers of this profession. Click again: all.", "Klick: nur Lehrer dieses Berufs. Nochmal klicken: alle."))
    profBtns[i] = b
end
mineBtn:SetScript("OnClick", function() S().teachMine = not S().teachMine; picked = nil; Refresh() end)
Tip(mineBtn, TX("Only my professions", "Nur meine Berufe"),
    TX("On: only trainers for the professions of this character.", "An: nur Lehrer für die Berufe dieses Charakters."))

local nowArrow = Flat(TX("Arrow: something new to learn", "Richtungspfeil: nächster Lehrer mit Neuem für mich"), DE and 310 or 200)
nowArrow:SetPoint("TOPLEFT", 22, -132)
nowArrow.icon = nowArrow:CreateTexture(nil, "ARTWORK")
nowArrow.icon:SetSize(16, 16)
nowArrow.icon:SetPoint("LEFT", 4, 0)
nowArrow.icon:SetTexture(ARROW_ICON)
nowArrow.text:ClearAllPoints()
nowArrow.text:SetPoint("LEFT", nowArrow.icon, "RIGHT", 4, 0)
nowArrow:SetScript("OnClick", function() M.ArrowNow() end)
Tip(nowArrow, TX("Something new to learn", "Neues lernen"),
    TX("Sets the arrow to the nearest trainer of your faction where you can learn a rank or a recipe right now.",
        "Setzt den Richtungspfeil zum nächsten Lehrer deiner Fraktion, bei dem du jetzt einen Rang oder ein Rezept lernen kannst."))

local count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
count:SetPoint("TOPRIGHT", -26, -138)
count:SetJustifyH("RIGHT")

local list = CreateFrame("Frame", nil, f)
list:SetPoint("TOPLEFT", 16, -160)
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

local shown, rows, open = {}, {}, {}
local offset = 0
local needle
M._shown = shown -- Upgrades.lua looks whether the search found something

------------------------------------------------------------
-- Building the list
------------------------------------------------------------
-- hit, and the recipes that match (only when neither name nor profession does)
local function Matches(t)
    if not needle then return true end
    if t.name:lower():find(needle, 1, true) or ProfName(t.key):lower():find(needle, 1, true) then return true end
    local hits
    for _, r in ipairs(t.recipes) do
        if RecipeName(r):lower():find(needle, 1, true) then hits = hits or {}; hits[r] = true end
    end
    return hits ~= nil, hits
end

local ORDER = { now = 1, later = 2, no = 3, have = 4 }

local function Layout()
    wipe(shown)
    local s = S()
    local range = s.teachRange or "near"
    local pc, px, py, pmap = U.PlayerWorld()
    pmap = pmap or U.PlayerMap()
    local cands = {}
    for _, t in ipairs(Build()) do
        if (s.teachFaction == false or MySide(t)) and (not picked or t.key == picked)
            and (not s.teachMine or picked or MyProf(t.key)) then
            local ok, hits = Matches(t)
            if ok then
                local d = U.Dist(t, pc, px, py)
                local inRange
                if needle then
                    inRange = true -- a search looks everywhere, nearest first
                elseif range == "zone" then
                    inRange = (pmap and t.map == pmap) or (d < 1e6 and pmap and U.ZoneName(t.map) == U.ZoneName(pmap))
                elseif range == "near" then
                    inRange = (pmap and t.map == pmap) or d <= AROUND
                else
                    inRange = d < 1e6
                end
                if inRange then cands[#cands + 1] = { t = t, d = d, hits = hits } end
            end
        end
    end
    table.sort(cands, function(a, b)
        if a.d ~= b.d then return a.d < b.d end
        if a.t.name ~= b.t.name then return a.t.name < b.t.name end
        return a.t.id < b.t.id
    end)
    for i, c in ipairs(cands) do
        if i > 400 then break end
        local t = c.t
        c.now, c.later = Learnable(t)
        shown[#shown + 1] = { kind = "teacher", c = c }
        local unfold = open[t.id]
        if unfold == nil then unfold = c.hits ~= nil end
        if unfold then
            local n = #shown
            if not c.hits then
                for _, rk in ipairs(t.ranks) do
                    shown[#shown + 1] = { kind = "rank", t = t, rk = rk, st = RankState(t.key, rk) }
                end
            end
            local rec = {}
            for _, r in ipairs(t.recipes) do
                if not c.hits or c.hits[r] then
                    local skill, cost = SkillCost(t, r)
                    rec[#rec + 1] = { kind = "recipe", t = t, r = r, st = RecipeState(t, r), skill = skill, cost = cost, name = RecipeName(r) }
                end
            end
            -- what you can learn now first, then later, then what you know already
            table.sort(rec, function(a, b)
                if ORDER[a.st] ~= ORDER[b.st] then return ORDER[a.st] < ORDER[b.st] end
                if a.skill ~= b.skill then return a.skill < b.skill end
                return a.name < b.name
            end)
            for _, e in ipairs(rec) do shown[#shown + 1] = e end
            if #shown == n then
                shown[#shown + 1] = { kind = "info", text = GREY .. TX("Fieldkit does not know yet what this trainer teaches. Visit them once.",
                    "Fieldkit weiß noch nicht, was dieser Lehrer lehrt. Besuch ihn einmal.") .. "|r" }
            end
        end
    end
    count:SetText(GREY .. (needle and TX("%d found", "%d gefunden") or TX("%d trainers", "%d Lehrer")):format(#cands) .. "|r")
    if #cands == 0 then
        empty:SetText(needle and TX("No trainer found.", "Kein Lehrer gefunden.")
            or (range ~= "cont" and TX("No trainer known here. Try \"Continent\".", "Hier ist kein Lehrer bekannt. Versuch \"Kontinent\".")
            or TX("No trainer known here.", "Hier ist kein Lehrer bekannt.")))
        empty:Show()
    else
        empty:Hide()
    end
end

------------------------------------------------------------
-- Rows
------------------------------------------------------------
local function TeacherTooltip(self, c)
    local t = c.t
    local green = c.now + c.later > 0
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(t.name, green and 0.25 or 1, 1, green and 0.25 or 1)
    GameTooltip:AddLine(ProfName(t.key), 0.8, 0.8, 0.8)
    GameTooltip:AddDoubleLine(U.ZoneName(t.map) .. string.format(" (%.1f, %.1f)", t.x, t.y), U.DistText(c.d), 0.7, 0.7, 0.7, 1, 1, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
    if t.max then
        local rk
        for _, k in ipairs(t.ranks) do rk = k end
        GameTooltip:AddDoubleLine(TX("Teaches up to", "Lehrt bis"), t.max .. " (" .. RANK_NAME[rk] .. ")", 1, 0.82, 0, 1, 1, 1)
    else
        GameTooltip:AddLine(TX("Rank not known yet.", "Rang noch nicht bekannt."), 0.7, 0.7, 0.7)
    end
    local pr, need = MyProf(t.key), ns.TrainerNeeds(t.key, t.npc)
    if pr and need > (pr.rank or 0) then
        GameTooltip:AddLine(TX("Probably takes you only from skill %d.", "Nimmt dich wahrscheinlich erst ab Skill %d."):format(need), 1, 0.5, 0.25, true)
    end
    if c.now > 0 then GameTooltip:AddDoubleLine(TX("You can learn now", "Jetzt lernbar"), c.now, 1, 0.82, 0, 0.25, 1, 0.25) end
    if c.later > 0 then GameTooltip:AddDoubleLine(TX("Later", "Später"), c.later, 1, 0.82, 0, 1, 1, 1) end
    if not MyProf(t.key) then
        GameTooltip:AddLine(TX("This character does not have the profession.", "Dieser Charakter hat den Beruf nicht."), 0.7, 0.7, 0.7, true)
    elseif c.now + c.later == 0 and #t.ranks + #t.recipes > 0 then
        GameTooltip:AddLine(TX("Nothing new for you here.", "Hier gibt es nichts Neues für dich."), 0.7, 0.7, 0.7, true)
    end
    if not t.seen then
        GameTooltip:AddLine(TX("Not seen in Forever yet (Classic data).", "In Forever noch nicht gesehen (Classic-Daten)."), 1, 0.5, 0.25, true)
    end
    if t.side == "B" then GameTooltip:AddLine(TX("Neutral", "Neutral"), 0.7, 0.7, 0.7)
    elseif not MySide(t) then GameTooltip:AddLine(TX("Other faction", "Andere Fraktion"), 1, 0.3, 0.3) end
    GameTooltip:AddLine(TX("Click: show what they teach.", "Klick: zeigt, was er lehrt."), 0.5, 0.75, 1, true)
    GameTooltip:AddLine(TX("Right-click or arrow icon: set the arrow.", "Rechtsklick oder Richtungspfeil-Icon: Richtungspfeil setzen."), 0.5, 0.75, 1, true)
    GameTooltip:Show()
end

local function RecipeTooltip(self, d)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not pcall(GameTooltip.SetSpellByID, GameTooltip, d.r[1]) then GameTooltip:SetText(d.name) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
    GameTooltip:AddDoubleLine(TX("Learn at skill", "Lernbar ab Skill"), d.skill, 1, 0.82, 0, 1, 1, 1)
    if d.cost > 0 then GameTooltip:AddDoubleLine(TX("Cost", "Kosten"), FK().Coins(d.cost), 1, 0.82, 0, 1, 1, 1) end
    if d.st == "now" then GameTooltip:AddLine(TX("You can learn it now.", "Kannst du jetzt lernen."), 0.25, 1, 0.25)
    elseif d.st == "have" then GameTooltip:AddLine(TX("You know it already.", "Kennst du schon."), 0.7, 0.7, 0.7) end
    if ns.Chars and ns.Chars.WhoKnows then
        local who = ns.Chars.WhoKnows(d.r[1])
        if who then GameTooltip:AddDoubleLine(TX("Known by", "Kennt"), who, 1, 0.82, 0, 0.25, 1, 0.25) end
    end
    GameTooltip:AddLine(TX("Right-click: arrow to this trainer.", "Rechtsklick: Richtungspfeil zu diesem Lehrer."), 0.5, 0.75, 1, true)
    GameTooltip:Show()
end

local function RowEnter(self)
    local d = self.d
    if not d then return end
    if d.kind == "teacher" then TeacherTooltip(self, d.c)
    elseif d.kind == "recipe" then RecipeTooltip(self, d) end
end

local function RowClick(self, button)
    local d = self.d
    if not d then return end
    if d.kind == "teacher" then
        if button == "RightButton" then ArrowTo(d.c.t); return end
        local now = open[d.c.t.id]
        if now == nil then now = d.c.hits ~= nil end
        open[d.c.t.id] = not now
        Layout(); Fill()
    elseif d.t and button == "RightButton" then
        ArrowTo(d.t)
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
    r.arrow = CreateFrame("Button", nil, r)
    r.arrow:SetSize(16, 16)
    r.arrow:SetPoint("RIGHT", r.dist, "LEFT", -4, 0)
    r.arrow.tex = r.arrow:CreateTexture(nil, "ARTWORK")
    r.arrow.tex:SetAllPoints()
    r.arrow.tex:SetTexture(ARROW_ICON)
    r.arrow:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    r.arrow:SetScript("OnClick", function()
        local d = r.d
        if d and d.kind == "teacher" then ArrowTo(d.c.t) end
    end)
    r.arrow:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(TX("Arrow", "Richtungspfeil"), 1, 1, 1)
        GameTooltip:AddLine(TX("Sets the arrow to this trainer.", "Setzt den Richtungspfeil zu diesem Lehrer."), 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    r.arrow:SetScript("OnLeave", GameTooltip_Hide)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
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
    if not h or h <= 0 then h = H - 190 end
    return math.max(1, math.floor(h / ROW_H))
end

local function StateText(st)
    if st == "have" then return " " .. GREY .. TX("(known)", "(bekannt)") .. "|r" end
    return ""
end

Fill = function()
    local n = NumRows()
    local max = math.max(0, #shown - n)
    if offset > max then offset = max end
    slider:SetMinMaxValues(0, max)
    slider:SetShown(max > 0)
    local pc, px, py = U.PlayerWorld()
    local pm = U.PlayerMap()
    for i = 1, math.max(n, #rows) do
        local row = GetRow(i)
        local d = (i <= n) and shown[offset + i] or nil
        row.d = d
        row.bg:Hide(); row.icon:Hide(); row.arrow:Hide()
        row.left:ClearAllPoints(); row.right:ClearAllPoints()
        row.left:SetText(""); row.right:SetText(""); row.dist:SetText("")
        row.left:SetFontObject("GameFontHighlightSmall")
        if not d then
            row:Hide()
        else
            row:Show()
            if d.kind == "teacher" then
                local c, t = d.c, d.c.t
                row.bg:Show()
                row.left:SetFontObject("GameFontHighlight")
                local unfold = open[t.id]
                if unfold == nil then unfold = c.hits ~= nil end
                row.icon:Show()
                row.icon:SetTexture(FK().ProfIcon(t.key) or 134400)
                row.icon:SetPoint("LEFT", 16, 0)
                row.arrow:Show()
                row.right:SetPoint("RIGHT", row.arrow, "LEFT", -6, 0)
                row.right:SetText((c.now > 0 and (GREEN .. c.now .. TX(" new", " neu") .. "|r  ") or "")
                    .. (t.max and (GREY .. TX("up to ", "bis ") .. t.max .. "|r") or ""))
                row.left:SetPoint("LEFT", 34, 0)
                row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
                local sub = "  " .. GREY .. ProfName(t.key) .. "|r"
                if pm and t.map ~= pm then sub = sub .. "  |cff707070" .. U.ZoneName(t.map) .. "|r" end
                row.left:SetText((c.now + c.later > 0 and GREEN or GREY) .. t.name .. "|r" .. sub)
                if not row.fold then
                    row.fold = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                    row.fold:SetPoint("LEFT", 4, 0)
                end
                row.fold:SetText(GREY .. (unfold and "-" or "+") .. "|r")
                c.d = U.Dist(t, pc, px, py)
                row.dist:SetText(U.DistText(c.d))
            elseif d.kind == "rank" then
                local req = RANK_REQ[d.rk]
                row.right:SetPoint("RIGHT", -4, 0)
                if req then
                    local lv = D.PROFS[d.t.key].gather and req[3] or req[2]
                    row.right:SetText(GREY .. "Skill " .. req[1] .. (lv > 0 and (", " .. TX("level ", "Stufe ") .. lv) or "") .. "|r")
                end
                row.left:SetPoint("LEFT", 34, 0)
                row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
                row.left:SetText((d.st == "now" and GREEN or (d.st == "later" and GOLD or GREY))
                    .. TX("Rank: ", "Rang: ") .. RANK_NAME[d.rk] .. " (" .. TX("up to ", "bis ") .. RANK_MAX[d.rk] .. ")|r" .. StateText(d.st))
            elseif d.kind == "recipe" then
                row.icon:Show()
                row.icon:SetTexture(FK().ItemIcon and FK().ItemIcon(d.r[4]) or U.ItemIcon(d.r[4]))
                row.icon:SetPoint("LEFT", 34, 0)
                row.right:SetPoint("RIGHT", -4, 0)
                row.right:SetText((d.st == "later" and ORANGE or GREY) .. "Skill " .. d.skill .. "|r"
                    .. (d.cost > 0 and ("  " .. FK().Coins(d.cost)) or ""))
                row.left:SetPoint("LEFT", 52, 0)
                row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
                row.left:SetText((d.st == "now" and GREEN or (d.st == "later" and "|cffffffff" or GREY)) .. d.name .. "|r" .. StateText(d.st))
            else
                row.left:SetPoint("LEFT", 34, 0)
                row.left:SetPoint("RIGHT", -4, 0)
                row.left:SetText(d.text)
            end
        end
        if row.fold then row.fold:SetShown(d ~= nil and d.kind == "teacher") end
    end
    slider:SetValue(offset)
end

local function UpdateButtons()
    local s = S()
    for _, b in ipairs(rangeBtns) do b:SetOn((s.teachRange or "near") == b.v and not needle) end
    facBtn:SetOn(s.teachFaction ~= false)
    mineBtn:SetOn(s.teachMine and not picked and true or false)
    for _, b in ipairs(profBtns) do
        b.tex:SetTexture(FK().ProfIcon(b.key) or 134400)
        b.edge:SetShown(picked == b.key)
        local dim = picked and picked ~= b.key or (not picked and s.teachMine and not MyProf(b.key))
        b.tex:SetDesaturated(dim and true or false)
        b:SetAlpha(dim and 0.5 or 1)
    end
end

-- keep: same place in the list (after a lesson), else from the top
Refresh = function(keep)
    if not f:IsShown() then return end
    if not keep then offset = 0 end
    UpdateButtons()
    Layout()
    Fill()
end
M.Refresh = function() M.Dirty(); Refresh(true) end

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

-- distances while you walk
local tick = 0
f:SetScript("OnUpdate", function(_, el)
    tick = tick + el
    if tick < 1 then return end
    tick = 0
    Fill()
end)

local ev = CreateFrame("Frame")
for _, e in ipairs({ "ZONE_CHANGED_NEW_AREA", "TRAINER_CLOSED", "SKILL_LINES_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
local waiting
ev:SetScript("OnEvent", function(_, event)
    if event == "ZONE_CHANGED_NEW_AREA" then Refresh(); return end
    M.Dirty()
    -- Fieldkit reads your professions first, then the list
    if waiting or not f:IsShown() then return end
    waiting = true
    C_Timer.After(1, function() waiting = nil; knownAt = -100; Refresh(true) end)
end)

f:SetScript("OnShow", function()
    f:Raise()
    local p = S().teachPos
    if ns.Cascade and ns.Cascade(f) then p = nil end
    if p then
        f:ClearAllPoints()
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    end
    knownAt = -100
    M.Dirty()
    Refresh()
end)

function M.Toggle()
    if f:IsShown() then f:Hide() else f:Show() end
end
function M.Show() f:Show() end
function M.Search(text) f:Show(); search:SetText(text or "") end
