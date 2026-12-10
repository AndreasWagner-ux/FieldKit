-- Fieldkit [Forever] - recipe book (9 Dec 2026, Andreas)
-- Every recipe of every profession, also for characters without the profession: a bank
-- character can look up what a recipe needs and what it costs, tick recipes and get one
-- shopping list with all their materials.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local B = {}
ns.Book = B

local W, H = 840, 600
local LIST_W = 500
local ROW_H = 20
local GOLD, GREY = "|cffffd100", "|cff999999"

local function FK() return ns.FK end
local function T(k, d) return FK() and FK().T(k, d) or d end
local function DB()
    FieldkitDB = FieldkitDB or {}
    FieldkitDB.cart = FieldkitDB.cart or {}
    FieldkitDB.settings = FieldkitDB.settings or {}
    return FieldkitDB
end
local function Cart() return DB().cart end

local function ItemName(id)
    local n = FK() and FK().ItemName(id)
    if not n and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return n
end
local function Coins(c) return FK().Coins(c) end

------------------------------------------------------------
-- data: one flat list of every recipe, sorted by profession, skill and name
------------------------------------------------------------
local all
local function ProfName(key)
    local p = D.PROFS[key]
    local n = p and p.spell and FK().SpellName(p.spell)
    if n then return n end
    return p and p.names and (GetLocale() == "deDE" and p.names[2] or p.names[1]) or key
end
local function RecipeName(r)
    return FK().SpellName(r.spell) or r.e[1] or ("#" .. r.spell)
end
local function All()
    if all then return all end
    all = {}
    local order = {}
    for i, k in ipairs(D.ORDER) do order[k] = i end
    for key, list in pairs(FK().Recipes()) do
        for spell, e in pairs(list) do
            if e[11] and #e[11] > 0 then
                all[#all + 1] = { key = key, spell = spell, e = e, ord = order[key] or 99 }
            end
        end
    end
    table.sort(all, function(a, b)
        if a.ord ~= b.ord then return a.ord < b.ord end
        local sa, sb = a.e[9] or 0, b.e[9] or 0
        if sa ~= sb then return sa < sb end
        return (a.e[1] or "") < (b.e[1] or "")
    end)
    return all
end

-- cost of the materials of one craft; unknown = a material without any price
local function MatCost(e)
    local sum, unknown = 0, false
    local m = e[11]
    for i = 1, #m, 2 do
        local p = FK().Price(m[i])
        if p then sum = sum + p * m[i + 1] else unknown = true end
    end
    return sum, unknown
end

------------------------------------------------------------
-- window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitBook", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetClampedToScreen(true)
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    DB().settings.bookPos = { p, rp, x, y }
end)
f:Hide()
tinsert(UISpecialFrames, "FieldkitBook")

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -16)
local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -4)

local function Tip(w, head, text)
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(head, 1, 1, 1)
        if text then GameTooltip:AddLine(text, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end

-- search over every profession: recipe name and material names
local search = CreateFrame("EditBox", "FieldkitBookSearch", f, "SearchBoxTemplate")
search:SetSize(LIST_W - 20, 22)
search:SetPoint("TOPLEFT", 22, -46)
search:SetAutoFocus(false)
local needle

-- profession buttons: all, then one icon per profession
local profBtns = {}
local selProf -- nil = all

local listTop = -108
local list = CreateFrame("Frame", nil, f)
list:SetPoint("TOPLEFT", 18, listTop)
list:SetSize(LIST_W - 20, H + listTop - 20)
list:EnableMouseWheel(true)
local NROWS = math.floor((H + listTop - 20) / ROW_H)

local slider = CreateFrame("Slider", nil, f)
slider:SetOrientation("VERTICAL")
slider:SetPoint("TOPLEFT", list, "TOPRIGHT", 2, 0)
slider:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT", 2, 0)
slider:SetWidth(10)
local track = slider:CreateTexture(nil, "BACKGROUND")
track:SetAllPoints(); track:SetColorTexture(0, 0, 0, 0.5)
slider:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
local thumb = slider:GetThumbTexture()
thumb:SetSize(10, 40); thumb:SetVertexColor(1, 0.82, 0, 0.6)
slider:SetMinMaxValues(0, 0)
slider:SetValueStep(1)
slider:SetObeyStepOnDrag(true)

-- right side: the shopping list
local cartX = LIST_W + 20
local cartHead = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
cartHead:SetPoint("TOPLEFT", cartX, -50)
local cartLine = f:CreateTexture(nil, "ARTWORK")
cartLine:SetPoint("TOPLEFT", cartX, -68); cartLine:SetPoint("TOPRIGHT", -22, -68); cartLine:SetHeight(1)
cartLine:SetColorTexture(1, 0.82, 0, 0.5)
local cartScroll = CreateFrame("ScrollFrame", "FieldkitBookCart", f, "UIPanelScrollFrameTemplate")
cartScroll:SetPoint("TOPLEFT", cartX, -74)
cartScroll:SetPoint("BOTTOMRIGHT", -40, 50)
local cartBody = CreateFrame("Frame", nil, cartScroll)
cartBody:SetSize(W - cartX - 60, 10)
cartScroll:SetScrollChild(cartBody)
local cartTotal = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
cartTotal:SetPoint("BOTTOMLEFT", cartX, 24)
cartTotal:SetJustifyH("LEFT")
local clear = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
clear:SetSize(100, 22)
clear:SetPoint("BOTTOMRIGHT", -22, 18)

------------------------------------------------------------
-- the list: a fixed set of rows that show a window of the flat display list
------------------------------------------------------------
local shown = {}   -- display entries
local open = {}    -- recipe key -> expanded
local offset = 0
local Refresh, Fill

local function RKey(r) return r.key .. ":" .. r.spell end

local rows = {}
local function ChipButton(row, i)
    row.chips = row.chips or {}
    local c = row.chips[i]
    if c then return c end
    c = CreateFrame("Button", nil, row, BackdropTemplateMixin and "BackdropTemplate" or nil)
    c:SetHeight(16)
    c:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    c.text = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.text:SetPoint("CENTER")
    c:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        for _, l in ipairs(self.chip.lines or {}) do GameTooltip:AddLine(l[1], l[2], l[3], l[4], l[5]) end
        if self.chip.way then GameTooltip:AddLine(T("CHIP_CLICK", "Click: the arrow shows the way."), 0.5, 0.75, 1, true) end
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", GameTooltip_Hide)
    c:SetScript("OnClick", function(self) if self.chip.way then FK().SetWaypoint(self.chip.way) end end)
    row.chips[i] = c
    return c
end
-- small - and + buttons in a list row: the count of the open recipe on the shopping list
local function Small(row, label)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(20, 18)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("CENTER"); b.text:SetText(label)
    b:SetScript("OnClick", function()
        local d = row.d
        if not (d and d.kind == "qty") then return end
        local c, k = Cart(), RKey(d.r)
        if label == "+" then
            c[k] = math.min(99, (c[k] or 0) + 1)
        else
            c[k] = (c[k] and c[k] > 1) and (c[k] - 1) or nil
        end
        Fill(); B.UpdateCart()
    end)
    return b
end
local CHIP_COLOR = { T = { 1, 0.82, 0 }, V = { 0.25, 0.75, 1 }, D = { 1, 0.5, 0.25 }, Q = { 0.75, 0.5, 1 }, O = { 0.75, 0.63, 0.38 } }

-- Shift + click on a recipe or material: post it in the chat (9 Dec 2026). A small menu asks
-- where: general chat, party or guild. The chat line opens with the link, Enter sends it.
local function LinkFor(d)
    if d.kind == "recipe" then
        local sl = C_Spell and C_Spell.GetSpellLink and C_Spell.GetSpellLink(d.r.spell)
        if not sl and GetSpellLink then sl = GetSpellLink(d.r.spell) end
        if sl then return sl end
        local id = d.r.e[2]
        if id and id > 0 then
            local _, il = (C_Item and C_Item.GetItemInfo or GetItemInfo)(id)
            if il then return il end
        end
        return d.name
    elseif d.kind == "mat" then
        local _, il = (C_Item and C_Item.GetItemInfo or GetItemInfo)(d.id)
        return il or ItemName(d.id)
    end
end
local share = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
share:SetSize(150, 104)
share:SetFrameStrata("DIALOG")
share:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
if share.SetBackdropColor then share:SetBackdropColor(0.05, 0.05, 0.05, 0.97) end
share:EnableMouse(true)
share:Hide()
share.head = share:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
share.head:SetPoint("TOP", 0, -8)
local SHARE = { { "/1 ", "BOOK_CH_GENERAL", "General chat" }, { "/p ", "BOOK_CH_PARTY", "Party" }, { "/g ", "BOOK_CH_GUILD", "Guild" } }
for i, ch in ipairs(SHARE) do
    local b = CreateFrame("Button", nil, share, "UIPanelButtonTemplate")
    b:SetSize(130, 22)
    b:SetPoint("TOP", 0, -6 - i * 24)
    b.ch = ch
    b:SetScript("OnClick", function(self)
        share:Hide()
        local link = share.link
        if not link then return end
        if ChatFrame_OpenChat then
            ChatFrame_OpenChat(self.ch[1] .. link)
        elseif ChatEdit_InsertLink then
            ChatEdit_InsertLink(link)
        end
    end)
    share["b" .. i] = b
end
local function Share(d, owner)
    local link = LinkFor(d)
    if not link then return end
    share.link = link
    share.head:SetText(T("BOOK_SHARE", "Post in chat:"))
    for i, ch in ipairs(SHARE) do share["b" .. i]:SetText(T(ch[2], ch[3])) end
    share:ClearAllPoints()
    share:SetPoint("TOPLEFT", owner, "TOPRIGHT", -40, 0)
    share:Show()
end
f:HookScript("OnHide", function() share:Hide() end)

for i = 1, NROWS do
    local row = CreateFrame("Button", nil, list)
    row:SetHeight(ROW_H)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    row:SetPoint("RIGHT", list, "RIGHT", 0, 0)
    row:RegisterForClicks("LeftButtonUp")
    row.hl = row:CreateTexture(nil, "HIGHLIGHT")
    row.hl:SetAllPoints(); row.hl:SetColorTexture(1, 1, 1, 0.06)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.add = CreateFrame("Button", nil, row)
    row.add:SetSize(18, 18)
    row.add:SetPoint("LEFT", 2, 0)
    row.add.text = row.add:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.add.text:SetPoint("CENTER")
    row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.left:SetJustifyH("LEFT")
    row.left:SetWordWrap(false)
    row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.right:SetPoint("RIGHT", -4, 0)
    row.right:SetJustifyH("RIGHT")
    row.mid = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    row.mid:SetPoint("RIGHT", row.right, "LEFT", -10, 0)
    row:SetScript("OnClick", function(self)
        local d = self.d
        if d and IsShiftKeyDown() and (d.kind == "recipe" or d.kind == "mat") then
            Share(d, self)
            return
        end
        share:Hide()
        if d and d.kind == "recipe" then
            local k = RKey(d.r)
            open[k] = not open[k] or nil
            Fill()
        end
    end)
    row:SetScript("OnEnter", function(self)
        local d = self.d
        if not d then return end
        local link
        if d.kind == "recipe" and d.r.e[2] and d.r.e[2] > 0 then link = "item:" .. d.r.e[2]
        elseif d.kind == "mat" then link = "item:" .. d.id end
        if link then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            pcall(GameTooltip.SetHyperlink, GameTooltip, link)
            if d.kind == "recipe" then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(T("BOOK_TIP_ROW", "Click: materials and where to learn it. +: on the shopping list."), 0.5, 0.75, 1, true)
            end
            if d.kind == "recipe" or d.kind == "mat" then
                GameTooltip:AddLine(T("BOOK_TIP_SHARE", "Shift + click: post it in the chat."), 0.5, 0.75, 1, true)
            end
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row.add:SetScript("OnClick", function(self)
        local d = self:GetParent().d
        if not (d and d.kind == "recipe") then return end
        local c, k = Cart(), RKey(d.r)
        c[k] = c[k] and nil or 1
        Fill()
        B.UpdateCart()
    end)
    row.add:SetScript("OnEnter", function(self)
        local d = self:GetParent().d
        if not d then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(Cart()[RKey(d.r)] and T("BOOK_REMOVE", "Take off the shopping list") or T("BOOK_ADD", "Put on the shopping list"), 1, 1, 1)
        GameTooltip:Show()
    end)
    row.add:SetScript("OnLeave", GameTooltip_Hide)
    rows[i] = row
end

-- build the display list from the filter
local function Build()
    wipe(shown)
    local s = needle
    for _, r in ipairs(All()) do
        if not selProf or r.key == selProf then
            local name = RecipeName(r)
            local ok = true
            if s then
                ok = name:lower():find(s, 1, true) ~= nil
                if not ok then
                    local m = r.e[11]
                    for i = 1, #m, 2 do
                        local n = ItemName(m[i])
                        if n and n:lower():find(s, 1, true) then ok = true; break end
                    end
                end
            end
            if ok then
                shown[#shown + 1] = { kind = "recipe", r = r, name = name }
                if open[RKey(r)] then
                    local e = r.e
                    local m = e[11]
                    -- how many to make: the count on the shopping list, else 1 (9 Dec 2026)
                    local qty = Cart()[RKey(r)] or 1
                    shown[#shown + 1] = { kind = "qty", r = r, qty = qty, inCart = Cart()[RKey(r)] ~= nil }
                    local sum, unknown = 0, false
                    for i = 1, #m, 2 do
                        local p, src = FK().Price(m[i])
                        local need = m[i + 1] * qty
                        local have = FK().BagCount(m[i])
                        local buy = math.max(0, need - have)
                        if buy > 0 then
                            if p then sum = sum + p * buy else unknown = true end
                        end
                        shown[#shown + 1] = { kind = "mat", id = m[i], need = need, have = have, buy = buy, price = p, src = src }
                    end
                    local sell = e[2] and e[2] > 0 and ns.Prices and ns.Prices.Get(e[2])
                    shown[#shown + 1] = { kind = "sum", sum = sum, unknown = unknown, sell = sell, cmin = e[3], qty = qty }
                    local chips = FK().Chips(r.key, r.spell, e)
                    if #chips > 0 then shown[#shown + 1] = { kind = "chips", chips = chips, r = r } end
                end
            end
        end
    end
    local max = math.max(0, #shown - NROWS)
    if offset > max then offset = max end
    slider:SetMinMaxValues(0, max)
    slider:SetShown(max > 0)
end

Fill = function()
    Build()
    for i, row in ipairs(rows) do
        local d = shown[offset + i]
        row.d = d
        for _, c in ipairs(row.chips or {}) do c:Hide() end
        row.icon:Hide(); row.add:Hide()
        if row.minus then row.minus:Hide(); row.plus:Hide() end
        row.left:ClearAllPoints()
        row.left:SetPoint("RIGHT", row.mid, "LEFT", -6, 0)
        row.mid:SetText(""); row.right:SetText(""); row.left:SetText("")
        if not d then
            row:Hide()
        else
            row:Show()
            if d.kind == "recipe" then
                local r = d.r
                local inCart = Cart()[RKey(r)]
                row.add:Show()
                row.add.text:SetText(inCart and "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t" or (GOLD .. "+|r"))
                row.icon:Show()
                row.icon:SetTexture(FK().ProfIcon(r.key))
                row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT", 22, 0)
                row.left:SetPoint("LEFT", 42, 0)
                local q = r.e[2] and r.e[2] > 0 and C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(r.e[2])
                local col = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] and ITEM_QUALITY_COLORS[q].hex or "|cffffffff"
                local known = FK().Known(r.key, r.spell)
                row.left:SetText((open[RKey(r)] and "- " or "+ ") .. col .. d.name .. "|r"
                    .. (known and ("  |cff40ff40" .. T("BOOK_KNOWN", "learned") .. "|r") or ""))
                row.mid:SetText(T("BOOK_SKILL", "Skill") .. " " .. (r.e[9] or "?"))
                local cost, unknown = MatCost(r.e)
                row.right:SetText(cost > 0 and (Coins(cost) .. (unknown and "|cffff8040+|r" or "")) or (unknown and "|cffff8040?|r" or ""))
            elseif d.kind == "qty" then
                -- how many you want to make: - and +, the count goes on the shopping list
                row.left:SetPoint("LEFT", 82, 0)
                row.minus = row.minus or Small(row, "-")
                row.plus = row.plus or Small(row, "+")
                row.minus:ClearAllPoints(); row.minus:SetPoint("LEFT", 42, 0); row.minus:Show()
                row.plus:ClearAllPoints(); row.plus:SetPoint("LEFT", 66, 0); row.plus:Show()
                row.left:SetText(T("BOOK_QTY", "Make") .. " " .. GOLD .. d.qty .. "x|r"
                    .. (d.inCart and ("   |cff40ff40" .. T("BOOK_ONLIST", "on the shopping list") .. "|r")
                        or ("   " .. GREY .. T("BOOK_QTY_HINT", "+ puts it on the shopping list") .. "|r")))
            elseif d.kind == "mat" then
                row.left:SetPoint("LEFT", 42, 0)
                local name = ItemName(d.id) or ("item " .. d.id)
                -- what you carry against what you need (9 Dec 2026)
                local col = d.buy == 0 and "|cff40ff40" or "|cffff6060"
                row.left:SetText(col .. d.have .. "/" .. d.need .. "|r  |cffd0d0d0" .. name .. "|r")
                if d.buy == 0 then
                    row.mid:SetText("")
                    row.right:SetText("|cff40ff40" .. T("SK_HAVE", "in your bags") .. "|r")
                else
                    row.mid:SetText(T("BOOK_BUY_N", "buy %d"):format(d.buy) .. "  "
                        .. (d.src == "vendor" and T("GOLD_VENDOR", "vendor") or (d.src == "ah" and "AH" or "")))
                    row.right:SetText(d.price and Coins(d.price * d.buy) or ("|cffff8040" .. T("SK_NOPRICE", "no price") .. "|r"))
                end
            elseif d.kind == "sum" then
                row.left:SetPoint("LEFT", 42, 0)
                local made = (d.cmin and d.cmin > 1) and ("  " .. GREY .. T("BOOK_MAKES", "makes %d"):format(d.cmin * d.qty) .. "|r") or ""
                row.left:SetText(GOLD .. T("BOOK_TOBUY_SUM", "To buy") .. "|r" .. made
                    .. (d.sell and ("   " .. GREY .. T("BOOK_SELLS", "sells for") .. "|r " .. Coins(d.sell)) or ""))
                row.right:SetText(GOLD .. (d.sum > 0 and Coins(d.sum) or ("|cff40ff40" .. T("SK_FREE", "free") .. "|r")) .. "|r" .. (d.unknown and "|cffff8040+|r" or ""))
            elseif d.kind == "chips" then
                local x = 42
                for k, chip in ipairs(d.chips) do
                    if k > 4 then break end
                    local c = ChipButton(row, k)
                    c.chip = chip
                    c.text:SetText(chip.label)
                    local w = math.min(150, c.text:GetStringWidth() + 12)
                    c:SetWidth(w)
                    c:ClearAllPoints(); c:SetPoint("LEFT", x, 0)
                    local col = CHIP_COLOR[chip.kind] or { 0.8, 0.8, 0.8 }
                    c:SetBackdropColor(col[1], col[2], col[3], 0.18)
                    c:SetBackdropBorderColor(col[1], col[2], col[3], 0.8)
                    c:Show()
                    x = x + w + 4
                end
            end
        end
    end
    slider:SetValue(offset)
end

slider:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v + 0.5)
    if v ~= offset then offset = v; Fill() end
end)
list:SetScript("OnMouseWheel", function(_, delta)
    local _, max = slider:GetMinMaxValues()
    offset = math.max(0, math.min(max, offset - delta * 3))
    Fill()
end)

------------------------------------------------------------
-- shopping list
------------------------------------------------------------
local cartRows = {}
local function CartRow(i)
    local r = cartRows[i]
    if r then return r end
    r = CreateFrame("Frame", nil, cartBody)
    r:SetHeight(18)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * 18)
    r:SetPoint("RIGHT", cartBody, "RIGHT", 0, 0)
    r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.left:SetJustifyH("LEFT"); r.left:SetWordWrap(false)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -2, 0); r.right:SetJustifyH("RIGHT")
    local function Small(label)
        local b = CreateFrame("Button", nil, r)
        b:SetSize(14, 16)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        b.text:SetPoint("CENTER"); b.text:SetText(label)
        return b
    end
    r.minus = Small("-"); r.minus:SetPoint("LEFT", 0, 0)
    r.plus = Small("+"); r.plus:SetPoint("LEFT", 30, 0)
    r.count = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.count:SetPoint("LEFT", 14, 0); r.count:SetWidth(16)
    r.minus:SetScript("OnClick", function()
        local c = Cart(); local k = r.ck
        if k and c[k] then c[k] = c[k] > 1 and c[k] - 1 or nil end
        B.UpdateCart(); Fill()
    end)
    r.plus:SetScript("OnClick", function()
        local c = Cart(); local k = r.ck
        if k then c[k] = math.min(99, (c[k] or 0) + 1) end
        B.UpdateCart()
    end)
    r:EnableMouse(true)
    r:SetScript("OnEnter", function(self)
        if self.id then
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. self.id)
            GameTooltip:Show()
        end
    end)
    r:SetScript("OnLeave", GameTooltip_Hide)
    cartRows[i] = r
    return r
end

function B.UpdateCart()
    if not f:IsShown() then return end
    local c = Cart()
    local index = {}
    for _, r in ipairs(All()) do index[RKey(r)] = r end
    local recipes, need, order = {}, {}, {}
    for k, n in pairs(c) do
        local r = index[k]
        if r then
            recipes[#recipes + 1] = { r = r, n = n, k = k }
            local m = r.e[11]
            for i = 1, #m, 2 do
                if not need[m[i]] then need[m[i]] = 0; order[#order + 1] = m[i] end
                need[m[i]] = need[m[i]] + m[i + 1] * n
            end
        else
            c[k] = nil
        end
    end
    table.sort(recipes, function(a, b) return RecipeName(a.r) < RecipeName(b.r) end)
    table.sort(order, function(a, b) return (ItemName(a) or "") < (ItemName(b) or "") end)
    local i = 0
    local function Line()
        i = i + 1
        local r = CartRow(i)
        r:Show(); r.minus:Hide(); r.plus:Hide(); r.count:SetText(""); r.ck = nil; r.id = nil
        r.left:ClearAllPoints(); r.left:SetPoint("LEFT", 0, 0); r.left:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
        r.right:SetText("")
        return r
    end
    if #recipes == 0 then
        Line().left:SetText(GREY .. T("BOOK_CART_EMPTY", "Empty. Click + in front of a recipe on the left.") .. "|r")
    end
    for _, x in ipairs(recipes) do
        local r = Line()
        r.ck = x.k
        r.minus:Show(); r.plus:Show(); r.count:SetText(x.n)
        r.left:ClearAllPoints(); r.left:SetPoint("LEFT", 48, 0); r.left:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
        r.left:SetText(RecipeName(x.r))
        r.id = x.r.e[2] and x.r.e[2] > 0 and x.r.e[2] or nil
    end
    local total, unknown = 0, false
    if #order > 0 then
        Line()
        local h = Line()
        h.left:SetText(GOLD .. T("BOOK_TOBUY", "Materials") .. "|r   " .. GREY .. T("BOOK_HAVE_NEED", "have / need") .. "|r")
        h.right:SetText(GOLD .. T("BOOK_COST", "to buy") .. "|r")
        for _, id in ipairs(order) do
            local r = Line()
            r.id = id
            local have = FK().BagCount(id)
            local buy = math.max(0, need[id] - have)
            local p, src = FK().Price(id)
            local col = buy == 0 and "|cff40ff40" or "|cffff6060"
            r.left:SetText((ItemName(id) or ("item " .. id)) .. "  " .. col .. have .. "/" .. need[id] .. "|r"
                .. (src == "vendor" and ("  " .. GREY .. T("GOLD_VENDOR", "vendor") .. "|r") or ""))
            if buy == 0 then
                r.right:SetText("|cff40ff40" .. T("SK_HAVE", "in your bags") .. "|r")
            elseif p then
                total = total + p * buy
                r.right:SetText(Coins(p * buy))
            else
                unknown = true
                r.right:SetText("|cffff8040" .. T("SK_NOPRICE", "no price") .. "|r")
            end
        end
    end
    for k = i + 1, #cartRows do cartRows[k]:Hide() end
    cartBody:SetHeight(math.max(10, i * 18))
    cartHead:SetText(T("BOOK_CART", "Shopping list") .. (#recipes > 0 and ("  " .. GREY .. "(" .. #recipes .. ")|r") or ""))
    cartTotal:SetText(#order > 0 and (T("BOOK_TOTAL", "Total to buy:") .. " " .. Coins(total) .. (unknown and " |cffff8040+|r" or "")) or "")
end

clear:SetScript("OnClick", function()
    wipe(Cart())
    B.UpdateCart(); Fill()
end)

------------------------------------------------------------
-- profession buttons, search, open and close
------------------------------------------------------------
local function UpdateProfButtons()
    for _, b in ipairs(profBtns) do
        local on = b.key == selProf
        b.border:SetColorTexture(1, 0.82, 0, on and 0.9 or 0)
        if b.icon then b.icon:SetDesaturated(not on and selProf ~= nil) end
    end
end

local function MakeProfButtons()
    if #profBtns > 0 then return end
    local x = 22
    local keys = { false }
    for _, k in ipairs(D.ORDER) do keys[#keys + 1] = k end
    for _, k in ipairs(keys) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(28, 28)
        b:SetPoint("TOPLEFT", x, -74)
        b.border = b:CreateTexture(nil, "BACKGROUND")
        b.border:SetPoint("TOPLEFT", -2, 2); b.border:SetPoint("BOTTOMRIGHT", 2, -2)
        b.key = k or nil
        if k then
            b.icon = b:CreateTexture(nil, "ARTWORK")
            b.icon:SetAllPoints()
            b.icon:SetTexture(FK().ProfIcon(k))
            Tip(b, ProfName(k))
        else
            b:SetWidth(44)
            local bg = b:CreateTexture(nil, "ARTWORK")
            bg:SetAllPoints(); bg:SetColorTexture(0.15, 0.15, 0.15, 1)
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            b.text:SetPoint("CENTER"); b.text:SetText(T("BOOK_ALL", "All"))
            Tip(b, T("BOOK_ALL", "All"), T("BOOK_ALL_TIP", "Every profession"))
        end
        b:SetScript("OnClick", function(self)
            selProf = self.key
            offset = 0
            UpdateProfButtons()
            Fill()
        end)
        profBtns[#profBtns + 1] = b
        x = x + b:GetWidth() + 6
    end
end

local searchTimer
search:HookScript("OnTextChanged", function(self)
    local t = (self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    needle = t ~= "" and t or nil
    if searchTimer then searchTimer:Cancel() end
    searchTimer = C_Timer.NewTimer(0.25, function() searchTimer = nil; offset = 0; Fill() end)
end)
search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

-- item names arrive later: refresh once they are there
local ev = CreateFrame("Frame")
local pending
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:SetScript("OnEvent", function()
    if not f:IsShown() or pending then return end
    pending = true
    C_Timer.After(0.4, function()
        pending = nil
        if f:IsShown() then Fill(); B.UpdateCart() end
    end)
end)

f:SetScript("OnShow", function()
    title:SetText(T("BOOK_TITLE", "Fieldkit: recipe book"))
    if search.Instructions then search.Instructions:SetText(T("BOOK_SEARCH", "Search all recipes and materials")) end
    clear:SetText(T("BOOK_CLEAR", "Clear list"))
    local pos = DB().settings.bookPos
    if pos then f:ClearAllPoints(); f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) end
    MakeProfButtons()
    UpdateProfButtons()
    Fill()
    B.UpdateCart()
end)

function B.Toggle()
    if f:IsShown() then f:Hide() else f:Show() end
end
