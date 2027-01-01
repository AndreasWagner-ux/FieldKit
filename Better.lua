-- Fieldkit [Forever] - something better in the bags (29 Dec 2026, Andreas)
-- After looting (or a quest, a vendor, the mail, a new level) Fieldkit looks through the bags for
-- something better to wear and shows it in a small window: what changes in plus and minus, and
-- "Equip" or "Leave in the bag". Judged like the window "Upgrades" (class, talents, what is worn).
-- Every item is asked about once. What was worn before is never asked about. Trinkets stay out:
-- their effects cannot be judged. Nothing in combat. /fk bags shows everything better at once.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D, UP = ns.Data, ns.Upgrades

local B = {}
ns.Better = B

local TX = ns.TX
local function S() return FieldkitDB and FieldkitDB.settings or {} end
local function On() return S().bagBetter ~= false end
local function Me() return ns.FK and ns.FK.Char() end
local MyKey = ns.MyKey
local Print = ns.Print
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local Instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

local LEAST = 0.05   -- at least 5 % better than what is worn
local SHOW = 6       -- rows in the window
local KEEP = 90 * 86400

local waiting = false -- the game still loads an item: look again when it is there

-- the same item keeps its key when the character levels up: number and random suffix
local function Key(link)
    local f, n = {}, 0
    for x in (link .. ":"):gmatch("(.-):") do n = n + 1; f[n] = x end
    return (f[2] or "?") .. ":" .. (f[8] or "")
end

-- what is worn right now; nil = the game does not know it yet
local function Worn()
    local w = {}
    for slot = 1, 18 do
        if slot ~= 4 then
            w[slot] = UP.Bare(GetInventoryItemLink("player", slot))
            if not w[slot] and GetInventoryItemID("player", slot) then return nil end
        end
    end
    return w
end

local function Asked()
    local c = Me()
    c.bagAsk = c.bagAsk or {}
    return c.bagAsk
end

-- gain as a share of what is worn there; 1e9 = the slot is empty
local function Share(gain, score) local old = score - gain; return old > 0.01 and gain / old or 1e9 end
local function Good(gain, score) return gain >= UP.MIN_GAIN and gain >= LEAST * (score - gain) end
-- 30 Dec 2026 (Andreas: a grey cloak and belt were not offered though both slots were empty): early on
-- items have only a few points of armor. Anything is better than an empty slot, and half as much
-- again counts even if it is little.
local function Worth(x, gain, score, olds)
    if not next(olds) then return gain > 0 or x.class == 4 and gain >= 0 end
    return Good(gain, score) or gain > 0 and gain >= 0.5 * (score - gain)
end
local function Percent(p) return p < 1e8 and ("+%d %%"):format(math.floor(p * 100 + 0.5)) or nil end

-- can still go to another character: would it help one of them more?
local function ForOthers(link, min, mine)
    local me, best, who = MyKey(), mine, nil
    local realm, side = me:match("%-(.*)$"), UnitFactionGroup("player")
    for ck, c in pairs(FieldkitDB.chars or {}) do
        local i = c.info
        if ck ~= me and i and i.class and not c.hidden and ck:match("%-(.*)$") == realm and (not i.faction or i.faction == side)
            and (i.level or 0) >= min and ns.GearCanUse(i.class, i.level, link) and not UP.Unlearned(c, link) then
            local gain = UP.Gain(c, link)
            if gain then
                local score = UP.Score(link, i.class, UP.TreeOf(c))
                local p = Share(gain, score)
                if Good(gain, score) and p > best then best, who = p, ck end
            end
        end
    end
    return who and (who:match("^(.-)%-") or who), best
end

-- everything in the bags that beats what is worn, the best one per slot. all = also what was
-- asked about already
local function Find(all)
    waiting = false
    local c, C = Me(), C_Container
    local worn = c and c.info and c.info.class and Worn()
    if not (worn and C) then waiting = c ~= nil; return {} end
    local cls, level, asked = c.info.class, UnitLevel("player"), Asked()
    local tree = UP.TreeOf(c)
    for _, l in pairs(worn) do asked[Key(l)] = { s = -1, t = time() } end
    -- with a fishing rod in hand every weapon looks better
    local rod = worn[16] and select(7, Instant(worn[16])) == 20
    local list = {}
    for bag = 0, ns.LAST_BAG do
        for slot = 1, C.GetContainerNumSlots(bag) or 0 do
            local info = C.GetContainerItemInfo(bag, slot)
            local link = info and UP.Bare(info.hyperlink)
            local _, loc, class
            if link then _, _, _, loc, _, class = Instant(link) end
            local at = (class == 2 or class == 4) and D.SLOTS[loc]
            if at and loc ~= "INVTYPE_TRINKET" and not (rod and at[1] >= 16 and at[1] <= 17) then
                local name, _, q, _, min, _, sub, _, _, icon, _, _, subID, bind = GII(link)
                if not name then
                    waiting = true
                    UP.Gain(c, link) -- asks the game for it
                elseif (min or 0) <= level and ns.GearCanUse(cls, level, link) and not UP.Unlearned(c, link) then
                    list[#list + 1] = { bag = bag, slot = slot, link = link, full = info.hyperlink, key = Key(link), name = name,
                        q = q or 1, min = min or 0, loc = loc, icon = icon, class = class, sub = sub, subID = subID,
                        binds = bind == 2 and not info.isBound, free = not info.isBound }
                end
            end
        end
    end
    -- put the best one on (only in thought), then look again: two rings find two places, and a
    -- shield is judged beside the new one-handed weapon
    local sim = { info = c.info, wear = worn, talents = c.talents, upTree = c.upTree, arms = c.arms }
    local out, taken = {}, {}
    for _ = 1, 18 do
        local best
        for _, x in ipairs(list) do
            if not x.used then
                local gain, slot, olds = UP.Gain(sim, x.link)
                if not gain then waiting = true end
                local score = UP.Score(x.link, cls, tree)
                if gain and not taken[slot] and not (x.loc == "INVTYPE_2HWEAPON" and taken[17]) and Worth(x, gain, score, olds) then
                    local a, old = asked[x.key], score - gain
                    -- asked before: only again if something weaker is worn there now
                    if all or not a or (a.s >= 0 and old > 0.01 and old < a.s - 0.01) then
                        if not best or gain > best.gain then
                            best = x
                            x.gain, x.at, x.olds, x.old, x.share = gain, slot, olds, old, Share(gain, score)
                        end
                    end
                end
            end
        end
        if not best then break end
        best.used, taken[best.at] = true, true
        best.diffs = UP.Diffs({ x = best, olds = best.olds }, { cls = cls, tree = tree })
        local two = best.loc == "INVTYPE_2HWEAPON" and sim.wear[17]
        best.two = two and true or nil
        sim.wear[best.at] = best.link
        if two then sim.wear[17] = nil; taken[17] = true end
        -- the weaker ones for the same slot
        best.peers = {}
        for _, x in ipairs(list) do
            for _, s in ipairs(not x.used and D.SLOTS[x.loc] or {}) do
                if s == best.at then best.peers[#best.peers + 1] = x.key end
            end
        end
        if best.free then best.who, best.whoShare = ForOthers(best.link, best.min, best.share) end
        out[#out + 1] = best
    end
    table.sort(out, function(a, b) return a.at < b.at end)
    return out
end

------------------------------------------------------------
-- Window
------------------------------------------------------------
local f, title, count, allOn, allOff, more
local rows = {}
local current, showAll, quiet = {}, false, false

-- 1 Jan 2027 (Andreas: nicer buttons): round corners, a soft gradient and an icon. Green = put it on,
-- dark = leave it, grey = not possible. Only textures of the game, no new files.
-- each look: color below, color above, border, text
local LOOKS = {
    yes  = { { 0.07, 0.24, 0.07 }, { 0.20, 0.50, 0.16 }, { 0.72, 0.60, 0.30 }, { 1, 0.96, 0.82 } },
    yes2 = { { 0.11, 0.35, 0.10 }, { 0.30, 0.68, 0.24 }, { 1, 0.84, 0.42 }, { 1, 1, 1 } },
    no   = { { 0.09, 0.08, 0.07 }, { 0.22, 0.20, 0.17 }, { 0.44, 0.38, 0.27 }, { 0.80, 0.76, 0.68 } },
    no2  = { { 0.15, 0.13, 0.11 }, { 0.33, 0.29, 0.24 }, { 0.78, 0.66, 0.40 }, { 1, 0.96, 0.88 } },
    off  = { { 0.10, 0.10, 0.10 }, { 0.16, 0.16, 0.16 }, { 0.30, 0.30, 0.30 }, { 0.50, 0.50, 0.50 } },
}
local function Look(b, over)
    local l = LOOKS[b.off and "off" or (b.kind .. (over and "2" or ""))]
    local lo, hi, edge, txt = l[1], l[2], l[3], l[4]
    local ok = CreateColor and b.fill.SetGradient and pcall(b.fill.SetGradient, b.fill, "VERTICAL",
        CreateColor(lo[1], lo[2], lo[3], 1), CreateColor(hi[1], hi[2], hi[3], 1))
    if not ok then b.fill:SetVertexColor((lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2, 1) end
    if b.SetBackdropBorderColor then b:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1) end
    b.text:SetTextColor(txt[1], txt[2], txt[3])
    b.icon:SetDesaturated(b.off and true or false)
    b.icon:SetAlpha(b.off and 0.4 or over and 1 or 0.85)
end
-- icon and text together in the middle, a little lower while the button is held down
local function Middle(b, down)
    b.text:ClearAllPoints()
    b.text:SetPoint("CENTER", down and 10 or 9, down and -1 or 0)
end
local function Button(parent, text, w, yes)
    local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    b:SetSize(w, 28)
    b.kind = yes and "yes" or "no"
    if b.SetBackdrop then b:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 }) end
    b.fill = b:CreateTexture(nil, "BACKGROUND")
    b.fill:SetTexture("Interface\\Buttons\\WHITE8x8")
    b.fill:SetPoint("TOPLEFT", 3, -3)
    b.fill:SetPoint("BOTTOMRIGHT", -3, 3)
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.text:SetText(text)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(14, 14)
    b.icon:SetTexture(yes and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\Buttons\\Button-Backpack-Up")
    b.icon:SetPoint("RIGHT", b.text, "LEFT", -4, 0)
    Middle(b)
    Look(b)
    b:SetScript("OnEnter", function(self) Look(self, true) end)
    b:SetScript("OnLeave", function(self) Middle(self); Look(self) end)
    b:SetScript("OnMouseDown", function(self) if not self.off then Middle(self, true) end end)
    b:SetScript("OnMouseUp", function(self) Middle(self) end)
    return b
end

-- Left in the bag: the weaker ones for the same slot are not offered next. Only if it would have
-- become soulbound (kept to sell or to send) the next best one is still asked about.
local gone = {}
local function Leave(x, all)
    local asked = Asked()
    asked[x.key], gone[x.key] = { s = x.old, t = time() }, true
    if x.binds and not all then return end
    for _, k in ipairs(x.peers) do
        if not (asked[k] and asked[k].s < 0) then asked[k] = { s = x.old, t = time() } end
        gone[k] = true
    end
end

-- 1 Jan 2027 (Andreas: it takes long after "Equip"): the window waited a second before it looked again.
-- Now the row goes at once. moving = slot -> link: on its way, the server has not answered yet
local moving, movingTill = {}, 0
local function OnTheWay()
    for at, link in pairs(moving) do
        if UP.Bare(GetInventoryItemLink("player", at)) == link then moving[at] = nil end
    end
    if GetTime() >= movingTill then moving = {} end -- it did not work: show it again
    return next(moving) ~= nil
end

local function Equip(x)
    if InCombatLockdown() then Print(TX("Not in combat.", "Nicht im Kampf.")) return false end
    local info = C_Container.GetContainerItemInfo(x.bag, x.slot)
    if not info or UP.Bare(info.hyperlink) ~= x.link then B.Refresh() return false end -- moved meanwhile
    local fn = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    if not (fn and pcall(fn, x.full, x.at)) then
        Print(TX("The game did not let Fieldkit equip this. Please click it in your bag.", "Das Spiel hat das Anziehen nicht erlaubt. Bitte klicke das Teil in der Tasche an."))
        return false
    end
    -- what binds stays in the window until the player has confirmed it
    if not x.binds then moving[x.at], movingTill, x.sent = x.link, GetTime() + 1.5, true end
    return true
end

local function MakeRow(i)
    local r = CreateFrame("Frame", nil, f)
    r.line = r:CreateTexture(nil, "ARTWORK")
    r.line:SetHeight(1)
    r.line:SetPoint("TOPLEFT")
    r.line:SetPoint("TOPRIGHT")
    r.line:SetColorTexture(0.29, 0.25, 0.15, 1)
    r.cell = CreateFrame("Button", nil, r)
    r.cell:SetSize(44, 44)
    r.cell.edge = r.cell:CreateTexture(nil, "BACKGROUND")
    r.cell.edge:SetAllPoints()
    r.cell.icon = r.cell:CreateTexture(nil, "ARTWORK")
    r.cell.icon:SetPoint("TOPLEFT", 2, -2)
    r.cell.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    r.cell:SetScript("OnEnter", function(self)
        if not r.x then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetBagItem(r.x.bag, r.x.slot)
        GameTooltip:Show()
    end)
    r.cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local function Text(font, justify)
        local t = r:CreateFontString(nil, "OVERLAY", font)
        t:SetJustifyH(justify or "LEFT")
        if t.SetJustifyV then t:SetJustifyV("TOP") end
        return t
    end
    r.name, r.pct = Text("GameFontNormal"), Text("GameFontNormalLarge", "RIGHT")
    r.kind, r.stats, r.values, r.note = Text("GameFontDisableSmall"), Text("GameFontHighlight"), Text("GameFontHighlight", "RIGHT"), Text("GameFontHighlightSmall")
    r.pct:SetTextColor(0.25, 1, 0.25)
    r.note:SetTextColor(1, 0.72, 0.30)
    r.yes, r.no = Button(r, TX("Equip", "Anziehen"), 100, true), Button(r, "", 100)
    r.yes:SetScript("OnClick", function() if r.x and Equip(r.x) then B.Sent() end end)
    r.no:SetScript("OnClick", function() if r.x then Leave(r.x); B.Refresh() end end)
    rows[i] = r
    return r
end

local function Kind(x)
    local place = _G[x.loc] or ""
    local named = x.sub and x.sub ~= "" and x.sub ~= place and (x.class == 2 or (x.class == 4 and x.subID and x.subID >= 1 and x.subID <= 4 and x.loc ~= "INVTYPE_CLOAK"))
    return named and (place .. ", " .. x.sub) or place
end
local function Note(x)
    local t = {}
    if x.binds then t[#t + 1] = TX("Becomes soulbound when you equip it.", "Wird beim Anziehen seelengebunden.") end
    if x.two then t[#t + 1] = TX("Two-handed: your off-hand goes into the bag.", "Zweihändig: Was du in der Schildhand trägst, kommt in die Tasche.") end
    if x.who then
        local p = Percent(x.whoShare)
        t[#t + 1] = p and TX("Even better for %s: %s", "Für %s wäre es noch besser: %s"):format(x.who, p)
            or TX("%s has nothing in that slot yet.", "%s trägt auf diesem Platz noch nichts."):format(x.who)
    end
    return table.concat(t, "\n")
end
local function Diff(d) return (d.d > 0 and "|cff40ff40" or "|cffff5a4a") .. UP.Signed(d.d) .. "|r" end

-- 31 Dec 2026 (Andreas): what becomes soulbound has to be confirmed one by one, "Equip all" cannot do that. Only such items: the
-- button is grey. Some of them: it says what it does
local function AllOn()
    local loose = 0
    for _, x in ipairs(current) do if not x.binds then loose = loose + 1 end end
    allOn.off = loose == 0
    allOn.held = #current - loose
    allOn.text:SetText((loose == 0 or loose == #current) and TX("Equip all", "Alle anziehen") or TX("Equip all that do not bind (%d)", "Alle ohne Bindung anziehen (%d)"):format(loose))
    Look(allOn)
end

local function Fill()
    local n = math.min(#current, SHOW)
    local one = #current == 1
    local W = one and 340 or 580
    f:SetWidth(W)
    count:SetText(one and "" or TX("%d items", "%d Teile"):format(#current))
    for i = n + 1, #rows do rows[i]:Hide(); rows[i].x = nil end
    local y = -38
    for i = 1, n do
        local x, r = current[i], rows[i] or MakeRow(i)
        r.x = x
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 16, y)
        r:SetWidth(W - 32)
        r.line:SetShown(not one)
        for _, w in ipairs({ r.cell, r.name, r.pct, r.kind, r.stats, r.values, r.note, r.yes, r.no }) do w:ClearAllPoints() end
        local q = ITEM_QUALITY_COLORS[x.q] or ITEM_QUALITY_COLORS[1]
        r.cell.edge:SetColorTexture(q.r, q.g, q.b, 1)
        r.cell.icon:SetTexture(x.icon)
        r.name:SetText(x.name)
        r.name:SetTextColor(q.r, q.g, q.b)
        local pct = Percent(x.share)
        r.pct:SetText(pct or TX("slot was empty", "Platz leer"))
        r.kind:SetText(Kind(x))
        r.note:SetText(Note(x))
        local h
        if one then
            local a, b = {}, {}
            for j = 1, math.min(8, #x.diffs) do a[j], b[j] = UP.StatName(x.diffs[j].k), Diff(x.diffs[j]) end
            r.stats:SetText(table.concat(a, "\n"))
            r.values:SetText(table.concat(b, "\n"))
            r.values:Show()
            r.cell:SetPoint("TOPLEFT", 0, 0)
            r.pct:SetPoint("TOPRIGHT", 0, -4)
            r.name:SetWidth(W - 32 - 56 - 90)
            r.name:SetPoint("TOPLEFT", 56, -2)
            r.kind:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
            local top = math.max(52, 2 + r.name:GetStringHeight() + 3 + 12 + 8)
            r.stats:SetWidth(W - 32 - 80)
            r.stats:SetPoint("TOPLEFT", 0, -top)
            r.values:SetPoint("TOPRIGHT", 0, -top)
            h = top + math.max(12, r.stats:GetStringHeight()) + 10
            if r.note:GetText() ~= "" then
                r.note:SetWidth(W - 32)
                r.note:SetPoint("TOPLEFT", 0, -h)
                h = h + r.note:GetStringHeight() + 10
            end
            r.yes:SetWidth(120)
            r.yes:SetPoint("TOPLEFT", 0, -h)
            r.no:SetWidth(W - 32 - 128)
            r.no.text:SetText(TX("Leave in the bag", "In der Tasche lassen"))
            r.no:SetPoint("TOPRIGHT", 0, -h)
            h = h + 28
        else
            local a = {}
            for j = 1, math.min(6, #x.diffs) do a[j] = Diff(x.diffs[j]) .. " " .. UP.StatName(x.diffs[j].k) end
            r.stats:SetText(table.concat(a, "   "))
            r.values:Hide()
            local tw = W - 32 - 56 - 196
            r.cell:SetPoint("TOPLEFT", 0, -10)
            r.name:SetWidth(tw)
            r.name:SetPoint("TOPLEFT", 56, -10)
            r.name:SetText(x.name .. "  |cff40ff40" .. (pct or TX("slot was empty", "Platz leer")) .. "|r")
            r.pct:SetText("")
            r.pct:SetPoint("TOPRIGHT", 0, 0)
            r.kind:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
            r.stats:SetWidth(tw)
            r.stats:SetPoint("TOPLEFT", r.kind, "BOTTOMLEFT", 0, -3)
            h = 10 + r.name:GetStringHeight() + 3 + 12 + 3 + r.stats:GetStringHeight()
            if r.note:GetText() ~= "" then
                r.note:SetWidth(tw)
                r.note:SetPoint("TOPLEFT", r.stats, "BOTTOMLEFT", 0, -3)
                h = h + 3 + r.note:GetStringHeight()
            end
            h = math.max(54, h) + 10
            r.no:SetWidth(80)
            r.no.text:SetText(TX("Leave", "Lassen"))
            r.no:SetPoint("TOPRIGHT", 0, -18)
            r.yes:SetWidth(100)
            r.yes:SetPoint("RIGHT", r.no, "LEFT", -6, 0)
        end
        r:SetHeight(h)
        r:Show()
        y = y - h
    end
    more:SetShown(#current > n)
    if #current > n then
        more:SetText(TX("and %d more", "und %d weitere"):format(#current - n))
        more:ClearAllPoints()
        more:SetPoint("TOPLEFT", 16, y)
        y = y - 20
    end
    allOn:SetShown(not one)
    allOff:SetShown(not one)
    if not one then
        allOn:ClearAllPoints(); allOff:ClearAllPoints()
        allOn:SetPoint("TOPLEFT", 16, y - 4)
        AllOn()
        allOff:SetPoint("TOPRIGHT", -16, y - 4)
        y = y - 32
    end
    f:SetHeight(-y + 16)
end

local function Place()
    local p = S().bagPos
    f:ClearAllPoints()
    if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("TOP", UIParent, "TOP", 0, -160) end
end

local function Make()
    f = CreateFrame("Frame", "FieldkitBetter", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:Hide()
    f:SetSize(340, 200)
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
        f:SetBackdropColor(0.07, 0.063, 0.043, 0.97)
        f:SetBackdropBorderColor(0.50, 0.42, 0.25, 1)
    end
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        S().bagPos = { p, rp, x, y }
    end)
    title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText(TX("Better in your bags", "Besseres in deiner Tasche"))
    local x = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    x:SetPoint("TOPRIGHT", -2, -2)
    count = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    count:SetPoint("RIGHT", x, "LEFT", -4, 0)
    more = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    allOn = Button(f, TX("Equip all", "Alle anziehen"), 270, true)
    allOff = Button(f, TX("Leave all in the bags", "Alle in der Tasche lassen"), 270)
    allOn:SetScript("OnEnter", function(self)
        Look(self, true)
        if (self.held or 0) == 0 then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(self.off and TX("Please equip these one by one", "Bitte einzeln anziehen") or self.text:GetText(), 1, 1, 1)
        GameTooltip:AddLine(TX("What becomes soulbound has to be confirmed for every single item.", "Was beim Anziehen seelengebunden wird, musst du für jedes Teil einzeln bestätigen."), 1, 0.82, 0, true)
        GameTooltip:Show()
    end)
    allOn:SetScript("OnLeave", function(self)
        Middle(self)
        Look(self)
        GameTooltip:Hide()
    end)
    allOn:SetScript("OnClick", function(self)
        if self.off then return end
        local held = 0
        for _, i in ipairs(current) do
            -- what binds is decided one by one
            if i.binds then held = held + 1 elseif not Equip(i) then break end
        end
        B.Sent()
        if held > 0 then
            Print(held == 1 and TX("One item becomes soulbound when you equip it. Please decide for it by itself.", "Ein Teil wird beim Anziehen seelengebunden. Entscheide bitte einzeln.")
                or TX("%d items become soulbound when you equip them. Please decide one by one.", "%d Teile werden beim Anziehen seelengebunden. Entscheide bitte einzeln."):format(held))
        end
    end)
    allOff:SetScript("OnClick", function() f:Hide() end)
    -- closed in any way (button, x, Escape): do not ask about these again
    f:SetScript("OnHide", function(self)
        if self:IsShown() then return end -- only the whole interface was hidden
        if not quiet then for _, i in ipairs(current) do Leave(i, true) end end
        quiet, showAll, current = false, false, {}
    end)
    tinsert(UISpecialFrames, "FieldkitBetter")
end

local function Close() if f and f:IsShown() then quiet = true; f:Hide() end end

------------------------------------------------------------
-- When to look
------------------------------------------------------------
local ready, due = false, nil -- due = when the next look is planned
local Soon

function B.Refresh()
    if not ready or InCombatLockdown() then return end
    if not (On() or showAll) then Close() return end
    if UnitIsDeadOrGhost("player") or (_G.LootFrame and LootFrame:IsShown() and not (f and f:IsShown())) then return end
    if OnTheWay() then Soon(math.max(0.05, movingTill - GetTime())) return end
    local list, out = Find(showAll), {} -- "Leave" also takes it out of the list of /fk bags
    for _, x in ipairs(list) do if not (showAll and gone[x.key]) then out[#out + 1] = x end end
    if #out == 0 then Close() return end
    if not f then Make() end
    current = out
    if not f:IsShown() then Place() end
    Fill()
    f:Show()
end

-- an earlier look replaces a later one
function Soon(sec)
    if not ready then return end
    local at = GetTime() + (sec or 1)
    if due and due <= at then return end
    due = at
    C_Timer.After(sec or 1, function() if due == at then due = nil; B.Refresh() end end)
end

-- "Equip" was clicked: take the rows out now, look again when the game has put the items on
function B.Sent()
    local left = {}
    for _, x in ipairs(current) do if not x.sent then left[#left + 1] = x end end
    if #left == #current then return end
    current = left
    if #left == 0 then
        local all = showAll
        Close()
        showAll = all
    else
        Fill()
    end
    Soon(1.5)
end

-- /fk bags: everything better, also what was left in the bag before
function B.Toggle()
    if f and f:IsShown() then f:Hide() return end
    if InCombatLockdown() then Print(TX("Not in combat.", "Nicht im Kampf.")) return end
    showAll, gone = true, {}
    B.Refresh()
    if not (f and f:IsShown()) then
        showAll = false
        Print(TX("Nothing better in your bags.", "Nichts Besseres in deinen Taschen."))
    end
end
function B.ResetPlace() S().bagPos = nil; if f and f:IsShown() then Place() end end
function B.Switched() if On() then Soon(0.2) else Close() end end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "LOOT_CLOSED", "PLAYER_LEVEL_UP", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED", "GET_ITEM_INFO_RECEIVED", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, e)
    if e == "PLAYER_LOGIN" then
        C_Timer.After(8, function() -- Upgrades has read talents and weapon skills by then
            local c = Me()
            if not c then return end
            for k, a in pairs(c.bagAsk or {}) do if time() - (a.t or 0) > KEEP then c.bagAsk[k] = nil end end
            ready = true
            Soon()
        end)
    elseif e == "PLAYER_REGEN_DISABLED" then
        Close() -- comes back after the fight
    elseif e == "PLAYER_EQUIPMENT_CHANGED" then
        if not OnTheWay() then Soon(0.1) end
    elseif e ~= "GET_ITEM_INFO_RECEIVED" or waiting then
        Soon(e == "PLAYER_LEVEL_UP" and 2 or 1)
    end
end)
ns.Cmd.bags, ns.Cmd.taschen, ns.Cmd.tasche = B.Toggle, B.Toggle, B.Toggle
