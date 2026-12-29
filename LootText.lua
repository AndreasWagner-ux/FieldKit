-- Fieldkit [Forever] - loot text (14 Dec 2026, Andreas)
-- Whatever you loot floats up above your character and fades: icon, "+2 Kupfererz" and how
-- many you now carry. Green = this character can use it for its professions (ore and stone
-- for a miner and blacksmith), yellow = good for another of your characters, grey = the rest.
-- Switch in the setup (Wegweiser). While the setup is open a frame shows where it starts:
-- drag it to move the start point.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local LT = {}
ns.LootText = LT

local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end
local function S() return FieldkitDB and FieldkitDB.settings or {} end
local function On() return S().lootText ~= false end

local RISE = 80      -- pixels it floats up
local TIME = 2.6     -- seconds on screen
local FADE = 1.0     -- the last second fades out
local GAP = 0.35     -- seconds between two lines that come at once

------------------------------------------------------------
-- What is it good for? green: this character, yellow: another of mine
------------------------------------------------------------
local useBy, builtAt = {}, 0  -- item id -> { [charKey] = true }
local function MyKey() return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?") end
local function Build()
    if GetTime() - builtAt < 30 then return end
    builtAt = GetTime()
    wipe(useBy)
    local RD = ns.RecipeData and ns.RecipeData.profs or {}
    for ck, c in pairs((FieldkitDB and FieldkitDB.chars) or {}) do
        for key in pairs(c.profs or {}) do
            -- materials of every recipe of the profession (smelting for miners too)
            for _, e in pairs(RD[key] or {}) do
                local r = e[11]
                if r then
                    for i = 1, #r, 2 do
                        local t = useBy[r[i]]
                        if not t then t = {}; useBy[r[i]] = t end
                        t[ck] = true
                    end
                end
            end
        end
        -- what the character gathers itself (herbs, ore, leather, fish)
        for id, g in pairs(ns.GATHER or {}) do
            if c.profs and c.profs[g[1]] then
                local t = useBy[id]
                if not t then t = {}; useBy[id] = t end
                t[ck] = true
            end
        end
    end
end
function LT.Dirty() builtAt = 0 end

-- "green", "yellow" or "grey"
local function Kind(id)
    Build()
    local t = useBy[id]
    if not t then return "grey" end
    local me = MyKey()
    if t[me] then return "green" end
    for ck in pairs(t) do
        local c = FieldkitDB.chars[ck]
        if c and not c.hidden then return "yellow" end
    end
    return "grey"
end
local COLOR = { green = "|cff40ff40", yellow = "|cffffd100", grey = "|cffa0a0a0" }

------------------------------------------------------------
-- The floating lines
------------------------------------------------------------
local anchor = CreateFrame("Frame", "FieldkitLootAnchor", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
anchor:SetSize(220, 24)
anchor:SetFrameStrata("HIGH")
anchor:SetMovable(true)
anchor:SetClampedToScreen(true)
anchor:RegisterForDrag("LeftButton")
if anchor.SetBackdrop then
    anchor:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    anchor:SetBackdropColor(0, 0, 0, 0.5)
    anchor:SetBackdropBorderColor(1, 0.82, 0, 0.8)
end
anchor.text = anchor:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
anchor.text:SetPoint("CENTER")
anchor.text:SetText(TX("Fieldkit loot text (drag)", "Fieldkit Beute-Text (ziehen)"))
anchor:EnableMouse(false)
anchor:SetAlpha(0)
anchor:Show()

local function Place()
    local p = S().lootPos
    anchor:ClearAllPoints()
    anchor:SetPoint("CENTER", UIParent, "CENTER", p and p[1] or 0, p and p[2] or 60)
end

anchor:SetScript("OnDragStart", function(self) if self.movable then GameTooltip:Hide(); self:StartMoving() end end)
anchor:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    local mx, my = UIParent:GetCenter()
    if x and mx then S().lootPos = { math.floor(x - mx + 0.5), math.floor(y - my + 0.5) } end
    Place()
end)

-- 29 Dec 2026 (Andreas): what is this field for? (takes the mouse only while the setup is open)
anchor:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(TX("Loot text", "Beute-Text"), 1, 1, 1)
    GameTooltip:AddLine(TX("Whatever you loot floats up from here and fades, with the number you now carry.",
        "Was du erbeutest, schwebt von hier nach oben und verblasst, mit der Anzahl, die du jetzt dabeihast."), 1, 0.82, 0, true)
    GameTooltip:AddLine(TX("Green: for this character's professions", "Grün: für die Berufe dieses Charakters"), 0.25, 1, 0.25, true)
    GameTooltip:AddLine(TX("Yellow: for another of your characters", "Gelb: für einen anderen deiner Charaktere"), 1, 0.82, 0, true)
    GameTooltip:AddLine(TX("Grey: the rest", "Grau: der Rest"), 0.63, 0.63, 0.63, true)
    GameTooltip:AddLine(TX("Drag: move the start point. This field is only visible while the setup is open.",
        "Ziehen: Startpunkt verschieben. Das Feld siehst du nur bei offenem Setup."), 0.5, 0.75, 1, true)
    GameTooltip:Show()
end)
anchor:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- shown with a frame while the setup is open, so it can be moved
function LT.SetMovable(on)
    anchor.movable = on and On() or false
    anchor:EnableMouse(anchor.movable)
    if not anchor.movable and GameTooltip:IsOwned(anchor) then GameTooltip:Hide() end
    anchor:SetAlpha(anchor.movable and 1 or 0)
    anchor:SetFrameStrata(anchor.movable and "FULLSCREEN_DIALOG" or "HIGH") -- the setup is modal
    Place()
end

local pool, live = {}, {}
local function Line()
    local l = table.remove(pool)
    if l then return l end
    l = CreateFrame("Frame", nil, UIParent)
    l:SetSize(400, 22)
    l:SetFrameStrata("HIGH")
    l.icon = l:CreateTexture(nil, "ARTWORK")
    l.icon:SetSize(20, 20)
    l.text = l:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    l.text:SetShadowOffset(1, -1)
    l.text:SetShadowColor(0, 0, 0, 1)
    l.icon:SetPoint("RIGHT", l.text, "LEFT", -6, 0)
    l.text:SetPoint("CENTER", l, "CENTER", 13, 0)
    l:EnableMouse(false)
    return l
end

local nextStart = 0
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self)
    local now = GetTime()
    local i = 1
    while i <= #live do
        local l = live[i]
        local t = now - l.t0
        if t < 0 then
            l:SetAlpha(0)
            i = i + 1
        elseif t >= TIME then
            l:Hide()
            table.remove(live, i)
            pool[#pool + 1] = l
        else
            local k = t / TIME
            -- quick start, slower at the top
            local up = RISE * (1 - (1 - k) * (1 - k))
            l:ClearAllPoints()
            l:SetPoint("CENTER", anchor, "CENTER", 0, up)
            l:SetAlpha(t > TIME - FADE and (TIME - t) / FADE or 1)
            i = i + 1
        end
    end
    if #live == 0 then self:Hide() end
end)

local function ItemIcon(id)
    local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
    local ok, tex = pcall(fn, id)
    return ok and tex or 134400
end

local function Count(id)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    local ok, n = pcall(fn, id)
    return ok and n or nil
end

-- the total is read again whenever the bags change while the line is still floating
local function SetText(l)
    local have = Count(l.id)
    if have and have < l.qty then have = l.qty end -- the bags are behind: you have at least what you just got
    l.text:SetText(l.head .. (have and ("  |cffd0d0d0(" .. TX("total ", "insgesamt ") .. have .. ")|r") or ""))
end

function LT.Show(id, qty, name)
    if not On() then return end
    Place()
    local l = Line()
    local now = GetTime()
    l.t0 = math.max(now, nextStart)
    nextStart = l.t0 + GAP
    local kind = Kind(id)
    l.icon:SetTexture(ItemIcon(id))
    l.icon:SetDesaturated(kind == "grey")
    l.id, l.qty = id, qty or 1
    l.head = COLOR[kind] .. "+" .. l.qty .. " " .. (name or ("Item " .. id)) .. "|r"
    SetText(l)
    l:ClearAllPoints()
    l:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    l:SetAlpha(0)
    l:Show()
    live[#live + 1] = l
    driver:Show()
end

------------------------------------------------------------
-- Reading the loot messages: only your own ("Ihr erhaltet Beute: ...")
------------------------------------------------------------
-- 28 Dec 2026 (Andreas: two sharp claws looted, the text said 0 and then 1): the message can come
-- well before the item is in the bag, 0.4 s were not always enough. So wait for the bags to change,
-- at most 1.5 s; and a line that is already floating corrects itself (SetText).
local lastBags = 0
local function WhenInBags(t0, fn)
    C_Timer.After(0.1, function()
        if lastBags >= t0 or GetTime() - t0 >= 1.5 then fn() else WhenInBags(t0, fn) end
    end)
end
local patterns
local function Pattern(fmt)
    if type(fmt) ~= "string" then return nil end
    local p = fmt:gsub("%%%d%$", "%%")                       -- %1$s -> %s
    p = p:gsub("([%(%)%.%[%]%*%+%-%?%^%$])", "%%%1")          -- magic characters
    p = p:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
    return "^" .. p .. "$"
end
local function Patterns()
    if patterns then return patterns end
    patterns = {}
    for k, g in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_CREATED_SELF_MULTIPLE",
        "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_CREATED_SELF" }) do
        local p = Pattern(_G[g])
        if p then patterns[#patterns + 1] = { p, k } end
    end
    return patterns
end

local function OnLoot(msg)
    if type(msg) ~= "string" or not msg:find("|Hitem:", 1, true) then return end
    for _, e in ipairs(Patterns()) do
        local p, k = e[1], e[2]
        local link, qty = msg:match(p)
        if link then
            local id = tonumber(link:match("|Hitem:(%d+)"))
            if not id then return end
            qty = tonumber(qty) or 1
            local name = link:match("|h%[(.-)%]|h") or link
            -- 25 Dec 2026: who else wants to know (Farm.lua), not for what you made yourself
            if k ~= 3 and k ~= 6 then for _, fn in ipairs(ns.OnLoot or {}) do pcall(fn, id, qty) end end
            WhenInBags(GetTime() - 0.2, function() pcall(LT.Show, id, qty, name) end)
            return
        end
    end
end

LT._OnLoot = OnLoot -- for tests

local ev = CreateFrame("Frame")
ev:RegisterEvent("CHAT_MSG_LOOT")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("SKILL_LINES_CHANGED")
ev:SetScript("OnEvent", function(_, event, msg)
    if event == "CHAT_MSG_LOOT" then
        pcall(OnLoot, msg)
    elseif event == "BAG_UPDATE_DELAYED" then
        lastBags = GetTime()
        for _, l in ipairs(live) do SetText(l) end
    elseif event == "PLAYER_LOGIN" then
        Place()
    else
        LT.Dirty()
    end
end)

-- /fk beute: a test line
function LT.Test()
    local id = 2770 -- Copper Ore
    local name = (C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(id)) or (GetItemInfo and GetItemInfo(id)) or TX("Copper Ore", "Kupfererz")
    local was = S().lootText
    S().lootText = true
    LT.Show(id, 2, name)
    S().lootText = was
end
