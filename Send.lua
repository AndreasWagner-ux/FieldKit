-- Fieldkit [Forever] - send list (20 Dec 2026, Andreas): what in my bags is useful for my other characters.
-- In "Professions of all characters" a letter at a profession says: send this character everything for
-- it. At the mailbox and beside the bags a small window then lists, per character, what fits. A click
-- puts it into a letter with the right name; sending is always your own click.
-- "Useful" does not look at the skill: every material of the profession, also for recipes it learns
-- much later, ore and cloth counted through bars and bolts.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local M = {}
ns.Send = M

local W, ROW_H, MAX_ROWS = 330, 18, 24
local GOLD, GREY = "|cffffd100", "|cff9d9d9d"
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end
local function FK() return ns.FK end
local function S() return FieldkitDB.settings end
local function Chars() return (FieldkitDB and FieldkitDB.chars) or {} end
local function MyKey() return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?") end
local MAIL_ICON = "Interface\\Minimap\\Tracking\\Mailbox"
M.ICON = MAIL_ICON

------------------------------------------------------------
-- The choice: only professions that make something from materials
------------------------------------------------------------
local CRAFT = { "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring", "cooking", "firstaid" }
local isCraft = {}
for _, k in ipairs(CRAFT) do isCraft[k] = true end
function M.Can(key) return isCraft[key] or false end

-- professions of a character that can get materials
local function Crafts(c)
    local out = {}
    for _, k in ipairs(CRAFT) do if c and c.profs and c.profs[k] then out[#out + 1] = k end end
    return out
end
function M.IsOn(ck, key)
    local c = Chars()[ck]
    return c and c.send and c.send[key] and c.profs and c.profs[key] and true or false
end
-- all of its professions: "all", "some", "none" or nil (nothing to choose)
function M.State(ck)
    local keys = Crafts(Chars()[ck])
    if #keys == 0 then return nil end
    local n = 0
    for _, k in ipairs(keys) do if M.IsOn(ck, k) then n = n + 1 end end
    return n == 0 and "none" or n == #keys and "all" or "some"
end
function M.Toggle(ck, key)
    local c = Chars()[ck]
    if not c then return end
    c.send = c.send or {}
    if key then
        c.send[key] = (not c.send[key]) or nil
    else
        local on = M.State(ck) ~= "all"
        for _, k in ipairs(Crafts(c)) do c.send[k] = on or nil end
    end
    M.Refresh()
end

------------------------------------------------------------
-- Which profession needs an item, and for how many recipes
------------------------------------------------------------
-- what is gathered always belongs to the profession it is gathered for
local GATHERED = { herbalism = "alchemy", mining = "blacksmithing", skinning = "leatherworking", fishing = "cooking" }
local CLOTH = { [2589] = true, [2592] = true, [4306] = true, [4338] = true, [14047] = true }
local recs = {} -- item -> { [profession] = { { spell, skill, direct }, ... } }
local uses -- item -> { [profession] = number of recipes, main = { [profession] = true } }
local function Uses(id)
    if not uses then
        uses = {}
        local profs = ns.RecipeData.profs
        for _, key in ipairs(CRAFT) do
            -- what its own recipes and smelting make: bolts, bars, cured leather
            local made = {}
            for _, k in ipairs({ key, "mining" }) do
                for _, e in pairs(profs[k] or {}) do
                    if e[2] and e[2] > 0 and e[11] then made[e[2]] = made[e[2]] or e[11] end
                end
            end
            for spell, e in pairs(profs[key] or {}) do
                local seen = {}
                local function Add(mats, deep)
                    for i = 1, #(mats or {}), 2 do
                        local m = mats[i]
                        if not seen[m] then
                            seen[m] = true
                            uses[m] = uses[m] or {}
                            uses[m][key] = (uses[m][key] or 0) + 1
                            recs[m] = recs[m] or {}
                            recs[m][key] = recs[m][key] or {}
                            table.insert(recs[m][key], { spell, e[9] or 0, deep == 1 })
                            if deep < 4 then Add(made[m], deep + 1) end
                        end
                    end
                end
                Add(e[11], 1)
            end
        end
        for item, g in pairs(ns.GATHER or {}) do
            local to = GATHERED[g[1]]
            if to then
                uses[item] = uses[item] or {}
                uses[item][to] = uses[item][to] or 0
            end
        end
        for item, u in pairs(uses) do
            local top, main = 0, {}
            for _, n in pairs(u) do top = math.max(top, n) end
            for key, n in pairs(u) do if n > 0 and n * 3 >= top then main[key] = true end end
            local g = ns.GATHER and ns.GATHER[item]
            if g and GATHERED[g[1]] then main[GATHERED[g[1]]] = true end
            if CLOTH[item] and u.firstaid then main.firstaid = true end -- bandages are made of nothing else
            u.main = main
        end
    end
    return uses[id]
end
M.Uses = Uses

-- Potions, elixirs, food and drink are needed for some recipes, but most people use them up
-- themselves: they never go into a letter on their own (20 Dec 2026). Raw fish can be eaten too,
-- but it is caught for cooking, so what is gathered stays a material.
local CONSUMABLE = 0
local isDrink = {}
local function Drink(id)
    if ns.GATHER and ns.GATHER[id] then return false end
    if isDrink[id] == nil then
        local get = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
        local class = get and select(6, get(id))
        if class == nil then return false end -- not known yet, ask again
        isDrink[id] = class == CONSUMABLE
    end
    return isDrink[id]
end

-- names of the recipes: those nearest to the skill of the character, sorted by skill
local SHOW = 6
local function RecipeNames(id, key, rank)
    local all, seen = {}, {}
    for _, r in ipairs(recs[id] and recs[id][key] or {}) do
        local n = FK().SpellName(r[1])
        if n and n ~= "" and not seen[n] then
            seen[n] = true
            all[#all + 1] = { n, r[2], r[3], math.abs(r[2] - (rank or 0)) }
        end
    end
    table.sort(all, function(a, b)
        if a[3] ~= b[3] then return a[3] end -- used directly before used through bars and bolts
        if a[4] ~= b[4] then return a[4] < b[4] end
        return a[1] < b[1]
    end)
    local out = {}
    for i = 1, math.min(SHOW, #all) do out[i] = all[i] end
    table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
    return out, #all - #out
end

------------------------------------------------------------
-- The bags (what lies in the letter already does not count)
------------------------------------------------------------
local atMail = false
local function Bags()
    local C, items, order = C_Container, {}, {}
    if not (C and C.GetContainerNumSlots) then return items, order end
    for bag = 0, ns.LAST_BAG do
        for slot = 1, C.GetContainerNumSlots(bag) or 0 do
            local info = C.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id and not info.isBound and not (atMail and info.isLocked) and Uses(id) then
                local it = items[id]
                if not it then it = { id = id, n = 0, stacks = {} }; items[id] = it; order[#order + 1] = it end
                it.n = it.n + (info.stackCount or 1)
                it.stacks[#it.stacks + 1] = { bag, slot }
            end
        end
    end
    return items, order
end

-- name for the letter: Forever characters have a surname
local function FullName(ck)
    local info = Chars()[ck] and Chars()[ck].info or {}
    return (ck:match("^(.-)%-") or ck) .. (info.surname and (" " .. info.surname) or "")
end
local function ShortName(ck) return (ck:match("^(.-)%-") or ck) end

-- characters a letter can reach: not me, my side, my realm, with something chosen
local function Targets()
    local me, out = MyKey(), {}
    local realm, side = me:match("%-(.*)$"), UnitFactionGroup("player")
    for ck, c in pairs(Chars()) do
        local f = c.info and c.info.faction
        if ck ~= me and not c.hidden and ck:match("%-(.*)$") == realm and (not f or f == side) then
            local keys = {}
            for _, k in ipairs(CRAFT) do if M.IsOn(ck, k) then keys[#keys + 1] = k end end
            if #keys > 0 then out[#out + 1] = { ck = ck, keys = keys } end
        end
    end
    table.sort(out, function(a, b) return a.ck < b.ck end)
    return out
end

-- { ck, keys, main = { item, ... }, also = { item, ... } } for every character something fits
local function Build()
    local _, order = Bags()
    for _, it in ipairs(order) do
        it.name = FK().ItemName(it.id) or ("Item " .. it.id)
        it.to = {}
    end
    table.sort(order, function(a, b) return a.name < b.name end)
    local out = {}
    for _, t in ipairs(Targets()) do
        t.main, t.also = {}, {}
        for _, it in ipairs(order) do
            local u = Uses(it.id)
            local fit, main = {}, false
            for _, k in ipairs(t.keys) do
                if u[k] then
                    fit[#fit + 1] = k
                    if u.main[k] and not Drink(it.id) then main = true end
                end
            end
            if #fit > 0 then
                local l = main and t.main or t.also
                l[#l + 1] = { it = it, fit = fit, also = not main }
                it.to[#it.to + 1] = t.ck
            end
        end
        if #t.main + #t.also > 0 then out[#out + 1] = t end
    end
    return out
end

-- do I need it myself, for a profession of this character?
local function Mine(id)
    local c, u = FK().Char(), Uses(id)
    for k in pairs(c and c.profs or {}) do if u and u.main[k] then return true end end
    return false
end

------------------------------------------------------------
-- Into the letter
------------------------------------------------------------
local MAX = ATTACHMENTS_MAX_SEND or 12
local function Free()
    for i = 1, MAX do if not HasSendMailItem(i) then return i end end
end
local function Attach(ck, list)
    local C = C_Container
    local box, name = _G.SendMailNameEditBox, FullName(ck)
    if not (atMail and box and HasSendMailItem and C and C.PickupContainerItem) then return end
    local any = false
    for i = 1, MAX do if HasSendMailItem(i) then any = true end end
    local now = box:GetText() or ""
    if any and now ~= "" and now ~= name then
        FK().Print(TX("There is already something for %s in the letter. Send it first.",
            "Im Brief liegt schon etwas für %s. Schick ihn zuerst ab."):format(now))
        return
    end
    if _G.SendMailFrame and not SendMailFrame:IsVisible() and MailFrameTab_OnClick then MailFrameTab_OnClick(nil, 2) end
    box:SetText(name)
    if CursorHasItem and CursorHasItem() then ClearCursor() end
    local full = false
    for _, e in ipairs(list) do
        for _, st in ipairs(e.it.stacks) do
            local info = C.GetContainerItemInfo(st[1], st[2])
            if info and info.itemID == e.it.id and not info.isLocked then
                local i = Free()
                if not i then full = true break end
                C.PickupContainerItem(st[1], st[2])
                ClickSendMailItemButton(i)
                if CursorHasItem and CursorHasItem() then ClearCursor() end -- it did not go in
            end
        end
        if full then break end
    end
    if full then
        FK().Print(TX("The letter is full (%d stacks). Send it, then click again for the rest.",
            "Der Brief ist voll (%d Stapel). Schick ihn ab und klicke dann noch einmal für den Rest."):format(MAX))
    end
    C_Timer.After(0.3, M.Refresh)
end

------------------------------------------------------------
-- The window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitSend", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
f:SetSize(W, 100)
f:SetFrameStrata("HIGH")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:EnableMouseWheel(true)
f:RegisterForDrag("LeftButton")
f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
f:SetBackdropColor(0.05, 0.05, 0.05, 0.96)
f:SetBackdropBorderColor(0.6, 0.5, 0.3, 1)
f:Hide()
local mode -- "mail", "bag" or "cmd" (/fk versand)
local closed -- the mode you closed it in; it comes back with the next mailbox or bags
local dragging = false
f:SetScript("OnDragStart", function(self) dragging = true; self:StartMoving() end)
f:SetScript("OnDragStop", function(self)
    dragging = false
    self:StopMovingOrSizing()
    local x, y = self:GetLeft(), self:GetTop()
    if x and y then S()["sendPos" .. (mode == "mail" and "Mail" or "Bag")] = { x, y - UIParent:GetTop() } end
end)

local head = CreateFrame("Button", nil, f)
head:SetPoint("TOPLEFT", 4, -4); head:SetPoint("TOPRIGHT", -26, -4)
head:SetHeight(20)
head:RegisterForDrag("LeftButton")
head:SetScript("OnDragStart", function() f:GetScript("OnDragStart")(f) end)
head:SetScript("OnDragStop", function() f:GetScript("OnDragStop")(f) end)
local title = head:CreateFontString(nil, "OVERLAY", "GameFontNormal")
title:SetPoint("LEFT", 6, 0)
head:SetScript("OnClick", function() S().sendFold = not S().sendFold; M.Refresh() end)
head:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
    GameTooltip:AddLine(TX("Click: fold or unfold. Drag: move.", "Klick: ein- oder ausklappen. Ziehen: verschieben."), 1, 1, 1, true)
    GameTooltip:AddLine(TX("Choose who gets what in \"Professions of all characters\", with the letter at a profession.",
        "Wer was bekommt, wählst du in \"Berufe aller Charakter\" mit dem Brief-Icon an einem Beruf."), 0.5, 0.75, 1, true)
    GameTooltip:Show()
end)
head:SetScript("OnLeave", GameTooltip_Hide)
local x = CreateFrame("Button", nil, f, "UIPanelCloseButton")
x:SetSize(22, 22)
x:SetPoint("TOPRIGHT", -3, -3)
x:SetScript("OnClick", function() closed = mode; f:Hide() end)

local lines, rows, offset = {}, {}, 0
local function Tip(self)
    local d = self.d
    if not (d and d.kind == "item") then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. d.e.it.id) then GameTooltip:SetText(d.e.it.name) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
    local id, u, list, forIt = d.e.it.id, Uses(d.e.it.id), {}, {}
    -- what this character needs it for, with the recipes
    local c = Chars()[d.ck]
    for _, k in ipairs(d.e.fit) do
        forIt[k] = true
        local rank = c and c.profs and c.profs[k] and c.profs[k].rank or 0
        GameTooltip:AddDoubleLine(TX("%s needs it for %s", "%s braucht das für %s"):format(ShortName(d.ck), M.ProfName(k)),
            rank > 0 and tostring(rank) or "", 1, 0.82, 0, 1, 0.82, 0)
        local names, more = RecipeNames(id, k, rank)
        for _, r in ipairs(names) do
            GameTooltip:AddDoubleLine("   " .. r[1], r[2] > 0 and tostring(r[2]) or "", 0.9, 0.9, 0.9, 0.6, 0.6, 0.6)
        end
        if more > 0 then GameTooltip:AddLine("   " .. TX("and %d more", more == 1 and "und %d weiteres" or "und %d weitere"):format(more), 0.6, 0.6, 0.6) end
    end
    for k, n in pairs(u) do if k ~= "main" and not forIt[k] and n > 0 then list[#list + 1] = { k, n } end end
    table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    if #list > 0 then GameTooltip:AddLine(TX("Also used by", "Brauchen auch"), 1, 0.82, 0) end
    for _, l in ipairs(list) do
        GameTooltip:AddDoubleLine("   " .. M.ProfName(l[1]), TX(l[2] == 1 and "%d recipe" or "%d recipes", l[2] == 1 and "%d Rezept" or "%d Rezepte"):format(l[2]),
            0.85, 0.85, 0.85, 0.6, 0.6, 0.6)
    end
    if Drink(id) then GameTooltip:AddLine(TX("You could use this up yourself. It only goes into a letter if you click it.",
        "Das könntest du selbst verbrauchen. Es kommt nur in den Brief, wenn du es anklickst."), 0.5, 0.75, 1, true) end
    if #d.e.it.to > 1 then
        local n = {}
        for _, ck in ipairs(d.e.it.to) do if ck ~= d.ck then n[#n + 1] = ShortName(ck) end end
        GameTooltip:AddLine(TX("Also useful for: ", "Auch nützlich für: ") .. table.concat(n, ", "), 0.5, 0.75, 1, true)
    end
    if d.mine then GameTooltip:AddLine(TX("Orange dot: your character uses it too.", "Oranger Punkt: Das braucht auch einer deiner eigenen Berufe."), 1, 0.6, 0.3, true) end
    if atMail then GameTooltip:AddLine(TX("Click: put it into a letter to %s.", "Klick: in den Brief an %s legen."):format(FullName(d.ck)), 0.5, 0.75, 1, true)
    else GameTooltip:AddLine(TX("You can send it at a mailbox.", "Verschicken kannst du das am Briefkasten."), 0.5, 0.75, 1, true) end
    GameTooltip:Show()
end
function M.ProfName(key)
    local p = D.PROFS[key]
    local n = p and p.spell and FK().SpellName(p.spell)
    return (n and n ~= "") and n or (p and p.names[DE and 2 or 1]) or key
end

local function Row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, f)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", 8, -26 - (i - 1) * ROW_H); r:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints(); r.bg:SetColorTexture(0.3, 0.2, 0.05, 0.5)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(15, 15); r.icon:SetPoint("LEFT", 34, 0)
    r.n = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.n:SetPoint("RIGHT", r, "LEFT", 30, 0)
    r.t = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
    r.note = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.note:SetJustifyH("RIGHT")
    r.dot = r:CreateTexture(nil, "OVERLAY") -- you need it yourself
    r.dot:SetSize(8, 8)
    r.dot:SetTexture("Interface\\COMMON\\Indicator-Yellow")
    r.dot:SetVertexColor(1, 0.55, 0.2)
    r.profs = {}
    for k = 1, 4 do
        local p = r:CreateTexture(nil, "ARTWORK")
        p:SetSize(13, 13)
        r.profs[k] = p
    end
    r.go = CreateFrame("Button", nil, r, "UIPanelButtonTemplate")
    r.go:SetSize(96, 17); r.go:SetPoint("RIGHT", -2, 0)
    r.go:SetText(TX("Into letter", "In den Brief"))
    r.go:SetScript("OnClick", function(self)
        local d = self:GetParent().d
        if d and d.t then Attach(d.t.ck, d.t.main) end
    end)
    r:SetScript("OnEnter", Tip)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnClick", function(self)
        local d = self.d
        if d and d.kind == "item" and atMail then Attach(d.ck, { d.e }) end
    end)
    rows[i] = r
    return r
end

local function ShowRow(r, d)
    r.d = d
    r.bg:SetShown(d.kind == "char"); r.icon:SetShown(d.kind == "item")
    r.n:SetText(""); r.note:SetText(""); r.go:Hide()
    r.t:ClearAllPoints(); r.note:ClearAllPoints()
    r:EnableMouse(d.kind == "item")
    r:SetAlpha(1)
    local keys = d.kind == "char" and d.t.keys or d.kind == "item" and d.e.fit or {}
    local right = -4
    if d.kind == "char" and atMail and #d.t.main > 0 then r.go:Show(); right = -104 end
    for k, p in ipairs(r.profs) do
        p:SetShown(keys[k] ~= nil)
        if keys[k] then
            p:SetTexture(FK().ProfIcon(keys[k]))
            p:ClearAllPoints(); p:SetPoint("RIGHT", right, 0)
            right = right - 16
        end
    end
    r.dot:SetShown(d.kind == "item" and d.mine or false)
    r.dot:ClearAllPoints(); r.dot:SetPoint("RIGHT", right, 0)
    if d.kind == "item" and d.mine then right = right - 12 end
    r.note:SetPoint("RIGHT", right, 0)
    r.t:SetPoint("RIGHT", r.note, "LEFT", -4, 0)
    if d.kind == "char" then
        local info = Chars()[d.t.ck].info or {}
        local c = info.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[info.class]
        r.t:SetPoint("LEFT", 4, 0)
        r.t:SetText((c and c.colorStr and ("|c" .. c.colorStr) or "|cffffffff") .. ShortName(d.t.ck) .. "|r")
    elseif d.kind == "item" then
        r.icon:SetTexture(ns.Vendors.Util.ItemIcon(d.e.it.id))
        r.n:SetText(d.e.it.n)
        r.t:SetPoint("LEFT", 54, 0)
        r.t:SetText(d.e.it.name)
        if d.e.also then r:SetAlpha(0.6) end
    else
        r.t:SetPoint("LEFT", d.kind == "sub" and 12 or 4, 0)
        r.t:SetText(GREY .. d.text .. "|r")
    end
    r:Show()
end

local function Fill()
    local n = math.min(#lines, MAX_ROWS)
    offset = math.max(0, math.min(offset, #lines - n))
    for i = 1, math.max(n, #rows) do
        if i <= n then ShowRow(Row(i), lines[offset + i]) elseif rows[i] then rows[i].d = nil; rows[i]:Hide() end
    end
    f:SetHeight(n > 0 and (32 + n * ROW_H) or 28)
end
f:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3; Fill() end)

-- The list must never cover the window it belongs to (20 Dec 2026: the bags of a new character
-- stood at the left edge, the screen edge pushed the list over them).
-- edges of a frame in screen units
local function Edges(w)
    local l, r, t, b = w:GetLeft(), w:GetRight(), w:GetTop(), w:GetBottom()
    if not (l and r and t and b) then return end
    local k = w:GetEffectiveScale()
    return l * k, r * k, t * k, b * k
end
local function Covers(w)
    local l, r, t, b = Edges(w)
    local fl, fr, ft, fb = Edges(f)
    if not (l and fl) then return false end
    return fl < r - 2 and fr > l + 2 and fb < t - 2 and ft > b + 2
end
local home, side -- the window the list belongs to, and where it stands beside it
local SPOTS = {
    left = { "TOPRIGHT", "TOPLEFT", -6, 0 }, right = { "TOPLEFT", "TOPRIGHT", 6, 0 },
    above = { "BOTTOMLEFT", "TOPLEFT", 0, 44 }, below = { "TOPLEFT", "BOTTOMLEFT", 0, -6 }, -- above: the bag buttons
}
local function Side(w)
    local first, second = "left", "right"
    if mode == "mail" then first, second = second, first end
    local l, r, t, b = Edges(w)
    local _, sr, st = Edges(UIParent)
    if not (l and sr) then return first end
    local k = f:GetEffectiveScale()
    local needW, needH = (f:GetWidth() + 6) * k, f:GetHeight() * k
    local room = { left = l >= needW, right = sr - r >= needW, above = st - t >= needH + 44 * k, below = b >= needH + 6 * k }
    for _, s in ipairs({ first, second, "above", "below" }) do if room[s] then return s end end
    return l >= sr - r and "left" or "right" -- no room anywhere: the wider side
end
local function Dock(w)
    side = Side(w)
    local p = SPOTS[side]
    f:ClearAllPoints()
    f:SetPoint(p[1], w, p[2], p[3], p[4])
end
local function Place(anchor)
    home, side = mode == "mail" and _G.MailFrame or anchor, nil
    local pos = S()["sendPos" .. (mode == "mail" and "Mail" or "Bag")]
    f:ClearAllPoints()
    if pos then
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", pos[1], pos[2])
        if home and Covers(home) then Dock(home) end
    elseif home then Dock(home)
    else f:SetPoint("CENTER") end
end
-- the window was moved, or the list grew: go to the side with room
local function KeepClear(anchor)
    if dragging or not f:IsShown() then return end
    if anchor and anchor ~= home then Place(anchor) return end
    if home and Covers(home) and (not side or Side(home) ~= side) then Dock(home) end
end

function M.Refresh()
    if not mode or not FK().Char() then f:Hide() return end
    local list = Build()
    wipe(lines)
    local count = 0
    for _, t in ipairs(list) do
        lines[#lines + 1] = { kind = "char", t = t }
        for _, e in ipairs(t.main) do lines[#lines + 1] = { kind = "item", e = e, ck = t.ck, mine = Mine(e.it.id) } end
        if #t.also > 0 then
            lines[#lines + 1] = { kind = "sub", text = TX("%s could also use:", "%s könnte auch Folgendes brauchen:"):format(ShortName(t.ck)) }
            for _, e in ipairs(t.also) do lines[#lines + 1] = { kind = "item", e = e, ck = t.ck, mine = Mine(e.it.id) } end
        end
        count = count + 1
    end
    if #lines == 0 then
        -- nothing to send: not in the way. Only the chat command says why
        if mode ~= "cmd" then f:Hide() return end
        lines[1] = { kind = "note", text = #Targets() == 0
            and TX("Nobody chosen yet (letter in \"Professions of all characters\").", "Noch niemand gewählt (Brief in \"Berufe aller Charakter\").")
            or TX("Nothing in your bags for them right now.", "Gerade nichts für sie in deinen Taschen.") }
    end
    if closed == mode then return end
    title:SetText(TX("Fieldkit: send list", "Fieldkit: Versandliste") .. (count > 0 and (GREY .. "  (" .. count .. ")|r") or ""))
    if S().sendFold and mode ~= "cmd" then wipe(lines) end
    Fill()
    if not f:IsShown() then f:Show() end
end

------------------------------------------------------------
-- When it shows: at the mailbox, else beside the open bags
------------------------------------------------------------
local function SetMode(m, anchor)
    if m == mode then return end
    mode, offset = m, 0
    if closed ~= m then closed = nil end
    if not m then closed = nil; f:Hide() return end
    Place(anchor)
    M.Refresh()
end
local function Busy() -- at these windows the bags mean something else
    for _, n in ipairs({ "MerchantFrame", "AuctionHouseFrame", "AuctionFrame", "TradeFrame", "BankFrame" }) do
        local w = _G[n]
        if w and w:IsShown() then return true end
    end
    return false
end
local t, soon = 0, false
local watch = CreateFrame("Frame")
watch:SetScript("OnUpdate", function(_, el)
    t = t + el
    if t < 0.25 then return end
    t = 0
    if not (FieldkitDB and FieldkitDB.settings and FK() and FK().Char()) then return end
    if mode == "cmd" and not f:IsShown() then mode = nil end
    if atMail and not (_G.MailFrame and MailFrame:IsShown()) then atMail = false end
    if atMail and S().sendMail ~= false then SetMode("mail"); KeepClear() return end
    local bag = S().sendBag ~= false and not atMail and not InCombatLockdown() and not Busy() and ns.BagFrame and ns.BagFrame()
    if bag then SetMode("bag", bag); KeepClear(bag) elseif mode ~= "cmd" then SetMode(nil) end
end)
local ev = CreateFrame("Frame")
for _, e in ipairs({ "MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED",
    "MAIL_SEND_INFO_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, e)
    if e == "MAIL_SHOW" then atMail = true return end
    if e == "MAIL_CLOSED" then atMail = false return end
    if not f:IsShown() and not mode or soon then return end
    soon = true
    C_Timer.After(0.3, function() soon = false; if mode then M.Refresh() end end)
end)

-- /fk versand (/fk send)
function M.Open()
    if f:IsShown() and mode == "cmd" then f:Hide(); mode = nil return end
    if mode then closed = nil; M.Refresh() return end
    mode, closed, offset = "cmd", nil, 0
    Place()
    M.Refresh()
end
function M.ResetPlace()
    S().sendPosMail, S().sendPosBag, S().sendFold = nil, nil, nil
    if mode then local m = mode; mode = nil; if m == "cmd" then M.Open() end end
end
local sev = CreateFrame("Frame")
sev:RegisterEvent("PLAYER_LOGIN")
sev:SetScript("OnEvent", function()
    C_Timer.After(1, function()
        local old = SlashCmdList and SlashCmdList.FIELDKIT
        if not old then return end
        SlashCmdList.FIELDKIT = function(msg)
            local m = (msg or ""):lower():match("^%s*(%S*)")
            if m == "versand" or m == "send" then M.Open() return end
            return old(msg)
        end
    end)
end)
