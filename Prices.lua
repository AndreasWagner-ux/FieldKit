-- Fieldkit [Forever] - own auction house prices (0.6.0, 8 Dec 2026)
-- A full scan at the auction house (one click, or by itself when the AH opens), saved
-- account-wide per realm and faction: a bank character scans, every character with
-- Fieldkit sees the prices. Auctionator stays usable as a price source (settings).
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local P = {}
ns.Prices = P

local function L() return ns.L or {} end
local function DB() return ns.Core and ns.Core.DB and ns.Core.DB() end
local function S() local d = DB(); return d and d.settings or {} end

-- 8 Dec 2026: on Forever GetRealmName() came back empty (key "-Alliance"); fall back to the
-- normalized name, then to "Forever"
local function RealmName()
    local r = GetRealmName and GetRealmName() or ""
    if (not r or r == "") and GetNormalizedRealmName then r = GetNormalizedRealmName() or "" end
    if not r or r == "" then r = "Forever" end
    return r
end
local function RealmKey()
    return RealmName() .. "-" .. (UnitFactionGroup and UnitFactionGroup("player") or "?")
end

-- { t = time of the last full scan, n = number of prices, p = { [itemID] = copper per piece }, d = { [itemID] = time seen } }
local function Store()
    local db = DB()
    if not db then return nil end
    db.prices = db.prices or {}
    local k = RealmKey()
    -- take over a scan saved under the empty realm name
    local fac = UnitFactionGroup and UnitFactionGroup("player") or "?"
    if not db.prices[k] and db.prices["-" .. fac] then
        db.prices[k] = db.prices["-" .. fac]
        db.prices["-" .. fac] = nil
    end
    db.prices[k] = db.prices[k] or { t = 0, n = 0, p = {}, d = {} }
    return db.prices[k]
end
P.Store = Store

local function Days(t) return t and t > 0 and math.floor((time() - t) / 86400) or nil end

local function Own(id)
    local s = Store()
    local v = s and s.p[id]
    if v and v > 0 then return v, Days(s.d[id]) end
end

local function AuctionatorAPI()
    return Auctionator and Auctionator.API and Auctionator.API.v1
end
P.HasAuctionator = function() return AuctionatorAPI() ~= nil end

local function Aux(id)
    local A = AuctionatorAPI()
    if not (A and A.GetAuctionPriceByItemID) then return nil end
    local ok, p = pcall(A.GetAuctionPriceByItemID, "Fieldkit", id)
    if not (ok and type(p) == "number" and p > 0) then return nil end
    local age
    if A.GetAuctionAgeByItemID then
        local ok2, d = pcall(A.GetAuctionAgeByItemID, "Fieldkit", id)
        if ok2 and type(d) == "number" then age = d end
    end
    return p, age
end

-- price, age in days and where it came from ("fieldkit" / "auctionator")
-- source setting: "auto" (the newer of both), "fieldkit", "auctionator"
function P.Get(id)
    if not id then return nil end
    local src = S().priceSource or "auto"
    if src == "fieldkit" then
        local p, a = Own(id); if p then return p, a, "fieldkit" end
        return nil
    elseif src == "auctionator" then
        local p, a = Aux(id); if p then return p, a, "auctionator" end
        return nil
    end
    local p1, a1 = Own(id)
    local p2, a2 = Aux(id)
    if p1 and p2 then
        if (a2 or 99) < (a1 or 99) then return p2, a2, "auctionator" end
        return p1, a1, "fieldkit"
    end
    if p1 then return p1, a1, "fieldkit" end
    if p2 then return p2, a2, "auctionator" end
end

-- how old the price is, always with the time stamp (11 Dec 2026, Andreas):
-- "4 days old, from 05/12/26 14:05". Fieldkit's own scan knows the minute; Auctionator only
-- the day, so its prices get the date alone (with the time when it was the day of its last scan).
function P.When(id)
    local p, age, src = P.Get(id)
    if not p then return nil end
    local de = GetLocale() == "deDE"
    local t
    if src == "fieldkit" then
        local st = Store()
        t = st and st.d and st.d[id]
    end
    -- Auctionator keeps only the day per item, but the time of its last scan for all items
    -- (11 Dec 2026): a price from that same day very likely comes from that scan
    if src == "auctionator" and age then
        local sv = type(AUCTIONATOR_SAVEDVARS) == "table" and AUCTIONATOR_SAVEDVARS or nil
        local last
        for _, k in ipairs({ "TimeOfLastBrowseScan", "TimeOfLastReplicateScan", "TimeOfLastGetAllScan" }) do
            local v = sv and sv[k]
            if type(v) == "number" and v > 0 and (not last or v > last) then last = v end
        end
        if last and date("%Y%m%d", last) == date("%Y%m%d", time() - age * 86400) then t = last end
    end
    local stamp
    if t and t > 0 then
        age = math.floor((time() - t) / 86400)
        stamp = date("%d/%m/%y %H:%M", t)
    elseif age then
        stamp = date("%d/%m/%y", time() - age * 86400)
    end
    if not stamp then return nil end
    if age == 0 then
        return (de and "von heute, " or "from today, ") .. stamp
    end
    if de then
        return age .. (age == 1 and " Tag alt vom " or " Tage alt vom ") .. stamp
    end
    return age .. (age == 1 and " day old, from " or " days old, from ") .. stamp
end

-- are there any prices at all (for the chosen source)?
function P.Available()
    local src = S().priceSource or "auto"
    local s = Store()
    local own = s and (s.n or 0) > 0
    if src == "fieldkit" then return own end
    if src == "auctionator" then return P.HasAuctionator() end
    return own or P.HasAuctionator()
end

function P.Status()
    local db = DB()
    if not (db and db.prices) then return nil end
    local s = Store()
    if not s or (s.t or 0) == 0 then return nil end
    return s.t, s.n or 0
end

------------------------------------------------------------
-- The scan
------------------------------------------------------------
local scanning, lastAll = false, 0
local button
-- Forever uses the modern auction house (8 Dec 2026: the old event AUCTION_ITEM_LIST_UPDATE
-- does not exist there), so the modern full scan (ReplicateItems) comes first
local MODERN = (C_AuctionHouse and C_AuctionHouse.ReplicateItems) and true or false

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff8fbf5aFieldkit:|r " .. msg)
end

local function SetButton(text)
    if button then button:SetText(text) end
end

local function Finish(found)
    local s = Store()
    local now = time()
    local n = 0
    for id, v in pairs(found) do
        s.p[id] = v
        s.d[id] = now
        n = n + 1
    end
    -- 13 Dec 2026: an empty result is no scan (else the automatic scan waits 2 hours for nothing)
    if n > 0 then s.t = now end
    local total = 0
    for _ in pairs(s.p) do total = total + 1 end
    s.n = total
    scanning = false
    SetButton(L().SCAN_BUTTON or "Fieldkit: scan prices")
    Print((L().SCAN_DONE or "%d prices saved (all your characters see them).")
        :format(n))
    if ns.Core and ns.Core.RefreshMain then ns.Core.RefreshMain() end
    if ns.SettingsRefresh then ns.SettingsRefresh() end
end

-- read the result in small steps, so the game does not freeze
local function Read(num, info)
    local found, i = {}, 1
    local f = CreateFrame("Frame")
    f:SetScript("OnUpdate", function(self)
        local stop = math.min(num, i + 400)
        for k = i, stop do
            local ok, _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, itemID = pcall(info, k)
            if ok and itemID and buyout and buyout > 0 and count and count > 0 then
                local each = math.floor(buyout / count)
                if not found[itemID] or each < found[itemID] then found[itemID] = each end
            end
        end
        i = stop + 1
        SetButton(("%s %d%%"):format(L().SCAN_RUNNING or "Scanning", math.floor(math.min(1, i / math.max(1, num)) * 100)))
        if i > num then
            self:SetScript("OnUpdate", nil)
            Finish(found)
        end
    end)
end

local waitList = false
-- 13 Dec 2026 (Andreas: the button said "Waiting for the auction house" and nothing came):
-- the server answers a full scan only once every 15 minutes, also when another addon
-- (Auctionator) or our own automatic scan asked for it. The time of the last request is kept
-- (also over a reload), a click before that says how long to wait, and a request without an
-- answer gives up after 30 seconds instead of waiting forever.
local REPLICATE_GAP = 900
local function LastReplicate() return S().lastReplicate or 0 end
local function WaitMinutes()
    local left = REPLICATE_GAP - (time() - LastReplicate())
    return left > 0 and math.ceil(left / 60) or nil
end
P.WaitMinutes = WaitMinutes
function P.Scan(quiet)
    if scanning or waitList then return end
    if MODERN then
        local wait = WaitMinutes()
        if wait then
            if not quiet then
                Print((L().SCAN_WAIT_ALL or "A full scan is possible again in %d minutes."):format(wait))
            end
            return
        end
        waitList = true
        SetButton(L().SCAN_WAIT or "Waiting for the auction house ...")
        C_AuctionHouse.ReplicateItems()
        local asked = time()
        C_Timer.After(60, function()
            if waitList and not scanning and LastReplicate() <= asked then
                waitList = false
                SetButton(L().SCAN_BUTTON or "Fieldkit: scan prices")
                Print(L().SCAN_NO_ANSWER or "The auction house did not answer. A full scan works once every 15 minutes; try again later.")
            end
        end)
        return
    end
    if not (QueryAuctionItems and CanSendAuctionQuery) then return end
    local _, canAll = CanSendAuctionQuery()
    if not canAll then
        if not quiet then
            local left = lastAll > 0 and math.max(0, 900 - (time() - lastAll)) or nil
            Print(left and (L().SCAN_WAIT_ALL or "A full scan is possible again in %d minutes."):format(math.ceil(left / 60))
                or (L().SCAN_NOT_NOW or "The game does not allow a full scan right now (once every 15 minutes)."))
        end
        return
    end
    scanning = true
    waitList = true
    lastAll = time()
    SetButton(L().SCAN_WAIT or "Waiting for the auction house ...")
    QueryAuctionItems("", nil, nil, 0, nil, nil, true, false, nil)
end

local function MakeButton(host)
    if button and button:GetParent() == host then return end
    button = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
    button:SetSize(210, 20)
    -- like the FieldKit tab on the profession window: above the top right corner
    button:SetPoint("BOTTOMRIGHT", host, "TOPRIGHT", -30, 0)
    button:SetFrameLevel(host:GetFrameLevel() + 10)
    button:SetText(L().SCAN_BUTTON or "Fieldkit: scan prices")
    button:SetScript("OnClick", function() P.Scan(false) end)
    button:SetScript("OnEnter", function(self)
        -- 10 Dec 2026 (Andreas: the tooltip covered the button): the button sits above the AH
        -- window, near the top of the screen, so ANCHOR_TOP got pushed down over the button.
        -- Fill the tooltip first, then place it above the button if it fits, otherwise below.
        GameTooltip:SetOwner(self, "ANCHOR_NONE")
        GameTooltip:SetText("Fieldkit")
        GameTooltip:AddLine(L().SCAN_TIP or "Reads every auction once and keeps the cheapest price per item, for all your characters on this realm and faction.", 1, 1, 1, true)
        local t, n = P.Status()
        if t then
            GameTooltip:AddLine((L().SCAN_LAST or "Last scan: %s, %d prices"):format(date("%d.%m. %H:%M", t), n), 0.6, 0.8, 1)
        end
        GameTooltip:Show()
        GameTooltip:ClearAllPoints()
        local top = (self:GetTop() or 0) * self:GetEffectiveScale()
        local need = (GameTooltip:GetHeight() or 0) * GameTooltip:GetEffectiveScale()
        local screenTop = (UIParent:GetTop() or 0) * UIParent:GetEffectiveScale()
        if top + need + 4 <= screenTop then
            GameTooltip:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", 0, 2)
        else
            GameTooltip:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", 0, -2)
        end
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
end

local ev = CreateFrame("Frame")
-- only events this client knows (an unknown event is an error)
for _, e in ipairs({ "AUCTION_HOUSE_SHOW", MODERN and "REPLICATE_ITEM_LIST_UPDATE" or "AUCTION_ITEM_LIST_UPDATE" }) do
    pcall(ev.RegisterEvent, ev, e)
end
-- 8 Dec 2026 (Andreas: the scan started over at 100 %): the client sends
-- REPLICATE_ITEM_LIST_UPDATE more than once for one full scan. Read only once per request:
-- a request is Fieldkit's own scan or any other addon calling ReplicateItems (Auctionator).
local requested = false
local lastEvent, readSoon = 0, false
if MODERN and hooksecurefunc then
    hooksecurefunc(C_AuctionHouse, "ReplicateItems", function()
        requested = true
        S().lastReplicate = time()
    end)
end

ev:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_SHOW" then
        local host = _G.AuctionHouseFrame or _G.AuctionFrame
        if host then MakeButton(host) end
        if not scanning then waitList = false end
        if not scanning then
            local wait = WaitMinutes()
            SetButton((L().SCAN_BUTTON or "Fieldkit: scan prices") .. (wait and (" (" .. wait .. " min)") or ""))
        end
        -- by itself when the AH opens (setting), at most every 2 hours
        local s = Store()
        if S().autoScan and s and (time() - (s.t or 0)) > 7200 then
            C_Timer.After(1.5, function() P.Scan(true) end)
        end
    elseif event == "AUCTION_ITEM_LIST_UPDATE" and waitList and not MODERN then
        waitList = false
        local num = GetNumAuctionItems("list")
        Read(num or 0, function(k) return GetAuctionItemInfo("list", k) end)
    elseif event == "REPLICATE_ITEM_LIST_UPDATE" and requested and not scanning
        and (waitList or (S().priceSource or "auto") ~= "auctionator") then
        -- reading along only when Fieldkit's prices are used at all (not with "Auctionator")
        -- 8 Dec 2026: also when another addon (Auctionator's full scan) asked for it: then
        -- both read the same auctions at the same time and show the same prices
        -- 13 Dec 2026 (Andreas: the button went back without a scan): the client sends this
        -- event several times while the list fills, the first time often with 0 auctions.
        -- So wait until it has been quiet for 2 seconds, and do not read an empty list.
        lastEvent = GetTime()
        if readSoon then return end
        readSoon = true
        local function Try()
            if GetTime() - lastEvent < 2 then C_Timer.After(0.5, Try); return end
            readSoon = false
            if scanning or not requested then return end
            local num = C_AuctionHouse.GetNumReplicateItems() or 0
            if num == 0 then return end -- still empty: the next event brings the list
            requested = false
            waitList = false
            scanning = true
            SetButton(L().SCAN_WAIT or "Waiting for the auction house ...")
            Read(num, C_AuctionHouse.GetReplicateItemInfo)
        end
        C_Timer.After(2, Try)
    end
end)

------------------------------------------------------------
-- Item tooltips (8 Dec 2026, Andreas): without Auctionator there is no auction line in the
-- tooltip at all, so Fieldkit adds its own, marked as Fieldkit's and with its age.
-- With Auctionator installed nothing is added (Auctionator shows its own line).
------------------------------------------------------------
local function CoinText(c)
    c = math.floor((c or 0) + 0.5)
    if GetCoinTextureString then
        local ok, t = pcall(GetCoinTextureString, c)
        if ok and t then return t end
    end
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
    local t = {}
    if g > 0 then t[#t + 1] = g .. "g" end
    if s > 0 then t[#t + 1] = s .. "s" end
    if k > 0 or #t == 0 then t[#t + 1] = k .. "c" end
    return table.concat(t, " ")
end

local function OnItem(tooltip)
    if P.HasAuctionator() then return end
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
    if tooltip.fieldkitPrice or not tooltip.GetItem then return end
    local _, link = tooltip:GetItem()
    local id = link and tonumber(link:match("item:(%d+)"))
    local p = Own(id)
    if not p then return end
    tooltip.fieldkitPrice = true
    -- when the price was taken: date and time of the scan (8 Dec 2026, Andreas)
    local when = P.When(id) or "?"
    -- money with coin icons, as plain text: Blizzard's money frame (SetTooltipMoney) and
    -- tooltip:Show() from here taint the tooltip and break the loot window's sell price
    -- line ("secret number value", 8 Dec 2026). Blizzard sizes the tooltip by itself.
    local label = (L().TIP_AH or "Fieldkit: auction") .. ":"
    local note = " |cff999999(" .. when .. ")|r"
    pcall(tooltip.AddLine, tooltip, label .. " " .. CoinText(p) .. note, 1, 1, 1)
end

do
    -- right below Blizzard's sell price line (other addons add their lines later)
    if TooltipDataProcessor and TooltipDataProcessor.AddLinePostCall and Enum and Enum.TooltipDataLineType
        and Enum.TooltipDataLineType.SellPrice then
        pcall(TooltipDataProcessor.AddLinePostCall, Enum.TooltipDataLineType.SellPrice, function(tooltip) OnItem(tooltip) end)
    end
    -- items without a sell price: at the end
    if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItem)
    else
        GameTooltip:HookScript("OnTooltipSetItem", OnItem)
        if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipSetItem", OnItem) end
    end
    GameTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitPrice = nil end)
    if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitPrice = nil end) end
end
