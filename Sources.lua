-- Fieldkit [Forever] - where a recipe comes from (10 Dec 2026, Andreas): a click on a
-- source chip (Learn tab, recipe book) opens a list window with every trainer, vendor,
-- drop or quest, grouped by zone, nearest first; a click on a line sets the Arrow.
-- License: GPL-3.0-or-later.

local ADDON, ns = ...

local function T(k, d) return (ns.L and ns.L[k]) or d end



-- trainer recipes by spell, per profession (built once, the data is fixed)
local byspell = {}
local function TrainerRecipe(key, id)
    local TD = ns.TrainerData
    local p = TD and TD.profs and TD.profs[key]
    if not p then return nil end
    if not byspell[key] then
        local m = {}
        for _, r in ipairs(p.recipes or {}) do m[r[1]] = r end
        byspell[key] = m
    end
    return byspell[key][id]
end

local function DataEntry(key, id)
    local p = ns.RecipeData and ns.RecipeData.profs and ns.RecipeData.profs[key]
    return p and p[id]
end

local function QuestTitle(id, fallback)
    if not id or id == 0 then return fallback or "?" end
    local q = C_QuestLog
    if q and q.GetTitleForQuestID then
        local ok, t = pcall(q.GetTitleForQuestID, id)
        if ok and t and t ~= "" then return t end
        if q.RequestLoadQuestByID then pcall(q.RequestLoadQuestByID, id) end
    end
    return fallback or ("Quest " .. id)
end
ns.QuestTitle = QuestTitle

-- "done", "log" (in the quest log) or "open"
local function QuestState(id)
    local q = C_QuestLog
    local fn = (q and q.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    if fn then
        local ok, done = pcall(fn, id)
        if ok and done then return "done" end
    end
    if q and q.GetLogIndexForQuestID then
        local ok, i = pcall(q.GetLogIndexForQuestID, id)
        if ok and i and i > 0 then return "log" end
    end
    return "open"
end

local function Way(w, pname, icon, title)
    if not w then return nil end
    w.prof = pname; w.icon = icon; w.title = title
    return w
end

-- entries grouped by zone, in the order of the (already sorted) list
local function Grouped(list)
    local out, groups, order = {}, {}, {}
    for _, e in ipairs(list) do
        local z = e.zone or "?"
        if not groups[z] then groups[z] = {}; order[#order + 1] = z end
        local g = groups[z]
        g[#g + 1] = e
    end
    for _, z in ipairs(order) do
        out[#out + 1] = { head = true, text = z }
        for _, e in ipairs(groups[z]) do out[#out + 1] = e end
    end
    return out
end

-- everything Fieldkit knows about where to get a recipe, for my faction
local function Collect(key, id, name)
    local S = ns.Src
    local char = S.Char()
    local fac = S.Faction()
    local pr = char and char.profs and char.profs[key]
    local pname = pr and pr.name or key
    local icon = S.ProfIcon(key)
    local tr, e = TrainerRecipe(key, id), DataEntry(key, id)
    if not tr and not e then return nil end
    local src = { learnAt = nil, cost = nil, est = false }

    -- trainers: the ones Fieldkit saw teaching it, then the data
    local seenSkill, seenCost, ids = ns.SeenAtTrainers(id)
    if tr then
        for _, tid in ipairs(fac == "H" and tr[8] or tr[7]) do ids[#ids + 1] = tid end
    elseif e and (e[14] or ""):find("T", 1, true) then
        local TD = ns.TrainerData
        for _, t in ipairs(TD and TD.profs[key] and TD.profs[key].trainers or {}) do
            local info = TD.trainers[t[1]]
            if info and (info[5] == fac or info[5] == "B") then ids[#ids + 1] = info[6] and t[1] or -t[1] end
        end
    end
    src.learnAt = seenSkill or (tr and tr[2]) or (e and e[9])
    src.est = not seenSkill and tr and tr[10] == 1 or false
    src.cost = seenCost or (tr and tr[3])
    if #ids > 0 then
        local my = ns.FK and ns.FK.Char and ns.FK.Char()
        my = my and my.profs and my.profs[key]
        local pick = S.PickTrainers(ns.WhoTeaches(key, id, ids, src.learnAt), 999, key, math.max(my and my.rank or 0, src.learnAt or 0), id)
        local list = {}
        for _, p in ipairs(pick) do
            local t = ns.TrainerData and ns.TrainerData.trainers[p.id]
            list[#list + 1] = {
                zone = S.ZoneName(p.way.map, t and t[7]), short = p.way.name,
                text = p.way.name .. string.format("  |cff999999(%.0f, %.0f)|r", p.way.x, p.way.y),
                right = p.seen and "" or ("|cff999999" .. T("NOT_CONFIRMED_SHORT", "(not confirmed)") .. "|r"),
                way = Way(p.way, pname, icon, nil),
            }
        end
        if #list > 0 then src.T = list end
    end

    if e then
        -- quests
        local q = e[19]
        if q then
            local list = {}
            for i = 1, #q, 3 do
                local side = q[i + 2]
                if side == fac or side == "B" then
                    local qid = q[i]
                    local st = QuestState(qid)
                    list[#list + 1] = {
                        qid = qid,
                        text = QuestTitle(qid, q[i + 1]),
                        right = st == "done" and ("|cff40ff40" .. T("SRC_Q_DONE", "done") .. "|r")
                            or (st == "log" and ("|cffffd100" .. T("SRC_Q_LOG", "in your log") .. "|r")
                            or ("|cff999999" .. T("SRC_Q_OPEN", "open") .. "|r")),
                        side = side,
                    }
                end
            end
            if #list > 0 then src.Q = list end
        end
        -- vendors
        local v = e[15]
        if v then
            local list = {}
            for i = 1, #v, 4 do
                local n = ns.RecipeData.npcs[v[i]]
                local side = n and n[5] or "B"
                if side == fac or side == "B" then
                    local w = S.VendorWay(v[i])
                    local note = ""
                    if v[i + 2] > 0 then note = "  |cffff8040" .. T("SRC_LIMITED", "limited stock") .. "|r" end
                    if v[i + 3] == 0 then note = note .. "  |cff999999" .. T("SRC_UNCONF", "not seen in Forever yet") .. "|r" end
                    list[#list + 1] = {
                        zone = S.ZoneName(n and n[2], n and n[7]), short = (n and n[1] or ("NPC " .. v[i])) .. note,
                        text = (n and n[1] or ("NPC " .. v[i])) .. (n and string.format("  |cff999999(%.0f, %.0f)|r", n[3], n[4]) or "") .. note,
                        right = S.Money(v[i + 1]),
                        way = Way(w, pname, icon, T("CHIP_VENDOR", "Vendor")),
                        score = S.WayScore(w) + (v[i + 3] == 0 and 300 or 0),
                    }
                end
            end
            table.sort(list, function(a, b) return a.score < b.score end)
            if #list > 0 then src.V = list end
        end
        -- drops: creatures, world drop, chests
        local d, world, objs = e[16], e[17], e[18]
        if d or world or objs then
            local list = {}
            for i = 1, (d and #d or 0), 2 do
                local c = ns.RecipeData.creatures and ns.RecipeData.creatures[d[i]]
                local w = S.CreatureWay(d[i])
                local lv = c and c[5] and c[5] > 0 and (c[5] == c[6] and tostring(c[5]) or (c[5] .. "-" .. c[6])) or nil
                list[#list + 1] = {
                    zone = w and S.ZoneName(w.map) or T("SRC_NOPOS", "no position known"),
                    text = (c and c[1] or ("NPC " .. d[i])) .. (lv and ("  |cff999999" .. T("SRC_LEVEL", "level %s"):format(lv) .. "|r") or ""),
                    right = S.Chance(d[i + 1]),
                    way = Way(w, pname, icon, T("CHIP_DROP", "Drop")),
                    score = (w and S.WayScore(w) or 2e9) - (d[i + 1] or 0) * 50,
                }
            end
            table.sort(list, function(a, b) return a.score < b.score end)
            if world then
                list[#list + 1] = { zone = T("SRC_WORLDHEAD", "World drop"),
                    text = T("SRC_WORLD", "World drop: creatures of level %d to %d"):format(world[1], world[2]), right = "" }
            end
            for _, o in ipairs(objs or {}) do
                list[#list + 1] = { zone = T("CHIP_OBJECT", "Chest"), text = o, right = "" }
            end
            if #list > 0 then src.D = list end
        end
    end
    return src
end

------------------------------------------------------------
-- the list window
------------------------------------------------------------
local win

local function RowOnEnter(self)
    local e = self.e
    if not e or e.head then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText((e.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")), 1, 1, 1, 1, true)
    if e.qid then
        GameTooltip:AddLine(T("SRC_Q_ID", "Quest ID %d"):format(e.qid), 0.6, 0.6, 0.6)
        if e.side ~= "B" then
            GameTooltip:AddLine(e.side == "H" and T("FACTION_H", "Horde only") or T("FACTION_A", "Alliance only"), 0.6, 0.6, 0.6)
        end
        GameTooltip:AddLine(T("SRC_Q_GIVER", "Quest giver not in Fieldkit's data yet."), 0.6, 0.6, 0.6, true)
    end
    if e.way then GameTooltip:AddLine(T("SRC_ROW_HINT", "Click: Arrow to this one."), 0.5, 0.75, 1, true) end
    GameTooltip:Show()
end

local function RowOnClick(self, button)
    local e = self.e
    if not e or e.head then return end
    if button == "RightButton" then ns.Src.ClearWaypoint(); return end
    if e.way then ns.Src.SetWaypoint(e.way) end
end

local function GetRow(i)
    local r = win.rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, win.content)
    r:SetHeight(18)
    r:SetPoint("LEFT", win.content, "LEFT", 0, 0)
    r:SetPoint("RIGHT", win.content, "RIGHT", 0, 0)
    r.hl = r:CreateTexture(nil, "HIGHLIGHT")
    r.hl:SetAllPoints()
    r.hl:SetColorTexture(1, 1, 1, 0.08)
    r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.left:SetPoint("LEFT", 4, 0)
    r.left:SetJustifyH("LEFT")
    r.left:SetWordWrap(false)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -4, 0)
    r.right:SetJustifyH("RIGHT")
    r.left:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnEnter", RowOnEnter)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnClick", RowOnClick)
    win.rows[i] = r
    return r
end

local function MakeWin()
    if win then return win end
    local ok, f = pcall(CreateFrame, "Frame", "FieldkitSourceWindow", UIParent, "BasicFrameTemplateWithInset")
    if not ok or not f then
        f = CreateFrame("Frame", "FieldkitSourceWindow", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        if f.SetBackdrop then
            f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
                tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
        end
    end
    win = f
    f:SetSize(380, 400)
    f:SetFrameStrata("HIGH")
    -- 13 Dec 2026: opened last = on top (also above the recipe book)
    f:SetToplevel(true)
    if not f.fkRaise then f.fkRaise = true; f:HookScript("OnShow", function(self) self:Raise() end) end
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if not f.CloseButton then
        f.CloseButton = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        f.CloseButton:SetPoint("TOPRIGHT", -2, -2)
    end
    if ns.HomeButton then
        local home = ns.HomeButton(f, 16)
        home:SetFrameLevel(f.CloseButton:GetFrameLevel() + 1)
        home:SetPoint("RIGHT", f.CloseButton, "LEFT", -2, 0)
    end
    f.head = f.TitleText or f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    if not f.TitleText then f.head:SetPoint("TOP", 0, -8) end
    f.sub = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.sub:SetPoint("TOPLEFT", 14, -32)
    f.sub:SetPoint("RIGHT", -14, 0)
    f.sub:SetJustifyH("LEFT")
    local sc = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    sc:SetPoint("TOPLEFT", 10, -52)
    sc:SetPoint("BOTTOMRIGHT", -30, 10)
    f.content = CreateFrame("Frame", nil, sc)
    f.content:SetSize(330, 10)
    sc:SetScrollChild(f.content)
    sc:SetScript("OnSizeChanged", function(self, w) if w and w > 0 then f.content:SetWidth(w) end end)
    f.scroll = sc
    f.rows = {}
    tinsert(UISpecialFrames, "FieldkitSourceWindow")
    f:Hide()
    return f
end

local TITLE = { T = { "SRC_WIN_T", "Trainers" }, Q = { "SRC_WIN_Q", "Quests" }, V = { "SRC_WIN_V", "Vendors" }, D = { "SRC_WIN_D", "Drops" } }

-- distance in yards (or meters, as the Arrow) from the score of a way; other continent or unknown
local function DistText(d)
    if not d or d >= 1e7 then return "" end
    if d >= 1e6 then return "|cff999999" .. T("SRC_OTHER_CONT", "other continent") .. "|r" end
    local S = FieldkitDB and FieldkitDB.settings
    if S and S.units == "m" then
        local m = d * 0.9144
        if m >= 1000 then
            local t = string.format("%.1f km", m / 1000)
            if GetLocale() == "deDE" then t = t:gsub("%.", ",") end
            return t
        end
        return math.floor(m + 0.5) .. " m"
    end
    return math.floor(d + 0.5) .. " yd"
end

-- one list, nearest first, with the distance (11 Dec 2026, Andreas: buttons on the recipe page)
local function Nearest(list)
    local out = {}
    for _, e in ipairs(list or {}) do
        local c = {}
        for k, v in pairs(e) do c[k] = v end
        c.dist = e.way and ns.Src.WayScore(e.way) or 1e9
        out[#out + 1] = c
    end
    table.sort(out, function(a, b)
        if a.dist ~= b.dist then return a.dist < b.dist end
        return (a.short or a.text) < (b.short or b.text)
    end)
    for _, e in ipairs(out) do
        e.text = (e.short or e.text) .. "  |cff999999" .. (e.zone or "") .. "|r"
        local d = DistText(e.dist)
        e.right = (e.right and e.right ~= "") and (d .. "   " .. e.right) or d
    end
    return out
end

local function Fillwin(kind, src, recipe, near)
    local f = MakeWin()
    f.kind = kind
    f.head:SetText(T(TITLE[kind][1], TITLE[kind][2]) .. ": " .. (recipe or ""))
    local sub = {}
    if src.learnAt then
        sub[#sub + 1] = (src.est and T("LEARN_ABOUT", "about %d"):format(src.learnAt) or T("SRC_LEARNAT", "Learn at skill %d"):format(src.learnAt))
    end
    if kind == "T" and src.cost then sub[#sub + 1] = T("LEARN_COST", "Cost") .. " " .. ns.Src.Money(src.cost) end
    if kind == "Q" then sub[#sub + 1] = T("SRC_Q_SUB", "Quest reward") end
    if src.subText then sub[#sub + 1] = src.subText end
    f.sub:SetText(table.concat(sub, "   "))
    local list = kind == "Q" and src.Q or (near and Nearest(src[kind]) or Grouped(src[kind] or {}))
    local y = 0
    for i, e in ipairs(list) do
        local r = GetRow(i)
        r.e = e
        if e.head and i > 1 then y = y + 6 end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", f.content, "TOPLEFT", 0, -y)
        r:SetPoint("RIGHT", f.content, "RIGHT", 0, 0)
        if e.head then
            r.left:SetText("|cffffd100" .. e.text .. "|r")
            r.right:SetText("")
            r.hl:Hide()
        else
            r.left:SetText("   " .. e.text)
            r.right:SetText(e.right or "")
            r.hl:Show()
        end
        y = y + 18
        r:Show()
    end
    for i = #list + 1, #f.rows do f.rows[i]:Hide() end
    f.content:SetHeight(math.max(10, y))
    f.scroll:SetVerticalScroll(0)
    if not f.placed then f:SetPoint("CENTER", UIParent, "CENTER", 200, 0); f.placed = true end
    f:Show()
end

------------------------------------------------------------
-- opened from the source chips (Learn tab, recipe book)
------------------------------------------------------------
local KIND = { T = "T", Q = "Q", V = "V", D = "D", O = "D" }

-- already open: it stays where it is. Over a Fieldkit window: below its title bar (15 Dec 2026),
-- else beside the window it was opened from
local function PlaceWin(f, anchor)
    if ns.ChildOf then ns.ChildOf(f, anchor) end
    if f:IsShown() then return end
    if ns.Cascade and ns.Cascade(f) then
        f.placed = true
    elseif anchor then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 4, 0)
        f.placed = true
    end
end

-- returns true when a list was opened (false: nothing to list, the caller sets the Arrow)
local function Open(key, spell, kind, anchor)
    kind = KIND[kind]
    if not (key and spell and kind and ns.Src) then return false end
    local name = ns.Src.SpellName and ns.Src.SpellName(spell)
    local e = DataEntry(key, spell)
    name = (name and name ~= "") and name or (e and e[1]) or ("#" .. spell)
    local src = Collect(key, spell, name)
    if not (src and src[kind]) then return false end
    local f = MakeWin()
    if f:IsShown() and f.kind == kind and f.spell == spell then f:Hide(); return true end
    PlaceWin(f, anchor)
    f.spell, f.near = spell, nil
    Fillwin(kind, src, name)
    return true
end

-- opened from the Vendor and Trainer buttons on the recipe page: nearest first, no zone groups
local function OpenNear(key, spell, kind, anchor)
    if not (key and spell and (kind == "T" or kind == "V") and ns.Src) then return false end
    local name = ns.Src.SpellName and ns.Src.SpellName(spell)
    local e = DataEntry(key, spell)
    name = (name and name ~= "") and name or (e and e[1]) or ("#" .. spell)
    local src = Collect(key, spell, name)
    if not (src and src[kind]) then return false end
    local f = MakeWin()
    if f:IsShown() and f.kind == kind and f.spell == spell and f.near then f:Hide(); return true end
    PlaceWin(f, anchor)
    f.spell, f.near = spell, true
    Fillwin(kind, src, name, true)
    return true
end

------------------------------------------------------------
-- every trainer of a profession (11 Dec 2026, Andreas): for characters who do not have the
-- profession yet. Opened from the "Trainers" button in the recipe book and by /fk lehrer.
------------------------------------------------------------
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end

local function ProfName(key)
    local p = ns.Data and ns.Data.PROFS and ns.Data.PROFS[key]
    local n = p and p.spell and ns.Src.SpellName and ns.Src.SpellName(p.spell)
    if n and n ~= "" then return n end
    return p and p.names and (DE and p.names[2] or p.names[1]) or key
end

-- { entries } nearest first, my faction; trainers seen in the game for this profession count too
local function ProfTrainers(key)
    local S = ns.Src
    local TD = ns.TrainerData
    if not (S and TD and TD.profs and TD.profs[key]) then return {} end
    local fac = S.Faction()
    local ids, maxOf, have = {}, {}, {}
    for _, t in ipairs(TD.profs[key].trainers or {}) do
        local info = TD.trainers[t[1]]
        if info and (info[5] == fac or info[5] == "B") then
            ids[#ids + 1] = info[6] and t[1] or -t[1]
            maxOf[t[1]] = t[2]
            have[t[1]] = true
        end
    end
    for id, seen in pairs(ns.DB.TrainerVisits()) do
        if not have[id] and seen.shown and seen.shown[key] and (not seen.side or seen.side == fac) then
            ids[#ids + 1] = id; have[id] = true
        end
    end
    local out = {}
    local my = ns.FK and ns.FK.Char and ns.FK.Char()
    my = my and my.profs and my.profs[key]
    for _, p in ipairs(S.PickTrainers(ids, 999, key, my and my.rank or 0)) do
        local t = TD.trainers[p.id]
        local mx = maxOf[p.id]
        out[#out + 1] = {
            zone = S.ZoneName(p.way.map, t and t[7]), short = p.way.name,
            text = p.way.name,
            right = (mx and mx > 0) and ("|cff999999" .. TX("up to ", "bis ") .. mx .. "|r") or "",
            way = Way(p.way, ProfName(key), S.ProfIcon(key), nil),
        }
    end
    return out
end

local function OpenProf(key, anchor)
    if not (key and ns.Src) then return false end
    local list = ProfTrainers(key)
    local f = MakeWin()
    if f:IsShown() and f.kind == "T" and f.spell == "prof:" .. key then f:Hide(); return true end
    PlaceWin(f, anchor)
    f.spell, f.near = "prof:" .. key, true
    local src = { T = list, subText = #list > 0 and TX("Nearest first. Click: Arrow.", "Nächster zuerst. Klick: Richtungspfeil.")
        or TX("No trainer known for your faction.", "Kein Lehrer für deine Fraktion bekannt.") }
    Fillwin("T", src, ProfName(key), true)
    return true
end

-- /fk lehrer <profession>: Arrow to the nearest trainer
local function FindProf(word)
    word = (word or ""):lower()
    if word == "" then return nil end
    for _, key in ipairs(ns.Data.ORDER) do
        local p = ns.Data.PROFS[key]
        local names = { key, ProfName(key):lower() }
        for _, n in ipairs(p and p.names or {}) do names[#names + 1] = n:lower() end
        for _, n in ipairs(names) do
            if n:sub(1, #word) == word then return key end
        end
    end
end

local function TrainerCommand(word)
    local S = ns.Src
    local key = FindProf(word)
    if not key then
        local names = {}
        for _, k in ipairs(ns.Data.ORDER) do names[#names + 1] = ProfName(k) end
        S.Print(TX("Which profession? /fk trainer <profession>, e.g. /fk trainer alchemy. ",
            "Welcher Beruf? /fk lehrer <Beruf>, z. B. /fk lehrer alchemie. ") .. table.concat(names, ", "))
        return
    end
    local list = ProfTrainers(key)
    local e = list[1]
    if not (e and e.way) then
        S.Print(TX("No %s trainer known for your faction.", "Kein Lehrer für %s für deine Fraktion bekannt."):format(ProfName(key)))
        return
    end
    S.SetWaypoint(e.way)
    S.Print(TX("Arrow to %s (%s), %s trainer.", "Richtungspfeil zu %s (%s), Lehrer für %s."):format(e.short, e.zone or "?", ProfName(key)))
end

ns.Sources = { Open = Open, OpenNear = OpenNear, Collect = Collect, OpenProf = OpenProf, TrainerCommand = TrainerCommand }
