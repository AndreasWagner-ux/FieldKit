-- Fieldkit [Forever] - gathering list (0.4.0)
-- A small window that stays on screen: one block per profession with the target
-- recipe(s) and the materials still missing, split into gather / vendor / make / AH.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data
local L = ns.L
local C -- ns.Core, set at login

-- Blizzard "Track recipe" (7 Dec 2026): the client wants (recipeID, tracked, isRecraft); without the
-- third value the call failed and nothing was ticked. True when the game took it.
local function TrackRecipe(id, on)
    local T = C_TradeSkillUI
    if not (id and T and T.SetRecipeTracked) then return false end
    local ok = pcall(T.SetRecipeTracked, id, on, false)
    if not ok then ok = pcall(T.SetRecipeTracked, id, on) end
    if not ok then return false end
    if T.IsRecipeTracked then
        local ok2, now = pcall(T.IsRecipeTracked, id, false)
        if ok2 and now ~= nil then return (now and true or false) == on end
    end
    return true
end


local G = {}
ns.Gather = G

local function GetInfo(item)
    if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(item) end
    return GetItemInfo(item)
end

local function Settings() return C.DB().settings end
local function Data() return C.Char().gather end

-- count in bags, or in bags and bank when switched on
local function Count(id)
    local bank = Settings().bank
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id, bank) or 0 end
    return GetItemCount and GetItemCount(id, bank) or 0
end

local function ProfName(key)
    local pr = C.Char().profs[key]
    if pr and pr.name then return pr.name end
    local p = D.PROFS[key]
    return p and p.names[GetLocale() == "deDE" and 2 or 1] or key
end

local function Money(c)
    if not c or c <= 0 then return "" end
    if GetCoinTextureString then return GetCoinTextureString(math.floor(c + 0.5)) end
    local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, math.floor(c) % 100
    local t = {}
    if g > 0 then t[#t + 1] = g .. "g" end
    if s > 0 then t[#t + 1] = s .. "s" end
    if k > 0 then t[#t + 1] = k .. "c" end
    return table.concat(t, " ")
end

------------------------------------------------------------
-- Which recipes go on the list
------------------------------------------------------------
local function RecipeKey(key, name) return key .. "|" .. name end

-- How many to plan for: gear 1, everything else a stack (settings), or what the
-- player set with the mouse wheel.
local function Amount(key, r, kind)
    local set = Data().amount[RecipeKey(key, r.name)]
    if set then return set end
    local classID = r.link and select(12, GetInfo(r.link))
    if classID == 2 or classID == 4 then return 1 end
    return Settings().stack or 10
end

local function HasReagents(r)
    return r.reagents and #r.reagents > 0
end

-- Recipes ticked with the Blizzard "track recipe" box (shown under the quests):
-- these are what the player wants to gather for. Returns key -> { recipe, ... }
local fromGame = {} -- recipes read straight from the game, by recipe ID
local function TrackedByProf()
    local T = C_TradeSkillUI
    local ids = {}
    if T and T.GetRecipesTracked then
        for _, recraft in ipairs({ false, true }) do
            local ok, list = pcall(T.GetRecipesTracked, recraft)
            if ok and type(list) == "table" then
                for _, id in ipairs(list) do ids[id] = true end
            end
        end
    end
    local out = {}
    if not next(ids) then return out end
    for key, rec in pairs(C.Char().recipes) do
        for _, r in ipairs(rec.list or {}) do
            if r.recipeID and ids[r.recipeID] then
                ids[r.recipeID] = nil
                out[key] = out[key] or {}
                table.insert(out[key], r)
            end
        end
    end
    -- tracked, but not seen in a scan yet: ask the game directly
    for id in pairs(ids) do
        if not fromGame[id] then
            local key, r = C.RecipeFromID(id)
            if key then fromGame[id] = { key = key, r = r } end
        end
        local g = fromGame[id]
        if g then
            out[g.key] = out[g.key] or {}
            table.insert(out[g.key], g.r)
        end
    end
    return out
end

-- targets: { { r, amount, kind = "track" | "pin" } } plus a suggestion when the
-- player chose nothing for this profession: { r, kind = "auto" | "skill" }
local function Targets(key, tracked)
    local out, seen = {}, {}
    for _, r in ipairs(tracked[key] or {}) do
        if HasReagents(r) and not seen[r.name] then
            seen[r.name] = true
            out[#out + 1] = { r = r, kind = "track" }
        end
    end
    local pins = Data().pins[key]
    local rec = C.Char().recipes[key]
    if pins and rec then
        for _, r in ipairs(rec.list or {}) do
            if pins[r.name] and HasReagents(r) and not seen[r.name] then
                seen[r.name] = true
                out[#out + 1] = { r = r, kind = "pin" }
            end
        end
    end
    for _, t in ipairs(out) do
        t.amount = Amount(key, t.r, t.kind)
        t.canMake = C.Craftable(t.r) -- what the bags make right now
    end
    if #out > 0 or not Settings().suggest then return out end
    local list = C.RatedList(key)
    if not list then return out end
    local suggestion
    do
        -- best gear upgrade first, then the best consumable, then anything else that helps
        local bestGear, bestCons, other
        for _, x in ipairs(list) do
            if x.rate.state == "up" and HasReagents(x.r) and x.r.link then
                if x.rate.gain then
                    if not bestGear or x.rate.gain > bestGear.rate.gain then bestGear = x end
                elseif x.cons then
                    if not bestCons or x.cons.score > bestCons.cons.score then bestCons = x end
                elseif not other then
                    other = x
                end
            end
        end
        local pick = bestGear or bestCons or other
        if pick then
            suggestion = { r = pick.r, kind = "auto" }
        else
            -- nothing makes the character stronger: a recipe that still gives skill points
            local skill
            for _, x in ipairs(list) do
                local o = D.DIFF_ORDER[x.r.kind] or 9
                if o <= 2 and HasReagents(x.r) then
                    if not skill or o < skill.o or (o == skill.o and x.r.name < skill.x.r.name) then
                        skill = { x = x, o = o }
                    end
                end
            end
            if skill then suggestion = { r = skill.x.r, kind = "skill" } end
        end
    end
    return out, suggestion
end

-- Put a recipe on the list: tick the Blizzard "track recipe" box if the game
-- has it, otherwise pin it in Fieldkit
function G.Add(key, r)
    local T = C_TradeSkillUI
    if r.recipeID and T and T.SetRecipeTracked and TrackRecipe(r.recipeID, true) then
        C_Timer.After(0.2, G.Refresh)
        return
    end
    local pins = Data().pins
    pins[key] = pins[key] or {}
    pins[key][r.name] = true
    G.Refresh()
end

-- Take a recipe off the list again
function G.Remove(key, t)
    local T = C_TradeSkillUI
    if t.r.recipeID and T and T.SetRecipeTracked then
        TrackRecipe(t.r.recipeID, false)
    end
    local pins = Data().pins
    if pins[key] then
        pins[key][t.r.name] = nil
        if not next(pins[key]) then pins[key] = nil end
    end
    C_Timer.After(0.2, function()
        G.Refresh()
        if C and C.RefreshMain then C.RefreshMain() end
        if ns.ListMarks then ns.ListMarks.Update() end
    end)
end

-- Professions that can be on the list: crafting professions this character has
function G.ProfKeys()
    local keys = {}
    local char = C and C.Char()
    if not char then return keys end
    for _, key in ipairs(D.ORDER) do
        local p = D.PROFS[key]
        -- 8 Dec 2026: gathering professions too, once they know a recipe (Forever's camping recipes)
        local rec = char.recipes[key]
        if (p.opener and (char.profs[key] or rec)) or (char.profs[key] and rec and rec.list and #rec.list > 0) then
            keys[#keys + 1] = key
        end
    end
    return keys
end

------------------------------------------------------------
-- Materials
------------------------------------------------------------
-- item ID -> known recipe that makes it (for "make intermediate items")
local function Producers()
    local map = {}
    for key, rec in pairs(C.Char().recipes) do
        for _, r in ipairs(rec.list or {}) do
            local id = C.LinkID(r.link)
            if id and HasReagents(r) and not map[id] then map[id] = { key = key, r = r } end
        end
    end
    return map
end

local SOURCE_ORDER = { gather = 1, vendor = 2, make = 3, ah = 4 }
local GATHER_KEYS = { "herbalism", "skinning", "mining", "fishing" }
G.GATHER_KEYS = GATHER_KEYS

-- Where does a material come from, and a short hint for the line
local function Source(id, producer)
    if producer then
        return "make", ProfName(producer.key)
    end
    local g = ns.GATHER[id]
    if g then
        local pr = C.Char().profs[g[1]]
        local pname = ProfName(g[1])
        if pr and pr.rank >= g[2] then
            return "gather", L.SKILL_OK:format(pname), g
        elseif pr then
            return "ah", L.SKILL_LOW:format(pname, pr.rank, g[2]), g
        end
        return "ah", L.NO_SKILL:format(pname), g
    end
    local seen = C.DB().vendorSeen
    if ns.VENDOR[id] or (seen and seen[id]) then
        return "vendor", seen and seen[id] and Money(seen[id]) or ""
    end
    return "ah", ""
end
G.Source = Source -- used by the Gold tab (Core.lua)

local lastNeeds = {} -- item ID -> { need, have } for the item tooltip

-- blocks: { key, name, targets, lines = { {id, need, have, source, hint, for} }, done, collapsed }
local function Build()
    local data = Data()
    local stock = {}
    local function Stock(id)
        if stock[id] == nil then stock[id] = Count(id) end
        return stock[id]
    end
    local producers = Settings().resolve and Producers() or {}
    local tracked = TrackedByProf()
    local blocks = {}
    wipe(lastNeeds)

    for _, key in ipairs(G.ProfKeys()) do
        if not data.off[key] then
            local targets, suggestion = Targets(key, tracked)
            if #targets > 0 or suggestion then
                -- add up what the targets need
                local need, order, forWhat, alt = {}, {}, {}, {}
                local function Add(rg, times, what)
                    local id = rg.ids[1]
                    if not need[id] then order[#order + 1] = id; need[id] = 0; forWhat[id] = {} end
                    need[id] = need[id] + rg.need * times
                    -- per recipe: how many it needs and how often it is planned (0.4.1)
                    local fw = forWhat[id][what] or { n = 0, times = 0 }
                    fw.n = fw.n + rg.need * times
                    fw.times = fw.times + times
                    forWhat[id][what] = fw
                    alt[id] = rg.ids
                end
                for _, t in ipairs(targets) do
                    for _, rg in ipairs(t.r.reagents) do Add(rg, t.amount, t.r.name) end
                end
                -- hand out what is in the bags, top to bottom; what is still missing
                -- of an item you make yourself adds its materials (two levels deep)
                local have, made = {}, {}
                local i = 1
                while i <= #order do
                    local id = order[i]
                    local h = 0
                    for _, a in ipairs(alt[id]) do
                        local s = Stock(a)
                        local take = math.min(s, need[id] - h)
                        if take > 0 then stock[a] = s - take; h = h + take end
                    end
                    have[id] = h
                    local missing = need[id] - h
                    local p = producers[id]
                    if missing > 0 and p and p.key and not made[id] and (made.depth or 0) < 12 then
                        made[id] = p
                        made.depth = (made.depth or 0) + 1
                        for _, rg in ipairs(p.r.reagents) do Add(rg, missing, p.r.name) end
                    end
                    i = i + 1
                end
                local lines = {}
                for _, id in ipairs(order) do
                    local n, h = need[id], have[id]
                    local tn = lastNeeds[id]
                    lastNeeds[id] = { need = (tn and tn.need or 0) + n, have = Count(id) }
                    if h < n then
                        local src, hint, g = Source(id, made[id])
                        local names = {}
                        for w, fw in pairs(forWhat[id]) do names[#names + 1] = { name = w, n = fw.n, times = fw.times } end
                        table.sort(names, function(a, b) return a.name < b.name end)
                        lines[#lines + 1] = { id = id, need = n, have = h, source = src, hint = hint,
                            gather = g, forWhat = names, maker = made[id] }
                    end
                end
                table.sort(lines, function(a, b)
                    local sa, sb = SOURCE_ORDER[a.source], SOURCE_ORDER[b.source]
                    if sa ~= sb then return sa < sb end
                    local na, nb = GetInfo(a.id) or "", GetInfo(b.id) or ""
                    if na ~= nb then return na < nb end
                    return a.id < b.id
                end)
                blocks[#blocks + 1] = {
                    key = key, name = ProfName(key), targets = targets, lines = lines, suggest = suggestion,
                    done = #targets > 0 and #lines == 0, collapsed = data.collapsed[key],
                }
            end
        end
    end
    -- gathering professions (8 Dec 2026, Andreas): always a block with what you carry,
    -- as long as it is switched on in the settings ("gather_<key>" in data.off)
    for _, key in ipairs(GATHER_KEYS) do
        local bk = "gather_" .. key
        if C.Char().profs[key] and not data.off[bk] then
            local list = {}
            for id, g in pairs(ns.GATHER) do
                if g[1] == key then
                    local n = Count(id)
                    if n > 0 then list[#list + 1] = { id = id, have = n } end
                end
            end
            table.sort(list, function(a, b)
                local na, nb = GetInfo(a.id) or "", GetInfo(b.id) or ""
                if na ~= nb then return na < nb end
                return a.id < b.id
            end)
            blocks[#blocks + 1] = {
                key = bk, name = ProfName(key), bag = list, targets = {}, lines = {},
                collapsed = data.collapsed[bk],
            }
        end
    end
    return blocks
end

------------------------------------------------------------
-- Window
------------------------------------------------------------
local BG, BORDER, ACCENT = { 0.06, 0.07, 0.09, 0.92 }, { 0.22, 0.26, 0.32 }, { 0.50, 0.83, 1.00 }
local SRC_COLOR = { gather = "40ff40", vendor = "ffd100", make = "80c0ff", ah = "ff8040" }
local ROW_H = 16

local win = CreateFrame("Frame", "FieldkitGatherFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
win:SetSize(320, 260)
win:SetPoint("RIGHT", UIParent, "RIGHT", -60, 60)
win:SetFrameStrata("MEDIUM")
win:SetClampedToScreen(true)
win:SetMovable(true)
win:SetResizable(true)
if win.SetResizeBounds then
    win:SetResizeBounds(200, 100, 700, 900)
else
    if win.SetMinResize then win:SetMinResize(200, 100) end
    if win.SetMaxResize then win:SetMaxResize(700, 900) end
end
if win.SetBackdrop then
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(BG[1], BG[2], BG[3], BG[4])
    win:SetBackdropBorderColor(BORDER[1], BORDER[2], BORDER[3], 1)
end
win:Hide()

-- title bar: drag to move
local bar = CreateFrame("Frame", nil, win)
bar:SetPoint("TOPLEFT", 1, -1)
bar:SetPoint("TOPRIGHT", -1, -1)
bar:SetHeight(20)
bar:EnableMouse(true)
bar:RegisterForDrag("LeftButton")
local barBg = bar:CreateTexture(nil, "BACKGROUND")
barBg:SetAllPoints()
barBg:SetColorTexture(0.10, 0.12, 0.15, 1)
local titleText = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
titleText:SetPoint("LEFT", 8, 0)
titleText:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
titleText:SetText(L.LIST_TITLE)

local function SavePlace()
    local d = Data()
    local point, _, rel, x, y = win:GetPoint()
    d.pos = { point, rel, x, y }
    d.size = { win:GetWidth(), win:GetHeight() }
end

bar:SetScript("OnDragStart", function() win:StartMoving() end)
bar:SetScript("OnDragStop", function() win:StopMovingOrSizing(); SavePlace() end)

local closeBtn = CreateFrame("Button", nil, bar)
closeBtn:SetSize(18, 18)
closeBtn:SetPoint("RIGHT", -2, 0)
closeBtn.text = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
closeBtn.text:SetPoint("CENTER")
closeBtn.text:SetText("x")
closeBtn:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 0.4, 0.4) end)
closeBtn:SetScript("OnLeave", function(self) self.text:SetTextColor(1, 1, 1) end)
closeBtn:SetScript("OnClick", function() G.Toggle(false) end)

-- gear: opens the settings window (Andreas, 4 Dec 2026)
local gearBtn = CreateFrame("Button", nil, bar)
gearBtn:SetSize(14, 14)
gearBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
gearBtn:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
gearBtn:SetHighlightTexture("Interface\\Buttons\\UI-OptionsButton", "ADD")
gearBtn:SetScript("OnClick", function() if ns.ToggleSettings then ns.ToggleSettings() end end)
gearBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L.SETTINGS, 1, 1, 1)
    GameTooltip:Show()
end)
gearBtn:SetScript("OnLeave", GameTooltip_Hide)

-- resize grip bottom right
local grip = CreateFrame("Button", nil, win)
grip:SetSize(14, 14)
grip:SetPoint("BOTTOMRIGHT", -1, 1)
grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
grip:SetFrameLevel(win:GetFrameLevel() + 10)
grip:SetScript("OnMouseDown", function() win:StartSizing("BOTTOMRIGHT") end)
grip:SetScript("OnMouseUp", function() win:StopMovingOrSizing(); SavePlace() end)
grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L.RESIZE_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end)
grip:SetScript("OnLeave", GameTooltip_Hide)

-- scrolling content (mouse wheel)
local scroll = CreateFrame("ScrollFrame", nil, win)
scroll:SetPoint("TOPLEFT", 6, -24)
scroll:SetPoint("BOTTOMRIGHT", -6, 14)

-- colour legend at the bottom (plan item 16, switch in the settings)
local legend = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
legend:SetPoint("BOTTOMLEFT", 8, 4)
legend:SetPoint("BOTTOMRIGHT", -18, 4)
legend:SetJustifyH("LEFT")
legend:SetWordWrap(false)
local function UpdateLegend()
    local on = false -- 8 Dec 2026: legend taken out again (Andreas)
    legend:SetShown(on)
    if on then
        legend:SetText("|cff40ff40" .. L.SRC_GATHER .. "|r  |cffffd100" .. L.SRC_VENDOR .. "|r  |cff80c0ff"
            .. L.SRC_MAKE .. "|r  |cffff8040" .. L.SRC_AH .. "|r   |cff999999" .. (L.LEG_LIST or "have / need") .. "|r")
    end
    scroll:SetPoint("BOTTOMRIGHT", -6, on and 20 or 14)
end
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(300, 10)
scroll:SetScrollChild(content)
scroll:EnableMouseWheel(true)
scroll:SetScript("OnMouseWheel", function(self, delta)
    local max = math.max(0, content:GetHeight() - self:GetHeight())
    self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * ROW_H * 3)))
end)

------------------------------------------------------------
-- Rows
------------------------------------------------------------
local rows = {}
local Render -- forward

local function RowEnter(self)
    local e = self.e
    if not e then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    if e.type == "header" then
        GameTooltip:AddLine(e.block.name, 1, 1, 1)
        GameTooltip:AddLine(e.block.bag and (L.BAG_TIP or "") or L.HEADER_TIP, 0.8, 0.8, 0.8, true)
    elseif e.type == "bag" then
        pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. e.mat.id)
        local p = ns.Prices and ns.Prices.Get(e.mat.id)
        if p then
            GameTooltip:AddLine(" ")
            GameTooltip:AddDoubleLine((L.BAG_WORTH or "%d in your bags, after AH cut"):format(e.mat.have),
                Money(math.floor(p * 0.95 * e.mat.have)), 1, 0.82, 0, 1, 1, 1)
        end
    elseif e.type == "bagempty" then
        GameTooltip:AddLine(L.BAG_EMPTY or "", 0.8, 0.8, 0.8, true)
    elseif e.type == "target" then
        local t = e.target
        if t.r.link and t.r.link:find("item:", 1, true) then
            pcall(GameTooltip.SetHyperlink, GameTooltip, t.r.link)
        else
            GameTooltip:AddLine(t.r.name, 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        local tip = (t.kind == "pin" and L.TARGET_TIP_PIN) or L.TARGET_TIP_TRACK
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(tip, 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L.TARGET_TIP_CAN:format(t.canMake or 0), (t.canMake or 0) > 0 and 0.25 or 1, (t.canMake or 0) > 0 and 1 or 0.4, (t.canMake or 0) > 0 and 0.25 or 0.4, true)
        GameTooltip:AddLine(L.TARGET_TIP_WHEEL, 0.5, 0.75, 1, true)
        GameTooltip:AddLine(L.TARGET_TIP_REMOVE, 0.5, 0.75, 1, true)
    elseif e.type == "suggest" then
        local t = e.block.suggest
        if t.r.link and t.r.link:find("item:", 1, true) then
            pcall(GameTooltip.SetHyperlink, GameTooltip, t.r.link)
        else
            GameTooltip:AddLine(t.r.name, 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(t.kind == "skill" and L.TARGET_TIP_SKILL or L.TARGET_TIP_AUTO, 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L.SUGGEST_TIP, 0.5, 0.75, 1, true)
    elseif e.type == "mat" then
        local m = e.mat
        if not pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. m.id) then
            GameTooltip:AddLine(GetInfo(m.id) or ("item " .. m.id), 1, 1, 1)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(L.MAT_TIP_FOR, 1, 0.82, 0)
        for _, w in ipairs(m.forWhat) do
            GameTooltip:AddDoubleLine("  " .. w.name .. " |cff999999(" .. w.times .. "x)|r", w.n, 1, 1, 1, 1, 1, 1)
        end
        GameTooltip:AddDoubleLine(L.MAT_TIP_TOTAL, m.need, 1, 0.82, 0, 1, 0.82, 0)
        GameTooltip:AddLine((Settings().bank and L.MAT_TIP_BANK or L.MAT_TIP_HAVE):format(Count(m.id)), 0.8, 0.8, 0.8)
        if m.source == "make" then
            GameTooltip:AddLine(L.MAT_TIP_MAKE:format(m.maker.r.name), 0.5, 0.75, 1, true)
        elseif m.gather then
            local pname = ProfName(m.gather[1])
            local pr = C.Char().profs[m.gather[1]]
            if m.source == "gather" then
                GameTooltip:AddLine(L.MAT_TIP_GATHER:format(pname), 0.25, 1, 0.25, true)
            elseif pr then
                GameTooltip:AddLine(L.MAT_TIP_GATHER_LOW:format(pname, m.gather[2], pr.rank), 1, 0.5, 0.25, true)
            else
                GameTooltip:AddLine(L.MAT_TIP_GATHER_NONE:format(pname), 1, 0.5, 0.25, true)
            end
            if m.source ~= "gather" then GameTooltip:AddLine(L.MAT_TIP_AH, 1, 0.5, 0.25, true) end
        elseif m.source == "vendor" then
            GameTooltip:AddLine(L.MAT_TIP_VENDOR, 1, 0.82, 0, true)
            local seen = C.DB().vendorSeen
            if seen and seen[m.id] then GameTooltip:AddLine(L.MAT_TIP_PRICE:format(Money(seen[m.id])), 1, 1, 1) end
            local v = G.NearestVendor and G.NearestVendor(m.id)
            if v then
                local zone = ""
                if C_Map and C_Map.GetMapInfo then
                    local ok, info = pcall(C_Map.GetMapInfo, v.map)
                    if ok and info and info.name then zone = info.name end
                end
                GameTooltip:AddLine(L.MAT_TIP_NEAREST:format(v.name or "?", zone, v.x, v.y)
                    .. (v.seen and "" or (" |cff999999" .. L.NOT_CONFIRMED .. "|r")), 1, 1, 1, true)
                GameTooltip:AddLine(L.MAT_TIP_ARROW, 0.5, 0.75, 1, true)
            else
                GameTooltip:AddLine(L.MAT_TIP_NO_VENDOR, 0.6, 0.6, 0.6, true)
            end
        else
            GameTooltip:AddLine(L.MAT_TIP_AH, 1, 0.5, 0.25, true)
        end
    end
    GameTooltip:Show()
end

local function RowClick(self, button)
    local e = self.e
    if not e then return end
    if e.type == "mat" and IsModifiedClick and IsModifiedClick("CHATLINK") then
        local _, link = GetInfo(e.mat.id)
        if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
        return
    end
    if e.type == "header" and button ~= "RightButton" then
        local d = Data()
        d.collapsed[e.block.key] = (not d.collapsed[e.block.key]) or nil
        Render()
    elseif e.type == "suggest" and button ~= "RightButton" then
        G.Add(e.block.key, e.block.suggest.r)
    elseif e.type == "target" then
        -- 7 Dec 2026: any click takes it off, everywhere (Blizzard box, star in Fieldkit)
        G.Remove(e.block.key, e.target)
    elseif e.type == "mat" and e.mat.source == "vendor" then
        -- arrow to the nearest vendor (0.4.1); right-click removes it
        if button == "RightButton" then
            if C.ClearWaypoint then C.ClearWaypoint() end
        else
            local v = G.NearestVendor(e.mat.id)
            if v and C.SetWaypoint then
                local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
                local okI, tex = pcall(fn, e.mat.id)
                C.SetWaypoint({ map = v.map, x = v.x, y = v.y, name = v.name, title = L.VENDOR_TITLE,
                    icon = okI and tex or nil })
            else
                C.Print(L.MAT_TIP_NO_VENDOR)
            end
        end
    end
end

-- planned amount of a target recipe (mouse wheel, or the - and + buttons: plan item 17)
local function ChangeAmount(e, delta)
    local t = e.target
    local d = Data()
    local k = RecipeKey(e.block.key, t.r.name)
    local step = IsShiftKeyDown() and 5 or 1
    d.amount[k] = math.max(1, math.min(200, (t.amount or 1) + delta * step))
    G.Refresh()
end

local function RowWheel(self, delta)
    local e = self.e
    if e and e.type == "target" then
        ChangeAmount(e, delta)
        if GameTooltip:IsOwned(self) then RowEnter(self) end
    else
        scroll:GetScript("OnMouseWheel")(scroll, delta)
    end
end

local function CheckClick(self)
    local key = self:GetParent().e and self:GetParent().e.block.key
    if not key then return end
    Data().off[key] = true
    G.Refresh()
    if ns.SettingsRefresh then ns.SettingsRefresh() end
end

local function GetRow(i)
    local row = rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, content)
    row:SetHeight(ROW_H)
    row.hl = row:CreateTexture(nil, "HIGHLIGHT")
    row.hl:SetAllPoints()
    row.hl:SetColorTexture(1, 1, 1, 0.06)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.bg:SetColorTexture(0.12, 0.15, 0.19, 1)
    -- checkbox for header rows
    row.check = CreateFrame("Button", nil, row)
    row.check:SetSize(12, 12)
    row.check:SetPoint("LEFT", 3, 0)
    row.check.box = row.check:CreateTexture(nil, "ARTWORK")
    row.check.box:SetAllPoints()
    row.check.box:SetColorTexture(BORDER[1], BORDER[2], BORDER[3], 1)
    row.check.fill = row.check:CreateTexture(nil, "OVERLAY")
    row.check.fill:SetPoint("TOPLEFT", 2, -2)
    row.check.fill:SetPoint("BOTTOMRIGHT", -2, 2)
    row.check.fill:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
    row.check:SetScript("OnClick", CheckClick)
    row.check:SetScript("OnEnter", function(self) RowEnter(self:GetParent()) end)
    row.check:SetScript("OnLeave", GameTooltip_Hide)
    row.tag = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.tag:SetJustifyH("LEFT")
    row.tag:SetWidth(62)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.hint = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.hint:SetJustifyH("RIGHT")
    row.hint:SetWordWrap(false)
    row.cnt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.cnt:SetJustifyH("RIGHT")
    row.cnt:SetWidth(52)
    row.cnt:SetPoint("RIGHT", -2, 0)
    -- - and + for the amount of a target recipe
    local function Step(label, delta)
        local b = CreateFrame("Button", nil, row)
        b:SetSize(12, ROW_H)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b.text:SetText(label)
        b.text:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
        b:SetScript("OnClick", function(self) local e = self:GetParent().e; if e and e.type == "target" then ChangeAmount(e, delta) end end)
        b:SetScript("OnEnter", function(self)
            self.text:SetTextColor(1, 1, 1)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L.AMOUNT_TIP or "Amount to make. Shift + click: 5 at a time.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self) self.text:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3]); GameTooltip:Hide() end)
        b:Hide()
        return b
    end
    row.minus = Step("-", -1)
    row.plus = Step("+", 1)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", RowClick)
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", RowWheel)
    rows[i] = row
    return row
end

local function ItemText(id)
    local name = GetInfo(id)
    return name or ("item " .. id)
end

local blocksCache = {}

Render = function()
    if not C or not C.Char() then return end
    UpdateLegend()
    local width = math.max(180, scroll:GetWidth())
    content:SetWidth(width)
    local showHint = width >= 290
    local entries = {}
    local anyProf = #G.ProfKeys() > 0
    local data = Data()
    for _, b in ipairs(blocksCache) do
        b.collapsed = data.collapsed[b.key]
        entries[#entries + 1] = { type = "header", block = b }
        if not b.collapsed then
            if b.suggest then
                entries[#entries + 1] = { type = "suggest", block = b }
            end
            for _, t in ipairs(b.targets) do
                entries[#entries + 1] = { type = "target", block = b, target = t }
            end
            for _, m in ipairs(b.lines) do
                entries[#entries + 1] = { type = "mat", block = b, mat = m }
            end
            if b.bag then
                for _, m in ipairs(b.bag) do entries[#entries + 1] = { type = "bag", block = b, mat = m } end
                if #b.bag == 0 then entries[#entries + 1] = { type = "bagempty", block = b } end
            end
        end
    end
    local message
    if #entries == 0 then
        local allOff = anyProf
        for _, k in ipairs(G.ProfKeys()) do if not data.off[k] then allOff = false end end
        message = allOff and L.ALL_OFF or L.NO_TARGETS
    end

    local y = 0
    local n = 0
    for _, e in ipairs(entries) do
        n = n + 1
        local row = GetRow(n)
        row.e = e
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        row:SetWidth(width)
        row.tag:ClearAllPoints()
        row.name:ClearAllPoints()
        row.hint:ClearAllPoints()
        row.check:Hide()
        row.bg:Hide()
        row.tag:SetText("")
        row.hint:SetText("")
        row.cnt:SetText("")
        row.minus:Hide(); row.plus:Hide()
        row.cnt:ClearAllPoints(); row.cnt:SetPoint("RIGHT", -2, 0); row.cnt:SetWidth(52)
        if e.type == "header" then
            local b = e.block
            row.bg:Show()
            row.check:Show()
            row.name:SetPoint("LEFT", 20, 0)
            row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            local arrow = b.collapsed and "+ " or "- "
            local text = "|cffffd100" .. arrow .. b.name .. "|r"
            if b.bag then
                text = text .. "  |cff999999" .. (L.IN_BAGS or "in your bags") .. (b.collapsed and (" (" .. #b.bag .. ")") or "") .. "|r"
            elseif b.done then
                text = text .. "  |cff40ff40" .. L.ALL_THERE .. "|r"
            elseif b.collapsed then
                text = text .. "  |cff999999(" .. #b.lines .. ")|r"
            end
            row.name:SetText(text)
            if b.done and b.collapsed == nil and #b.targets == 1 then
                row.cnt:SetText("|cff40ff40" .. b.targets[1].amount .. "x|r")
            end
        elseif e.type == "target" then
            local t = e.target
            row.name:SetPoint("LEFT", 12, 0)
            row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            local color = e.block.done and "40ff40" or "ffffff"
            local mark = t.kind == "pin" and " |cff80c0ff*|r" or ""
            -- right side: how many the bags make now, then the planned amount
            local can = t.canMake or 0
            row.plus:ClearAllPoints(); row.plus:SetPoint("RIGHT", -2, 0); row.plus:Show()
            row.cnt:ClearAllPoints(); row.cnt:SetPoint("RIGHT", row.plus, "LEFT", 0, 0); row.cnt:SetWidth(30)
            row.minus:ClearAllPoints(); row.minus:SetPoint("RIGHT", row.cnt, "LEFT", 0, 0); row.minus:Show()
            row.hint:SetPoint("RIGHT", row.minus, "LEFT", -4, 0)
            row.hint:SetWidth(76)
            row.hint:SetText("|cff" .. (can > 0 and "40ff40" or "999999") .. L.CAN_MAKE:format(can) .. "|r")
            row.name:ClearAllPoints()
            row.name:SetPoint("LEFT", 12, 0)
            row.name:SetPoint("RIGHT", row.hint, "LEFT", -4, 0)
            row.name:SetText("|cff" .. color .. "» " .. t.r.name .. "|r" .. mark)
            row.cnt:SetText("|cff" .. color .. "x" .. t.amount .. "|r")
        elseif e.type == "bag" then
            -- gathered goods in your bags: count, and what they are worth at the AH
            local m = e.mat
            row.name:SetPoint("LEFT", 12, 0)
            local p = ns.Prices and ns.Prices.Get(m.id)
            if showHint and p then
                row.hint:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
                row.hint:SetWidth(math.min(110, width * 0.3))
                row.hint:SetText("|cff999999" .. Money(math.floor(p * 0.95 * m.have)) .. "|r")
                row.name:SetPoint("RIGHT", row.hint, "LEFT", -4, 0)
            else
                row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            end
            row.name:SetText(ItemText(m.id))
            row.cnt:SetText("|cffffd100" .. m.have .. "|r")
        elseif e.type == "bagempty" then
            row.name:SetPoint("LEFT", 12, 0)
            row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            row.name:SetText("|cff999999" .. (L.BAG_EMPTY or "nothing in your bags yet") .. "|r")
        elseif e.type == "suggest" then
            local t = e.block.suggest
            row.name:SetPoint("LEFT", 12, 0)
            row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            local mark = t.kind == "skill" and (" " .. L.SKILL_TAG) or ""
            row.name:SetText("|cff999999" .. L.SUGGEST:format(t.r.name .. mark) .. "|r")
            row.cnt:SetText("|cff40ff40[+]|r")
        else
            local m = e.mat
            row.tag:SetPoint("LEFT", 12, 0)
            local label = (m.source == "gather" and L.SRC_GATHER) or (m.source == "vendor" and L.SRC_VENDOR)
                or (m.source == "make" and L.SRC_MAKE) or L.SRC_AH
            row.tag:SetText("|cff" .. SRC_COLOR[m.source] .. label .. "|r")
            row.name:SetPoint("LEFT", row.tag, "RIGHT", 2, 0)
            if showHint and m.hint ~= "" then
                row.hint:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
                row.hint:SetWidth(math.min(110, width * 0.3))
                local hc = m.source == "gather" and "40ff40" or (m.gather and "ff8040" or "999999")
                row.hint:SetText("|cff" .. hc .. m.hint .. "|r")
                row.name:SetPoint("RIGHT", row.hint, "LEFT", -4, 0)
            else
                row.name:SetPoint("RIGHT", row.cnt, "LEFT", -4, 0)
            end
            row.name:SetText(ItemText(m.id))
            local hc = m.have > 0 and "ffd100" or "ff4040"
            row.cnt:SetText("|cff" .. hc .. m.have .. "|r / " .. m.need)
        end
        row:Show()
        y = y + ROW_H + (e.type == "header" and 2 or 0)
    end
    if message then
        n = n + 1
        local row = GetRow(n)
        row.e = nil
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        row:SetWidth(width)
        row.check:Hide()
        row.bg:Hide()
        row.minus:Hide(); row.plus:Hide()
        row.tag:SetText("")
        row.hint:SetText("")
        row.cnt:SetText("")
        row.name:ClearAllPoints()
        row.name:SetPoint("TOPLEFT", 4, 0)
        row.name:SetWidth(width - 8)
        row.name:SetWordWrap(true)
        row.name:SetText("|cff999999" .. message .. "|r")
        row:SetHeight(math.max(ROW_H, row.name:GetStringHeight() + 4))
        row:Show()
        y = y + row:GetHeight()
    end
    for i = n + 1, #rows do rows[i]:Hide(); rows[i].e = nil end
    -- reset what the message row changed
    for i = 1, n - (message and 1 or 0) do
        rows[i].name:SetWordWrap(false)
        rows[i]:SetHeight(ROW_H)
    end
    content:SetHeight(math.max(y, 10))
    local max = math.max(0, y - scroll:GetHeight())
    if scroll:GetVerticalScroll() > max then scroll:SetVerticalScroll(max) end
end

win:SetScript("OnSizeChanged", function() if win:IsShown() then Render() end end)

------------------------------------------------------------
-- Show, hide, refresh
------------------------------------------------------------
local function InCombat()
    return InCombatLockdown() or UnitAffectingCombat("player")
end

local function UpdateShown()
    if not C or not C.Char() then return end
    local s = Settings()
    local show = s.gatherShow and (s.gatherCombat or not InCombat())
    win:SetShown(show and true or false)
end

function G.Refresh()
    if not C or not C.Char() then return end
    local ok, result = pcall(Build)
    if ok then
        blocksCache = result
    else
        C.Print("gathering list: " .. tostring(result))
        blocksCache = {}
    end
    if win:IsShown() then Render() end
end

local pending = false
local function SoonRefresh(delay)
    if pending then return end
    pending = true
    C_Timer.After(delay or 0.4, function()
        pending = false
        G.Refresh()
    end)
end

function G.Toggle(on)
    local s = Settings()
    if on == nil then on = not s.gatherShow end
    s.gatherShow = on and true or false
    UpdateShown()
    if win:IsShown() then G.Refresh() end
    if ns.SettingsRefresh then ns.SettingsRefresh() end
end

function G.TogglePin(key, name)
    local pins = Data().pins
    pins[key] = pins[key] or {}
    pins[key][name] = (not pins[key][name]) or nil
    if not next(pins[key]) then pins[key] = nil end
    G.Refresh()
end

function G.ResetPlace()
    local d = Data()
    d.pos, d.size = nil, nil
    win:ClearAllPoints()
    win:SetSize(320, 260)
    win:SetPoint("CENTER", UIParent, "CENTER", 200, 0)
    SavePlace()
end

function G.UpdateShown()
    UpdateShown()
    if win:IsShown() then G.Refresh() end
end

win:SetScript("OnShow", function() Render() end)

------------------------------------------------------------
-- Item tooltip: how many the list still needs
------------------------------------------------------------
local function OnItemTooltip(tooltip)
    if not C or not C.Char() or not Settings().matTip then return end
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
    if not tooltip.GetItem then return end
    local _, link = tooltip:GetItem()
    local id = C.LinkID(link)
    local n = id and lastNeeds[id]
    if n and n.need > 0 and not tooltip.fieldkitDone then
        tooltip.fieldkitDone = true
        tooltip:AddLine(L.ITEM_TIP:format(n.need, n.have), 0.56, 0.75, 0.35)
        tooltip:Show()
    end
end

local function HookTooltips()
    if TooltipDataProcessor and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemTooltip)
    else
        GameTooltip:HookScript("OnTooltipSetItem", OnItemTooltip)
        if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipSetItem", OnItemTooltip) end
    end
    GameTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitDone = nil end)
    if ItemRefTooltip then ItemRefTooltip:HookScript("OnTooltipCleared", function(self) self.fieldkitDone = nil end) end
end

------------------------------------------------------------
-- Vendor prices: remember what vendors sell
------------------------------------------------------------
-- Where you stand right now: map, x, y (0..100)
local function PlayerSpot()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
    local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or type(map) ~= "number" then return end
    local ok2, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not ok2 or not pos or not pos.GetXY then return end
    local ok3, x, y = pcall(pos.GetXY, pos)
    if not ok3 or type(x) ~= "number" or type(y) ~= "number" then return end
    return map, x * 100, y * 100
end

-- Continent and world coordinates of a map point (to compare distances across zones)
local function WorldPos(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not ok or not cont or not pos then return end
    local px, py = pos.x, pos.y
    if pos.GetXY then px, py = pos:GetXY() end
    if type(px) ~= "number" then return end
    return cont, px, py
end

-- Nearest vendor that sells an item: your own sightings first, then the bundled list
-- (ns.VendorData, from ForeverDB, if present). Returns a waypoint table or nil.
function G.NearestVendor(itemID)
    local cands = {}
    for npc, v in pairs(C.DB().vendorNpcs or {}) do
        if v.items and v.items[itemID] and v.map then
            cands[#cands + 1] = { map = v.map, x = v.x, y = v.y, name = v.name, seen = true, npc = npc }
        end
    end
    local VD = ns.VendorData
    if VD and VD.items and VD.items[itemID] then
        local fac = UnitFactionGroup and UnitFactionGroup("player")
        fac = (fac == "Horde" and "H") or (fac == "Alliance" and "A") or nil
        for _, npc in ipairs(VD.items[itemID]) do
            local v = VD.npcs[npc]
            local mine = C.DB().vendorNpcs and C.DB().vendorNpcs[npc]
            -- only vendors of your faction or neutral ones
            if v and not mine and (not fac or v[5] == "B" or v[5] == fac) then
                cands[#cands + 1] = { map = v[2], x = v[3], y = v[4], name = v[1], seen = v[6] and true or false, npc = npc }
            end
        end
    end
    if #cands == 0 then return nil end
    local pm, px, py = PlayerSpot()
    local pc, wx, wy
    if pm then pc, wx, wy = WorldPos(pm, px, py) end
    local best, bestScore
    for _, c in ipairs(cands) do
        local score
        local cc, cx, cy = WorldPos(c.map, c.x, c.y)
        if pc and cc == pc and cx then
            score = math.sqrt((cx - wx) ^ 2 + (cy - wy) ^ 2)
        elseif pm and c.map == pm then
            score = math.sqrt((c.x - px) ^ 2 + (c.y - py) ^ 2)
        else
            score = 1e9 -- other continent
        end
        if not c.seen then score = score + 1e6 end -- confirmed vendors first
        if not bestScore or score < bestScore then best, bestScore = c, score end
    end
    best.far = bestScore and bestScore >= 1e9
    return best
end

-- Remember the vendor you opened: name, place and everything they sell (0.4.1)
local function LearnVendorNpc()
    local db = C.DB()
    local guid = UnitGUID and UnitGUID("npc")
    if type(guid) ~= "string" then return end
    local ok, unitType, _, _, _, _, npcID = pcall(strsplit, "-", guid)
    npcID = ok and tonumber(npcID)
    if not npcID or (unitType ~= "Creature" and unitType ~= "Vehicle") then return end
    local map, x, y = PlayerSpot()
    if not map then return end
    db.vendorNpcs = db.vendorNpcs or {}
    local v = { name = UnitName("npc"), map = map, x = x, y = y, items = {} }
    local n = GetMerchantNumItems and GetMerchantNumItems() or 0
    for i = 1, n do
        local id = C.LinkID(GetMerchantItemLink(i))
        if id then v.items[id] = true end
    end
    if type(v.name) == "string" then db.vendorNpcs[npcID] = v end
end

local function LearnVendor()
    local db = C.DB()
    db.vendorSeen = db.vendorSeen or {}
    pcall(LearnVendorNpc)
    local n = GetMerchantNumItems and GetMerchantNumItems() or 0
    for i = 1, n do
        local id = C.LinkID(GetMerchantItemLink(i))
        if id then
            local price, quantity
            if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
                local ok, info = pcall(C_MerchantFrame.GetItemInfo, i)
                if ok and info then price, quantity = info.price, info.stackCount end
            end
            if not price and GetMerchantItemInfo then
                local _, _, p, q = GetMerchantItemInfo(i)
                price, quantity = p, q
            end
            if price and price > 0 then db.vendorSeen[id] = price / math.max(1, quantity or 1) end
        end
    end
end

------------------------------------------------------------
-- Events
------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, name in ipairs({
    "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE", "CRAFT_SHOW", "CRAFT_CLOSE",
    "SKILL_LINES_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "GET_ITEM_INFO_RECEIVED",
    "MERCHANT_SHOW", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "TRACKED_RECIPE_UPDATE",
}) do
    pcall(ev.RegisterEvent, ev, name)
end

ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        C = ns.Core
        if not C or not C.Char() then return end
        local d = Data()
        if d.size then win:SetSize(d.size[1], d.size[2]) end
        if d.pos then
            win:ClearAllPoints()
            win:SetPoint(d.pos[1], UIParent, d.pos[2], d.pos[3], d.pos[4])
        end
        HookTooltips()
        -- give the item data a moment to arrive
        C_Timer.After(3, function()
            G.Refresh()
            UpdateShown()
        end)
        return
    end
    if not C or not C.Char() then return end
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        UpdateShown()
    elseif event == "MERCHANT_SHOW" then
        pcall(LearnVendor)
        SoonRefresh()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if win:IsShown() then SoonRefresh(1) end
    else
        SoonRefresh(event:find("TRADE_SKILL") and 0.6 or 0.4)
    end
end)
