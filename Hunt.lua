-- Fieldkit [Forever] - where do I find it: the page with the picture, and the hunting map (25 Dec 2026, Andreas)
-- Page (inside the overview): on the left everything the profession gathers, in the middle the animal in 3D
-- or the map of the zone with glowing spots, on the right what it leaves and who needs it, below the five
-- best places for this character. "Take me there" starts the round (Farm.lua).
-- Hunting map: the same zone in big, with the best spots numbered as a round.
-- Places: Classic data from CMaNGOS (NexusDB), GatherMate2 if installed, and everything you find yourself.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local PL = ns.Places

local HU = {}
ns.Hunt = HU

local TX = ns.TX
local function FK() return ns.FK end
local function S() return FieldkitDB and FieldkitDB.settings or {} end
local function U() return ns.Vendors and ns.Vendors.Util end
local GOLD, GREY, GREEN, YELLOW = "|cffffd100", "|cff9d9d9d", "|cff5fd75f", "|cfff2c94c"
local MEDIA = "Interface\\AddOns\\Fieldkit\\"
local WHITE = "Interface\\Buttons\\WHITE8x8"

------------------------------------------------------------
-- places
------------------------------------------------------------
local function DBGet(name, ...)
    local f = ns.DB and rawget(ns.DB, name)
    if not f then return {} end -- an older NexusDB
    local ok, t = pcall(f, ...)
    return ok and t or {}
end
-- "123456..." -> { { 0.123, 0.456, weight }, ... }
local function Add(out, text, weight)
    for a, b in text:gmatch("(%d%d%d)(%d%d%d)") do out[#out + 1] = { a / 1000, b / 1000, weight } end
end
local function AddOwn(out, items, map, weight)
    local n = 0
    for _, id in ipairs(items) do
        local w = PL.Found(id, map)
        if w then
            n = n + w[1]
            if w[4] then Add(out, w[4], weight) else out[#out + 1] = { w[2], w[3], weight } end
        end
    end
    return n
end

-- the best spots: where the most weight is close together. The point given back is a real one near the
-- middle, so the arrow never leads into a lake.
local RADIUS = 0.075
local function Clusters(pts, count)
    local left, out, near2 = {}, {}, RADIUS * RADIUS
    for i, p in ipairs(pts) do left[i] = p end
    while #left > 0 and #out < count do
        local top, sum = nil, 0
        local step = math.max(1, math.floor(#left / 90)) -- enough candidates, never a stutter
        local X, Y, many = {}, {}, #left
        for i, p in ipairs(left) do X[i], Y[i] = p[1], p[2] end
        for i = 1, #left, step do
            local ax, ay, n = X[i], Y[i], 0
            for j = 1, many do
                local dx = ax - X[j]
                if dx < RADIUS and dx > -RADIUS then
                    local dy = (ay - Y[j]) * 0.667
                    if dx * dx + dy * dy < near2 then n = n + left[j][3] end
                end
            end
            if n > sum then top, sum = left[i], n end
        end
        if not top then break end
        local rest, near, sx, sy = {}, {}, 0, 0
        for _, b in ipairs(left) do
            local dx, dy = top[1] - b[1], (top[2] - b[2]) * 0.667
            local d = dx * dx + dy * dy
            if d < RADIUS * RADIUS then near[#near + 1] = b; sx, sy = sx + b[1], sy + b[2] end
            if d >= RADIUS * RADIUS * 1.7 then rest[#rest + 1] = b end
        end
        sx, sy = sx / #near, sy / #near
        local best, bd
        for _, b in ipairs(near) do
            local d = (b[1] - sx) ^ 2 + (b[2] - sy) ^ 2
            if not bd or d < bd then best, bd = b, d end
        end
        out[#out + 1] = { x = best[1], y = best[2], sum = sum, n = #near, kind = best[4] }
        left = rest
    end
    return out
end

-- the round: from where you stand always to the next one
local function Round(spots, x, y)
    local left, out = {}, {}
    for i, s in ipairs(spots) do left[i] = s end
    if not x then x, y = spots[1] and spots[1].x or 0, spots[1] and spots[1].y or 0 end
    while #left > 0 do
        local bi, bd
        for i, s in ipairs(left) do
            local d = (s.x - x) ^ 2 + ((s.y - y) * 0.667) ^ 2
            if not bd or d < bd then bi, bd = i, d end
        end
        local s = table.remove(left, bi)
        out[#out + 1] = s
        x, y = s.x, s.y
    end
    return out
end
HU.Round = Round

local function MyPlace(map)
    if not (C_Map and C_Map.GetPlayerMapPosition) then return end
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not ok or not pos or not pos.GetXY then return end
    local x, y = pos:GetXY()
    if type(x) ~= "number" or (issecretvalue and issecretvalue(x)) or (x == 0 and y == 0) then return end
    return x, y
end
HU.MyPlace = MyPlace

------------------------------------------------------------
-- cards: { map, title, sub, kind, lo, hi, pts, spots, loot = { { item, percent } }, state, model, score, own }
------------------------------------------------------------
local OWN_ENOUGH = 10 -- from so many animals of your own on, your numbers count
local function KindName(k)
    local n = DBGet("AnimalKinds")[k]
    return n and TX(n[1], n[2]) or TX("Animals", "Tiere")
end

local function SkinCards(row, skill, level)
    local animals, out = DBGet("Animals"), {}
    local a1, a2 = row.items[1], row.items[2]
    local hunt = FieldkitDB and FieldkitDB.hunt or {}
    local known = {}
    for map, list in pairs(DBGet("AnimalSpots")) do
        known[map] = true
        if PL.Mine(map) then
            local kinds = {}
            for npc, text in pairs(list) do
                local a = animals[npc]
                if a then
                    local p1, p2 = 0, 0
                    for i = 6, #a, 2 do
                        if a[i] == a1 then p1 = a[i + 1] elseif a[i] == a2 then p2 = a[i + 1] end
                    end
                    if p1 + p2 > 4 then
                        -- 1 = now, 3 = the skill or the level is not enough yet
                        local now = skill >= PL.Hide(a[2]) and a[2] <= level + 3
                        local key = a[1] .. (now and 1 or 3)
                        local g = kinds[key]
                        if not g then
                            g = { map = map, kind = a[1], state = now and 1 or 3, lo = 99, hi = 0, pts = {}, w = {}, n = 0, top = 0,
                                own = { 0, {} }, skill = 999 }
                            kinds[key] = g
                        end
                        local c = #text / 6
                        g.lo, g.hi, g.n = math.min(g.lo, a[2]), math.max(g.hi, a[3]), g.n + c
                        g.skill = math.min(g.skill, PL.Hide(a[2]))
                        for i = 6, #a, 2 do g.w[a[i]] = (g.w[a[i]] or 0) + a[i + 1] * c end
                        if c > g.top then g.top, g.model, g.npc = c, a[4], npc end
                        Add(g.pts, text, (p1 + p2) / 100)
                        local h = hunt[npc]
                        if h then
                            g.own[1] = g.own[1] + h[1]
                            for id, k in pairs(h[2]) do g.own[2][id] = (g.own[2][id] or 0) + k end
                        end
                    end
                end
            end
            for _, g in pairs(kinds) do
                if g.n >= 6 then
                    g.spots = Clusters(g.pts, 5)
                    g.score = 0
                    for i = 1, math.min(3, #g.spots) do g.score = g.score + g.spots[i].sum end
                    g.title = KindName(g.kind)
                    g.lv = g.lo == g.hi and tostring(g.lo) or (g.lo .. "-" .. g.hi)
                    g.loot = {}
                    if g.own[1] >= OWN_ENOUGH then
                        for id, k in pairs(g.own[2]) do g.loot[#g.loot + 1] = { id, k / g.own[1] * 100 } end
                    else
                        for id, w in pairs(g.w) do if w / g.n >= 1 then g.loot[#g.loot + 1] = { id, w / g.n } end end
                    end
                    table.sort(g.loot, function(x, y) if x[2] ~= y[2] then return x[2] > y[2] end return x[1] < y[1] end)
                    g.found = AddOwn(g.pts, row.items, map, 0.5)
                    out[#out + 1] = g
                end
            end
        end
    end
    -- zones the data does not know (the new ones of Forever): what you found there
    for _, id in ipairs(row.items) do
        for map in pairs(FieldkitDB and FieldkitDB.found and FieldkitDB.found[id] or {}) do
            if not known[map] then
                known[map] = true
                local g = { map = map, state = 1, pts = {}, loot = {}, title = TX("Your finds", "Deine Funde"), own = { 0, {} }, n = 0, skill = 1 }
                g.found = AddOwn(g.pts, row.items, map, 1)
                g.spots = Clusters(g.pts, 5)
                g.score = g.found / 3
                if g.found >= 3 then out[#out + 1] = g end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.state ~= b.state then return a.state < b.state end
        if a.state == 3 and a.lo ~= b.lo then return (a.lo or 0) < (b.lo or 0) end
        if a.score ~= b.score then return a.score > b.score end
        return a.map < b.map
    end)
    return out
end

local function NodeCards(key, row)
    local out = {}
    local id = row.items[1]
    local data = key ~= "fishing" and DBGet("NodeSpots", id) or {}
    for order, z in ipairs(row.zones) do
        local g = { map = z.map, title = PL.Zone(z.map), lv = z.lv, state = z.state, high = z.high, tip = z.tip, pts = {}, loot = {}, zone = true }
        if key ~= "fishing" then
            for _, p in ipairs(PL.GatherMate(key, id, z.map)) do g.pts[#g.pts + 1] = { p[1], p[2], 1 } end
            if #g.pts == 0 and data[z.map] then Add(g.pts, data[z.map], 1) end
        end
        g.n = #g.pts
        g.found = AddOwn(g.pts, row.items, z.map, 1)
        g.spots = Clusters(g.pts, 5)
        g.score = -order / 100
        for i = 1, math.min(4, #g.spots) do g.score = g.score + g.spots[i].sum end
        out[#out + 1] = g
    end
    table.sort(out, function(a, b)
        if a.state ~= b.state then return a.state < b.state end
        return a.score > b.score
    end)
    return out
end

------------------------------------------------------------
-- 25 Dec 2026 (Andreas): cloth, cooking ingredients and everything else that normal enemies drop.
-- key "loot": no profession needed. A row knows its own key, so a page can mix them.
------------------------------------------------------------
local function Rank(key)
    if key == "loot" then return 999 end
    local c = FK().Char()
    local pr = c and c.profs and c.profs[key]
    return pr and pr.rank or 0
end
local function Drops(id)
    local f = ns.DB and rawget(ns.DB, "Drops")
    if not f then return nil end
    local ok, t, inside = pcall(f, id)
    if ok then return t, inside end
end
local dropCache = {}
-- does an enemy this character can fight drop it often enough?
local function CanDrop(id)
    local v = dropCache[id]
    if v == nil then
        v = false
        local fac = FK().Faction()
        for _, p in ipairs(Drops(id) or {}) do
            if (p[8] == "" or p[8] == fac) and PL.Mine(p[1]) then v = true break end
        end
        dropCache[id] = v
    end
    return v
end
HU.IsDrop = function(id)
    if InCombatLockdown() and dropCache[id] == nil then return false end
    if CanDrop(id) then return true end
    for _, box in pairs(DBGet("Inside")) do if box == id then return true end end
    return false
end
local function WhoName(k)
    local n = DBGet("DropNames")[k]
    return n and TX(n[1], n[2]) or TX("Enemies", "Gegner")
end
-- what the characters need that the same enemies drop in the same zone
local function SameRound(map, who, not_)
    local out, seen = {}, {}
    for _, c in pairs(FieldkitDB and FieldkitDB.chars or {}) do
        local sh = not c.hidden and c.gather and c.gather.share
        for id in pairs(sh and sh.mats or {}) do
            if id ~= not_ and not seen[id] then
                seen[id] = true
                for _, p in ipairs(Drops(id) or {}) do
                    if p[1] == map and p[2] == who then out[#out + 1] = { id, p[5] } break end
                end
            end
        end
    end
    table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    return out
end
local function DropCards(row, level)
    local out, fac = {}, FK().Faction()
    local id = row.items[1]
    local list, inside = Drops(id)
    for _, p in ipairs(list or {}) do
        if (p[8] == "" or p[8] == fac) and PL.Mine(p[1]) then
            local g = { map = p[1], title = WhoName(p[2]), who = p[2], lo = p[3], hi = p[4], n = p[6], model = p[7],
                state = p[3] <= level + 3 and 1 or 3, pts = {}, spots = {}, loot = { { inside or id, p[5] } }, score = 0 }
            g.lv = g.lo == g.hi and tostring(g.lo) or (g.lo .. "-" .. g.hi)
            for x, y, n in p[9]:gmatch("(%d%d%d)(%d%d%d)(%d%d)") do
                g.spots[#g.spots + 1] = { x = x / 1000, y = y / 1000, n = tonumber(n) }
                if #g.spots <= 3 then g.score = g.score + n * p[5] / 100 end
            end
            -- all above your level: only when nothing better is there
            if g.lo > level then g.score = g.score * 0.3 elseif (g.lo + g.hi) / 2 > level + 4 then g.score = g.score * 0.7 end
            Add(g.pts, p[10], 1)
            g.found = AddOwn(g.pts, { inside or id }, p[1], 1)
            for i, s in ipairs(SameRound(p[1], p[2], id)) do if i <= 3 then g.loot[i + 1] = { s[1], s[2], nil, true } end end
            out[#out + 1] = g
        end
    end
    table.sort(out, function(a, b)
        if a.state ~= b.state then return a.state < b.state end
        if a.state == 3 and a.lo ~= b.lo then return a.lo < b.lo end
        if a.score ~= b.score then return a.score > b.score end
        return a.map < b.map
    end)
    return out
end

local cache = {}
function HU.Dirty() cache = {} end
local function Cards(key, row, skill, level)
    local k = key .. row.items[1] .. ":" .. skill .. ":" .. level
    local c = cache[k]
    if c and GetTime() - c.t < 60 then return c end
    -- an older NexusDB without the animals: at least the zones
    c = key == "loot" and DropCards(row, level) or key == "skinning" and next(DBGet("AnimalSpots")) and SkinCards(row, skill, level) or NodeCards(key, row)
    c.t = GetTime()
    cache[k] = c
    return c
end

-- what else this character can pick up in a zone: { { item, places }, ... }
local function Beside(map, not_)
    local out, c = {}, FK().Char()
    for _, key in ipairs({ "herbalism", "mining" }) do
        local pr = c and c.profs and c.profs[key]
        if pr then
            for _, r in ipairs(HU.rows and HU.rows[key] or {}) do
                local id = r.items[1]
                local text = id ~= not_ and (r.skill or 1) <= (pr.rank or 0) and DBGet("NodeSpots", id)[map]
                if text and #text >= 90 then out[#out + 1] = { id, #text / 6 } end
            end
        end
    end
    table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
    return out
end

local function Often(p)
    return p >= 45 and TX("very often", "sehr oft") or p >= 20 and TX("often", "oft") or p >= 8 and TX("sometimes", "manchmal") or TX("rare", "selten")
end
local function Many(n)
    return n >= 14 and (GREEN .. TX("very many", "sehr viele")) or n >= 7 and (GREEN .. TX("many", "viele")) or (YELLOW .. TX("some", "einige"))
end

------------------------------------------------------------
-- the picture of a zone: the game's own map, glowing spots, the round, and you
------------------------------------------------------------
local function Box(f, r, g, b, a, er, eg, eb)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(r, g, b, a or 1)
    f:SetBackdropBorderColor(er or 0.5, eg or 0.42, eb or 0.25, 1)
end
local function Panel(parent, r, g, b, a, er, eg, eb)
    local f = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    Box(f, r or 0.09, g or 0.075, b or 0.05, a, er, eg, eb)
    return f
end
local function Text(parent, font, justify)
    local t = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    t:SetJustifyH(justify or "LEFT")
    t:SetWordWrap(false)
    return t
end

local MapView = {}
MapView.__index = MapView
local function Pool(list, i, make)
    local t = list[i]
    if not t then t = make(); list[i] = t end
    t:Show()
    return t
end
local function HideFrom(list, i) for k = i, #list do list[k]:Hide() end end

local function NewMap(parent, w, h, big)
    local v = setmetatable({ w = w, h = h, big = big, tiles = {}, known = {}, glow = {}, dots = {}, marks = {} }, MapView)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w, h)
    if f.SetClipsChildren then f:SetClipsChildren(true) end
    v.frame = f
    local bg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetAllPoints(); bg:SetColorTexture(0.07, 0.11, 0.1, 1)
    v.canvas = CreateFrame("Frame", nil, f)
    v.shade = CreateFrame("Frame", nil, f)
    v.shade:SetAllPoints()
    v.dim = v.shade:CreateTexture(nil, "BACKGROUND")
    v.dim:SetAllPoints(); v.dim:SetColorTexture(0.03, 0.05, 0.05, 1)
    v.over = CreateFrame("Frame", nil, v.canvas)
    v.over:SetAllPoints()
    v.none = Text(f, "GameFontDisable", "CENTER")
    v.none:SetPoint("CENTER")
    v.me = v.over:CreateTexture(nil, "OVERLAY", nil, 7)
    v.me:SetTexture("Interface\\Minimap\\MinimapArrow")
    v.me:SetSize(big and 34 or 26, big and 34 or 26)
    v.me:Hide()
    local t = 0
    f:SetScript("OnUpdate", function(_, dt)
        t = t + dt
        if t < 0.2 then return end
        t = 0
        v:Me()
    end)
    return v
end

function MapView:Me()
    local x, y
    if self.map then x, y = MyPlace(self.map) end
    if x and x > 0 and x < 1 and y > 0 and y < 1 and self.cw then
        self.me:ClearAllPoints()
        self.me:SetPoint("CENTER", self.canvas, "TOPLEFT", x * self.cw, -y * self.ch)
        local face = GetPlayerFacing and GetPlayerFacing()
        if type(face) == "number" and not (issecretvalue and issecretvalue(face)) then self.me:SetRotation(face) end
        self.me:Show()
    else
        self.me:Hide()
    end
end

-- the pictures of the map come from the game, the discovered parts lie over the empty map
function MapView:Art(map)
    local layers = C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(map)
    local l = layers and layers[1]
    local files = l and C_Map.GetMapArtLayerTextures(map, 1)
    if not (l and files and #files > 0) then return false end
    local s = self.cw / l.layerWidth
    self.ch = l.layerHeight * s
    local tw, th = l.tileWidth, l.tileHeight
    local cols = math.ceil(l.layerWidth / tw)
    for i, file in ipairs(files) do
        local t = Pool(self.tiles, i, function() return self.canvas:CreateTexture(nil, "BACKGROUND") end)
        t:SetTexture(file)
        t:SetSize(tw * s, th * s)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", ((i - 1) % cols) * tw * s, -math.floor((i - 1) / cols) * th * s)
    end
    HideFrom(self.tiles, #files + 1)
    local n = 0
    local over = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures and C_MapExplorationInfo.GetExploredMapTextures(map)
    for _, e in ipairs(over or {}) do
        local wide, tall = math.ceil(e.textureWidth / tw), math.ceil(e.textureHeight / th)
        for row = 1, tall do
            for col = 1, wide do
                -- the last piece of a row is smaller, its file is the next power of two
                local function Piece(k, count, whole, tile)
                    if k < count then return tile, tile end
                    local px = whole % tile
                    if px == 0 then px = tile end
                    local file = 16
                    while file < px do file = file * 2 end
                    return px, file
                end
                local pw, fw = Piece(col, wide, e.textureWidth, tw)
                local ph, fh = Piece(row, tall, e.textureHeight, th)
                n = n + 1
                local t = Pool(self.known, n, function() return self.canvas:CreateTexture(nil, "BORDER") end)
                t:SetTexture(e.fileDataIDs[(row - 1) * wide + col])
                t:SetTexCoord(0, pw / fw, 0, ph / fh)
                t:SetSize(pw * s, ph * s)
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", (e.offsetX + tw * (col - 1)) * s, -(e.offsetY + th * (row - 1)) * s)
            end
        end
    end
    HideFrom(self.known, n + 1)
    return true
end

-- card = what glows; dim = 0 (bright) to 1; spots = the numbered round, only in the big map
function MapView:Set(card, dim, spots, onSpot)
    self.map = card and card.map
    self.cw, self.ch = math.max(self.w, self.h * 1.5), math.max(self.w, self.h * 1.5) / 1.5
    local ok, art = false, false
    if card and C_Map then ok, art = pcall(self.Art, self, card.map) end
    art = ok and art
    if not art then HideFrom(self.tiles, 1); HideFrom(self.known, 1) end
    self.none:SetText(not card and "" or art and "" or TX("The game has no map here.", "Das Spiel hat hier keine Karte."))
    self.canvas:SetSize(self.cw, self.ch)
    self.canvas:ClearAllPoints()
    -- wider than the window: the best spot into the middle
    local fx, fy = 0.5, 0.5
    if card and card.spots and card.spots[1] then fx, fy = card.spots[1].x, card.spots[1].y end
    self.canvas:SetPoint("TOPLEFT", math.min(0, math.max(self.w - self.cw, self.w / 2 - fx * self.cw)),
        -math.min(0, math.max(self.h - self.ch, self.h / 2 - fy * self.ch)))
    self.dim:SetAlpha(dim or 0)
    local pts, n = card and card.pts or {}, 0
    local step = math.max(1, math.ceil(#pts / 240))
    local size = self.cw * (card and card.who and 0.15 or 0.085)
    local strong = math.min(0.42, 0.13 + 6 / math.max(20, #pts))
    for i = 1, #pts, step do
        local p = pts[i]
        n = n + 1
        local t = Pool(self.glow, n, function()
            local g = self.over:CreateTexture(nil, "ARTWORK")
            g:SetTexture(MEDIA .. "Fieldkit_glow")
            g:SetBlendMode("ADD")
            return g
        end)
        t:SetVertexColor(1, 0.55 + 0.2 * p[3], 0.15)
        t:SetAlpha(strong * (0.45 + 0.55 * math.min(1, p[3])))
        t:SetSize(size, size)
        t:ClearAllPoints()
        t:SetPoint("CENTER", self.canvas, "TOPLEFT", p[1] * self.cw, -p[2] * self.ch)
    end
    HideFrom(self.glow, n + 1)
    -- the round
    n = 0
    spots = spots or {}
    local function Dots(a, b)
        local x1, y1, x2, y2 = a.x * self.cw, a.y * self.ch, b.x * self.cw, b.y * self.ch
        local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
        for d = 24, len - 22, 11 do
            n = n + 1
            local t = Pool(self.dots, n, function()
                local g = self.over:CreateTexture(nil, "OVERLAY")
                g:SetTexture(MEDIA .. "Fieldkit_glow")
                g:SetVertexColor(1, 0.96, 0.82)
                g:SetSize(9, 9)
                return g
            end)
            t:ClearAllPoints()
            t:SetPoint("CENTER", self.canvas, "TOPLEFT", x1 + (x2 - x1) * d / len, -(y1 + (y2 - y1) * d / len))
        end
    end
    for i = 1, #spots do
        if #spots > 3 or i < #spots then Dots(spots[i], spots[i % #spots + 1]) end
    end
    HideFrom(self.dots, n + 1)
    for i, s in ipairs(spots) do
        local b = Pool(self.marks, i, function()
            local m = CreateFrame("Button", nil, self.over, BackdropTemplateMixin and "BackdropTemplate" or nil)
            m:SetSize(26, 26)
            Box(m, 0.09, 0.07, 0.04, 0.95, 1, 0.82, 0)
            m.text = Text(m, "GameFontNormalLarge", "CENTER")
            m.text:SetPoint("CENTER")
            m.hl = m:CreateTexture(nil, "HIGHLIGHT")
            m.hl:SetAllPoints(); m.hl:SetColorTexture(1, 0.82, 0, 0.25)
            m:SetScript("OnLeave", GameTooltip_Hide)
            return m
        end)
        b.text:SetText(i)
        b:ClearAllPoints()
        b:SetPoint("CENTER", self.canvas, "TOPLEFT", s.x * self.cw, -s.y * self.ch)
        b:SetScript("OnClick", function() if onSpot then onSpot(i, s) end end)
        b:SetScript("OnEnter", function(m)
            GameTooltip:SetOwner(m, "ANCHOR_TOP")
            GameTooltip:SetText(card.title .. (card.lv and (", " .. TX("level ", "Stufe ") .. card.lv) or ""), 1, 1, 1)
            GameTooltip:AddLine(TX("%d places close together", "%d Stellen dicht beieinander"):format(s.n), 1, 0.82, 0)
            GameTooltip:AddLine(TX("Click: arrow there.", "Klick: Richtungspfeil dorthin."), 0.5, 0.75, 1)
            GameTooltip:Show()
        end)
    end
    HideFrom(self.marks, #spots + 1)
    self:Me()
end

------------------------------------------------------------
-- shared pieces
------------------------------------------------------------
local function Icon(id)
    local g = C_Item and C_Item.GetItemIconByID
    return g and g(id) or "Interface\\Icons\\INV_Misc_QuestionMark"
end
local function Btn(parent, text, w, h)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w, h or 24)
    b:SetText(text)
    return b
end
local function LevelText(card, level)
    if not card.lo then return nil end
    if card.state == 3 then return nil end
    if card.hi <= level - 6 then return TX("Easy for you, hardly any experience.", "Leicht für dich, kaum noch Erfahrung.") end
    if card.hi <= level then return TX("Fits: animals up to your level.", "Passt gut: Tiere bis zu deiner Stufe.") end
    if card.lo > level then return YELLOW .. TX("Careful: all of them above your level.", "Vorsicht: alle über deiner Stufe.") .. "|r" end
    return TX("Fits, some are above your level.", "Passt, einige liegen über deiner Stufe.")
end
-- yards to the best spot, 1e6 = other continent
local function Far(card)
    local s, u = card.spots and card.spots[1], U()
    if not (s and u) then return nil end
    local c, x, y = u.PlayerWorld()
    return u.Dist({ map = card.map, x = s.x * 100, y = s.y * 100 }, c, x, y)
end
local function FarText(card)
    local d = Far(card)
    local t = d and U().DistText(d) or ""
    return t ~= "" and t or nil
end
local function NeedText(items)
    local t = {}
    for _, n in ipairs(PL.Needs(items, true)) do t[#t + 1] = GOLD .. (n[3] and TX("You", "Du") or n[1]) .. "|r " .. n[2] end
    return table.concat(t, ", ")
end
HU.Icon, HU.Text, HU.Panel, HU.Box = Icon, Text, Panel, Box

-- the row (material) with its own key, everything the page and the map need to know about it
local function KeyOf(row) return row.key or HU.state.key end
local function RankOf(row) return Rank(KeyOf(row)) end
local function Start(key, row, card)
    if not card then return end
    if not (card.spots and card.spots[1]) then PL.Go(card.map, nil, nil, PL.ItemName(row.items[1]), key) return end
    if ns.Farm then ns.Farm.Start(key, row, card) end
end

------------------------------------------------------------
-- the page in the overview
------------------------------------------------------------
local LEFTW, MIDW, TOPH, ROWH = 176, 330, 286, 36
local page, state = nil, { key = nil, row = 1, card = 1, off = 0, pic = nil }
local list = {}
local Refresh

local function BuildPage(parent, anchor)
    page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints(anchor)
    local W, H = anchor:GetWidth(), anchor:GetHeight()
    -- left: everything the profession gathers
    local left = Panel(page, 0.07, 0.06, 0.04, 0.95)
    left:SetPoint("TOPLEFT"); left:SetSize(LEFTW, H)
    left:EnableMouseWheel(true)
    page.rows = {}
    page.fit = math.floor((H - 4) / ROWH)
    local slider = CreateFrame("Slider", nil, left)
    page.slider = slider
    slider:SetOrientation("VERTICAL")
    slider:SetPoint("TOPRIGHT", -2, -2); slider:SetPoint("BOTTOMRIGHT", -2, 2); slider:SetWidth(6)
    slider:SetThumbTexture(WHITE)
    slider:GetThumbTexture():SetSize(6, 30); slider:GetThumbTexture():SetVertexColor(1, 0.82, 0, 0.6)
    slider:SetMinMaxValues(0, 0); slider:SetValueStep(1); slider:SetObeyStepOnDrag(true)
    slider:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        if v ~= state.off then state.off = v; page.FillList() end
    end)
    left:SetScript("OnMouseWheel", function(_, d)
        local _, mx = slider:GetMinMaxValues()
        slider:SetValue(math.max(0, math.min(mx, state.off - d)))
    end)
    for i = 1, page.fit do
        local b = CreateFrame("Button", nil, left)
        b:SetPoint("TOPLEFT", 2, -2 - (i - 1) * ROWH); b:SetSize(LEFTW - 12, ROWH)
        b.sel = b:CreateTexture(nil, "BACKGROUND")
        b.sel:SetAllPoints(); b.sel:SetColorTexture(1, 0.82, 0, 0.16)
        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
        b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 0.82, 0, 0.09)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(28, 28); b.icon:SetPoint("LEFT", 4, 0); b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        b.name = Text(b, "GameFontHighlight"); b.name:SetPoint("TOPLEFT", 38, -4); b.name:SetPoint("RIGHT", -2, 0)
        b.sub = Text(b, "GameFontDisableSmall"); b.sub:SetPoint("TOPLEFT", 38, -20); b.sub:SetPoint("RIGHT", -2, 0)
        b:SetScript("OnClick", function(self) if self.i then state.row, state.card = self.i, 1; Refresh() end end)
        b:SetScript("OnEnter", function(self)
            local d = list[self.i or 0]
            if not d then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if not pcall(GameTooltip.SetItemByID, GameTooltip, d.items[1]) then GameTooltip:SetText(PL.ItemName(d.items[1]), 1, 1, 1) end
            if #d.needs > 0 then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("|cff8fbf5aFieldkit|r")
                GameTooltip:AddLine(TX("Needed: ", "Gebraucht: ") .. table.concat(d.needs, ", "), 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
        page.rows[i] = b
    end
    -- crafting professions: only what is needed now, or everything
    page.all = Btn(left, "", LEFTW - 16, 24)
    page.all:SetPoint("BOTTOM", 0, 8)
    page.all:SetScript("OnClick", function()
        local row = list[state.row]
        state.all = not state.all
        HU.LoadPage(row and row.items[1])
    end)

    -- middle: the picture
    local pic = Panel(page, 0.05, 0.07, 0.07, 1)
    page.pic = pic
    pic:SetPoint("TOPLEFT", LEFTW + 8, 0); pic:SetSize(MIDW, TOPH)
    page.map = NewMap(pic, MIDW - 2, TOPH - 2)
    page.map.frame:SetPoint("TOPLEFT", 1, -1)
    local ok, m = pcall(CreateFrame, "PlayerModel", nil, pic)
    if ok and m and m.SetDisplayInfo then
        page.model = m
        m:SetPoint("TOPLEFT", 1, -1); m:SetPoint("BOTTOMRIGHT", -1, 34)
        local turn = 0.5
        m:SetScript("OnUpdate", function(self, dt)
            turn = (turn + dt * 0.35) % (2 * math.pi)
            if self.SetFacing then self:SetFacing(turn) end
        end)
        m:EnableMouse(false)
        m:Hide()
    end
    local top = CreateFrame("Button", nil, pic) -- over the model: caption and click
    page.top = top
    top:SetAllPoints()
    if top.SetFrameLevel then top:SetFrameLevel((pic:GetFrameLevel() or 1) + 20) end
    local bar = top:CreateTexture(nil, "BACKGROUND")
    bar:SetPoint("BOTTOMLEFT", 1, 1); bar:SetPoint("BOTTOMRIGHT", -1, 1); bar:SetHeight(54)
    bar:SetColorTexture(0.04, 0.035, 0.02, 0.8)
    page.title = Text(top, "GameFontNormalHuge"); page.title:SetPoint("BOTTOMLEFT", 12, 26); page.title:SetPoint("RIGHT", -8, 0)
    page.where = Text(top, "GameFontHighlight"); page.where:SetPoint("BOTTOMLEFT", 13, 9); page.where:SetPoint("RIGHT", -8, 0)
    top:SetScript("OnClick", function()
        if page.model and page.card and page.card.model then
            state.pic = state.pic ~= "map" and "map" or nil
            Refresh()
        else
            HU.OpenRow(page.row, state.card)
        end
    end)
    top:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(page.card and page.card.title or "", 1, 1, 1)
        GameTooltip:AddLine((page.model and page.card and page.card.model)
            and TX("Click: animal or map.", "Klick: Tier oder Karte.") or TX("Click: the big map.", "Klick: große Karte."), 0.5, 0.75, 1)
        GameTooltip:Show()
    end)
    top:SetScript("OnLeave", GameTooltip_Hide)

    -- right: what it gives, who needs it
    local right = Panel(page, 0.09, 0.075, 0.05, 1)
    right:SetPoint("TOPRIGHT"); right:SetSize(W - LEFTW - MIDW - 16, TOPH)
    local rw = W - LEFTW - MIDW - 16
    page.rhead = Text(right, "GameFontNormal"); page.rhead:SetPoint("TOPLEFT", 12, -10)
    page.bars = {}
    for i = 1, 4 do
        local b = CreateFrame("Frame", nil, right)
        b:SetPoint("TOPLEFT", 12, -30 - (i - 1) * 28); b:SetSize(rw - 24, 26)
        b.name = Text(b); b.name:SetPoint("TOPLEFT"); b.name:SetWidth(rw - 100)
        b.often = Text(b, nil, "RIGHT"); b.often:SetPoint("TOPRIGHT")
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetPoint("TOPLEFT", 0, -15); b.bg:SetSize(rw - 24, 7); b.bg:SetColorTexture(0.03, 0.025, 0.02, 1)
        b.fill = b:CreateTexture(nil, "ARTWORK")
        b.fill:SetPoint("TOPLEFT", 0, -15); b.fill:SetHeight(7)
        page.bars[i] = b
    end
    page.info = Text(right, "GameFontHighlightSmall"); page.info:SetWordWrap(true)
    page.info:SetWidth(rw - 24); page.info:SetJustifyV("TOP")
    if page.info.SetSpacing then page.info:SetSpacing(3) end
    page.go = Btn(right, TX("Take me there", "Führ mich hin"), math.floor((rw - 30) / 2), 28)
    page.go:SetPoint("BOTTOMLEFT", 12, 12)
    page.go:SetScript("OnClick", function() Start(KeyOf(page.row), page.row, page.card) end)
    page.big = Btn(right, TX("Big map", "Große Karte"), math.floor((rw - 30) / 2), 28)
    page.big:SetPoint("BOTTOMRIGHT", -12, 12)
    page.big:SetScript("OnClick", function() HU.OpenRow(page.row, state.card) end)

    -- below: the best places for this character
    page.cards = {}
    local cw = (W - LEFTW - 8 - 4 * 6) / 5
    for i = 1, 5 do
        local c = CreateFrame("Button", nil, page, BackdropTemplateMixin and "BackdropTemplate" or nil)
        c:SetSize(cw, H - TOPH - 8)
        c:SetPoint("TOPLEFT", LEFTW + 8 + (i - 1) * (cw + 6), -TOPH - 8)
        Box(c, 0.09, 0.075, 0.05, 1)
        c.t1 = Text(c, "GameFontNormal"); c.t1:SetPoint("TOPLEFT", 9, -9); c.t1:SetPoint("RIGHT", -4, 0)
        c.t2 = Text(c); c.t2:SetPoint("TOPLEFT", 9, -28); c.t2:SetPoint("RIGHT", -4, 0)
        c.t3 = Text(c); c.t3:SetPoint("TOPLEFT", 9, -44); c.t3:SetPoint("RIGHT", -4, 0)
        c.t4 = Text(c); c.t4:SetPoint("TOPLEFT", 9, -64); c.t4:SetPoint("RIGHT", -4, 0)
        c.hl = c:CreateTexture(nil, "HIGHLIGHT")
        c.hl:SetPoint("TOPLEFT", 1, -1); c.hl:SetPoint("BOTTOMRIGHT", -1, 1); c.hl:SetColorTexture(1, 0.82, 0, 0.08)
        c:SetScript("OnClick", function(self) state.card = self.i; Refresh() end)
        c:SetScript("OnDoubleClick", function(self) state.card = self.i; Refresh(); Start(KeyOf(page.row), page.row, page.card) end)
        c:SetScript("OnEnter", function(self)
            local d = self.d
            if not d then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(d.zone and d.title or (d.title .. ", " .. PL.Zone(d.map)), 1, 1, 1)
            if d.tip then GameTooltip:AddLine(d.tip, 1, 0.82, 0, true) end
            if d.high then GameTooltip:AddLine(TX("The zone is above your level.", "Das Gebiet liegt über deiner Stufe."), 0.95, 0.79, 0.3, true) end
            if (d.found or 0) > 0 then GameTooltip:AddLine(TX("Found here yourself: %d times", "Hier selbst gefunden: %d mal"):format(d.found), 0.37, 0.84, 0.37, true) end
            GameTooltip:AddLine(TX("Click: look at it. Double-click: go there.", "Klick: ansehen. Doppelklick: hinführen."), 0.5, 0.75, 1, true)
            GameTooltip:Show()
        end)
        c:SetScript("OnLeave", GameTooltip_Hide)
        c.i = i
        page.cards[i] = c
    end
    page.empty = Text(page, "GameFontDisable", "CENTER")
    page.empty:SetPoint("TOPLEFT", LEFTW + 8, -TOPH - 40); page.empty:SetPoint("RIGHT")

    page.FillList = function()
        local fit = state.mixed and page.fit - 1 or page.fit
        local mx = math.max(0, #list - fit)
        slider:SetMinMaxValues(0, mx)
        slider:SetShown(mx > 0)
        page.all:SetShown(state.mixed and state.more > 0)
        page.all:SetText(state.all and TX("Only what I need", "Nur was ich brauche") or TX("Show all (%d)", "Alle zeigen (%d)"):format(state.total or 0))
        if state.off > mx then state.off = mx end
        for i, b in ipairs(page.rows) do
            local d = i <= fit and list[state.off + i] or nil
            b.i = d and state.off + i
            b:SetShown(d ~= nil)
            if d then
                local open = RankOf(d) >= (d.skill or 1)
                b.icon:SetTexture(Icon(d.items[1])); b.icon:SetDesaturated(not open)
                b.name:SetText((open and "" or GREY) .. PL.ItemName(d.items[1]))
                local need = d.need or 0
                if not d.need then for _, n in ipairs(PL.Needs(d.items, true)) do need = need + n[2] end end
                b.sub:SetText(not open and TX("from skill %d", "ab Skill %d"):format(d.skill or 1)
                    or need > 0 and (YELLOW .. TX("%d needed", "%d gebraucht"):format(need) .. "|r") or d.points and (GREEN .. TX("gives skill points", "bringt Skillpunkte") .. "|r") or d.note or "")
                b.sel:SetShown(b.i == state.row)
            end
        end
    end
end

-- the text on the right
local function InfoText(row, card)
    local t, level = {}, UnitLevel("player") or 1
    local rank, key = RankOf(row), KeyOf(row)
    if row.inside then
        t[#t + 1] = GOLD .. TX("It is inside: ", "Steckt in: ") .. "|r" .. PL.ItemName(row.inside) .. ". " .. TX("Open it, there is always one in it.", "Öffnen, darin ist immer eins.")
    end
    local need = NeedText(row.items)
    if need == "" and (row.need or 0) > 0 then need = GOLD .. TX("You", "Du") .. "|r " .. row.need end
    if need ~= "" then t[#t + 1] = TX("Who needs it: ", "Wer braucht es: ") .. need end
    if not card then return table.concat(t, "\n") end
    if card.state == 3 then
        t[#t + 1] = (card.who or card.skill and rank >= card.skill) and (YELLOW .. TX("Too high for you yet: from level %d.", "Noch zu hoch für dich: ab Stufe %d."):format(card.lo) .. "|r")
            or (YELLOW .. TX("Needs skill %d, you have %d.", "Braucht Skill %d, du hast %d."):format(card.skill or row.skill or 1, rank) .. "|r")
    end
    t[#t + 1] = LevelText(card, level)
    if card.high then t[#t + 1] = YELLOW .. TX("The zone is above your level.", "Das Gebiet liegt über deiner Stufe.") .. "|r" end
    if row.note and card.zone then t[#t + 1] = TX("Hint: ", "Hinweis: ") .. row.note end
    if card.tip and card.zone and key == "fishing" then t[#t + 1] = card.tip end
    local by = {}
    for i, b in ipairs(card.zone and {} or Beside(card.map, row.items[1])) do
        if i > 3 then break end
        by[i] = PL.ItemName(b[1])
    end
    if #by > 0 then t[#t + 1] = TX("On the way: ", "Nebenbei: ") .. table.concat(by, ", ") end
    if card.own and card.own[1] >= OWN_ENOUGH then
        t[#t + 1] = GREEN .. TX("From %d animals you skinned yourself.", "Aus %d Tieren, die du selbst gekürschnert hast."):format(card.own[1]) .. "|r"
    end
    return table.concat(t, "\n")
end

Refresh = function()
    if not (page and state.key) then return end
    local row = list[state.row] or list[1]
    if not row then return end
    page.row = row
    page.FillList()
    local rank = RankOf(row)
    local cards = Cards(KeyOf(row), row, rank, state.level)
    if not cards[state.card] or state.card > 5 then state.card = 1 end
    local card = cards[state.card]
    page.card = card
    for i, c in ipairs(page.cards) do
        local d = cards[i]
        c.d = d
        c:SetShown(d ~= nil)
        if d then
            local on = i == state.card
            c:SetBackdropColor(on and 0.23 or 0.09, on and 0.18 or 0.075, on and 0.08 or 0.05, 1)
            c:SetBackdropBorderColor(on and 1 or 0.35, on and 0.82 or 0.3, on and 0 or 0.2, 1)
            c.t1:SetText((d.state == 3 and GREY or "") .. d.title)
            local lv = d.lv and (TX("Level ", "Stufe ") .. d.lv) or ""
            c.t2:SetText(d.zone and lv or PL.Zone(d.map))
            c.t3:SetText(d.zone and (#d.pts > 0 and TX("%d spots", "%d Fundstellen"):format(#d.pts) or "") or lv)
            c.t4:SetText(d.state == 3 and (GREY .. ((d.skill or row.skill or 1) > rank and TX("from skill %d", "ab Skill %d"):format(d.skill or row.skill or 1) or TX("later", "später")))
                or (FarText(d) or (d.high and (YELLOW .. TX("zone is high", "Gebiet ist hoch"))) or ""))
        end
    end
    page.empty:SetText(card and "" or TX("No place known yet. Fieldkit remembers where you find it.", "Noch kein Ort bekannt. Fieldkit merkt sich, wo du es findest."))
    -- the picture
    local animal = card and card.model and page.model and state.pic ~= "map"
    if animal then
        if page.shown ~= card.model then
            local ok = pcall(page.model.SetDisplayInfo, page.model, card.model)
            page.shown = ok and card.model or nil
            if page.model.SetPortraitZoom then pcall(page.model.SetPortraitZoom, page.model, 0) end
            if page.model.SetCamDistanceScale then pcall(page.model.SetCamDistanceScale, page.model, 1.15) end
            animal = ok
        end
    end
    if page.model then page.model:SetShown(animal and true or false) end
    page.map:Set(card, animal and 0.5 or 0)
    page.title:SetText(card and card.title or PL.ItemName(row.items[1]))
    page.where:SetText(card and (card.zone and (PL.ItemName(row.items[1]) .. (card.lv and TX(", zone level ", ", Gebiet Stufe ") .. card.lv or ""))
        or (PL.Zone(card.map) .. (card.lv and TX(", level ", ", Stufe ") .. card.lv or ""))) or "")
    -- what it gives
    local loot, y = card and card.loot or {}, 10
    local most
    if card and card.zone and card.n > 0 then
        loot = { { row.items[1], 0, card.n } }
        for i, b in ipairs(Beside(card.map, row.items[1])) do if i < 4 then loot[#loot + 1] = { b[1], 0, b[2] } end end
        for _, l in ipairs(loot) do most = math.max(most or 1, l[3]) end
        page.rhead:SetText(TX("What you find here", "Was du hier findest")); y = 30
    elseif card and #loot > 0 then
        page.rhead:SetText(card.who and TX("What they drop", "Das lassen sie fallen") or TX("What it leaves you", "Das lässt es dir")); y = 30
    elseif card then
        page.rhead:SetText(PL.ItemName(row.items[1])); y = 30
    else
        page.rhead:SetText("")
    end
    for i, b in ipairs(page.bars) do
        local l = loot[i]
        b:SetShown(l ~= nil)
        if l then
            y = 30 + i * 28
            local mine = l[1] == row.items[1] or l[1] == row.items[2] or l[1] == row.inside or l[4]
            local part = l[3] and l[3] / most * 100 or l[2]
            b.name:SetText((mine and "" or GREY) .. PL.ItemName(l[1]))
            b.often:SetText((mine and "" or GREY) .. (l[3] and TX("%d spots", "%d Stellen"):format(l[3]) or Often(l[2])))
            b.fill:SetWidth(math.max(4, b.bg:GetWidth() * math.min(100, part) / 100))
            if l[3] or l[2] >= 45 then b.fill:SetColorTexture(0.31, 0.75, 0.42, 1) elseif l[2] >= 8 then b.fill:SetColorTexture(1, 0.71, 0.18, 1) else b.fill:SetColorTexture(1, 0.48, 0.24, 1) end
            b.fill:SetAlpha(mine and 1 or l[3] and 0.55 or 0.35)
        end
    end
    page.info:ClearAllPoints()
    page.info:SetPoint("TOPLEFT", 12, -y - 4)
    page.info:SetText(InfoText(row, card))
    page.go:SetEnabled(card ~= nil)
    page.big:SetEnabled(card ~= nil)
end

-- a row for something that enemies drop
local function DropRow(id)
    local _, inside = Drops(id)
    return { key = "loot", items = { id }, inside = inside, skill = 1, needs = PL.Needs({ id }), zones = {} }
end
local function GatherRows(key)
    HU.rows = HU.rows or {}
    HU.rows[key] = PL.Rows(key, Rank(key), UnitLevel("player") or 1)
    for _, r in ipairs(HU.rows[key]) do r.key = key end
    return HU.rows[key]
end
-- the row of any material, or nil: gathered by this character, else dropped
local function RowOf(id)
    id = PL.VEIN[id] or id
    local key = PL.KEYOF[id]
    if key and Rank(key) > 0 then
        for _, r in ipairs((HU.rows and HU.rows[key]) or GatherRows(key)) do
            if r.items[1] == id or r.items[2] == id then return r end
        end
    end
    if CanDrop(id) then return DropRow(id) end
end

-- Cooking, Tailoring, First Aid: the ingredients one can go for. First what is needed now (gathering lists,
-- training), then what recipes that still give points use; with "show all" the rest too.
local CRAFTS = { cooking = true, tailoring = true, firstaid = true }
local function CraftRows(key)
    local all, set, rank = {}, {}, Rank(key)
    local made = {}
    for _, e in pairs(ns.RecipeData.profs[key] or {}) do if e[2] then made[e[2]] = true end end
    local known, points = {}, {}
    for _, r in ipairs(FK().KnownList(key)) do if r.recipeID then known[r.recipeID] = true end end
    for spell, e in pairs(ns.RecipeData.profs[key] or {}) do
        for i = 1, #(e[11] or {}), 2 do
            local id = e[11][i]
            set[id] = true
            if known[spell] and (e[8] or 0) > rank then points[id] = true end
        end
    end
    local miss = ns.Training and ns.Training.Missing and ns.Training.Missing(key) or {}
    for id in pairs(set) do
        if not made[id] and not (ns.VENDOR and ns.VENDOR[id]) then
            local k = PL.KEYOF[id]
            local row
            if k then row = Rank(k) > 0 and RowOf(id) or nil
            elseif CanDrop(id) then row = DropRow(id) end
            if row then
                local mine, others = 0, 0
                for _, n in ipairs(PL.Needs({ id }, true)) do if n[3] then mine = n[2] else others = others + n[2] end end
                local r = {}
                for x, v in pairs(row) do r[x] = v end
                r.items = { id, row.items[1] ~= id and row.items[1] or row.items[2] }
                -- the training may be on the gathering list already: not twice
                r.need, r.points = math.max(mine, miss[id] or 0) + others, points[id]
                local list = r.key == "loot" and Drops(id)
                r.low = list and list[1] and math.min(unpack((function() local t = {} for i, p in ipairs(list) do t[i] = p[3] end return t end)())) or r.skill or 1
                all[#all + 1] = r
            end
        end
    end
    table.sort(all, function(a, b)
        local x, y = a.need > 0 and 1 or a.points and 2 or 3, b.need > 0 and 1 or b.points and 2 or 3
        if x ~= y then return x < y end
        if x == 1 and a.need ~= b.need then return a.need > b.need end
        if a.low ~= b.low then return a.low < b.low end
        return a.items[1] < b.items[1]
    end)
    local now = 0
    for _, r in ipairs(all) do if r.need > 0 or r.points then now = now + 1 end end
    return all, now
end

local function Load(key)
    state.rank, state.level = Rank(key), UnitLevel("player") or 1
    state.mixed, state.more, state.total = CRAFTS[key] or false, 0, 0
    if CRAFTS[key] then
        for _, k in ipairs({ "herbalism", "mining" }) do if Rank(k) > 0 and not (HU.rows and HU.rows[k]) then GatherRows(k) end end
        HU.rows = HU.rows or {}
        local all, now = CraftRows(key)
        state.total, state.more = #all, now > 0 and #all - now or 0
        if not state.all and now > 0 then for i = #all, now + 1, -1 do all[i] = nil end end
        list = all
        HU.rows[key] = all
    else
        for _, k in ipairs({ key, "herbalism", "mining" }) do
            if k == key or (Rank(k) > 0 and not (HU.rows and HU.rows[k])) then GatherRows(k) end
        end
        list = HU.rows[key]
    end
    for _, d in ipairs(list) do
        for _, id in ipairs(d.items) do if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end end
    end
end

-- opens on what is needed most, else on the best this character can gather
local function Pick()
    if state.mixed then return 1 end
    local best, top = nil, 0
    for i, d in ipairs(list) do
        if state.rank >= (d.skill or 1) then
            local n = 0
            for _, x in ipairs(PL.Needs(d.items, true)) do n = n + x[2] end
            if n > top then best, top = i, n end
        end
    end
    if best then return best end
    for i, d in ipairs(list) do if state.rank >= (d.skill or 1) and d.best and not d.best.later then best = i end end
    return best or 1
end
-- the list again, on the same material
function HU.LoadPage(id)
    Load(state.key)
    state.row = 1
    for i, d in ipairs(list) do if d.items[1] == id then state.row = i break end end
    local fit = state.mixed and page.fit - 1 or page.fit
    state.off = math.max(0, math.min(state.row - 3, #list - fit))
    page.slider:SetMinMaxValues(0, math.max(0, #list - fit))
    page.slider:SetValue(state.off)
    Refresh()
end
local gathers = PL.Has
function PL.Has(key) return gathers(key) or (CRAFTS[key] and Drops(2589) ~= nil) or false end

-- called by the overview: over its list (anchor), nil hides it
function PL.Show(key, parent, anchor)
    if not (key and PL.Has(key)) then if page then page:Hide() end return end
    if not page then BuildPage(parent, anchor) end
    local new = key ~= state.key or not page:IsShown()
    state.key = key
    if new then state.all = false end
    Load(key)
    if new then
        state.row, state.card, state.pic = Pick(), 1, nil
        state.off = math.max(0, math.min(state.row - 3, #list - page.fit))
        page.slider:SetMinMaxValues(0, math.max(0, #list - page.fit))
        page.slider:SetValue(state.off)
    end
    page:Show()
    Refresh()
end
HU.state = state

------------------------------------------------------------
-- the hunting map
------------------------------------------------------------
local W, H, MW, MH = 960, 566, 696, 464
local win
local big = { key = nil, row = nil, card = nil, cards = nil }
local FillBig

local function BuildBig()
    win = CreateFrame("Frame", "FieldkitHunt", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    win:SetSize(W, H)
    win:SetPoint("CENTER")
    win:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
    local solid = win:CreateTexture(nil, "BACKGROUND", nil, -8)
    solid:SetPoint("TOPLEFT", 6, -6); solid:SetPoint("BOTTOMRIGHT", -6, 6)
    solid:SetColorTexture(0.05, 0.05, 0.05, 0.97)
    win:SetFrameStrata("HIGH"); win:SetToplevel(true); win:SetMovable(true); win:EnableMouse(true)
    win:RegisterForDrag("LeftButton"); win:SetClampedToScreen(true)
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        S().huntPos = { p, rp, x, y }
    end)
    win:Hide()
    tinsert(UISpecialFrames, "FieldkitHunt")
    win.title = Text(win, "GameFontNormalLarge", "CENTER"); win.title:SetPoint("TOP", 0, -16)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    if ns.HelpButton then ns.HelpButton(win, "overview"):SetPoint("RIGHT", close, "LEFT", -2, 0) end
    local frame = Panel(win, 0.05, 0.07, 0.07, 1)
    frame:SetPoint("TOPLEFT", 16, -42); frame:SetSize(MW + 2, MH + 2)
    win.map = NewMap(frame, MW, MH, true)
    win.map.frame:SetPoint("TOPLEFT", 1, -1)
    local side = Panel(win, 0.09, 0.075, 0.05, 1)
    side:SetPoint("TOPLEFT", frame, "TOPRIGHT", 8, 0); side:SetPoint("BOTTOMRIGHT", -16, 16)
    win.icon = side:CreateTexture(nil, "ARTWORK")
    win.icon:SetSize(38, 38); win.icon:SetPoint("TOPLEFT", 12, -12); win.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    win.item = Text(side, "GameFontNormal"); win.item:SetPoint("TOPLEFT", 58, -14); win.item:SetPoint("RIGHT", -6, 0)
    win.sub = Text(side); win.sub:SetPoint("TOPLEFT", 58, -32); win.sub:SetPoint("RIGHT", -6, 0)
    win.lines = {}
    for i = 1, 5 do
        local b = CreateFrame("Button", nil, side)
        b:SetPoint("TOPLEFT", 8, -62 - (i - 1) * 38); b:SetPoint("RIGHT", -8, 0); b:SetHeight(36)
        b.hl = b:CreateTexture(nil, "HIGHLIGHT")
        b.hl:SetAllPoints(); b.hl:SetColorTexture(1, 0.82, 0, 0.1)
        b.nr = Text(b, "GameFontNormalLarge", "CENTER"); b.nr:SetPoint("LEFT", 2, 0); b.nr:SetWidth(20)
        b.t1 = Text(b, "GameFontHighlight"); b.t1:SetPoint("TOPLEFT", 28, -3); b.t1:SetPoint("RIGHT", -2, 0)
        b.t2 = Text(b, "GameFontDisableSmall"); b.t2:SetPoint("TOPLEFT", 28, -20); b.t2:SetPoint("RIGHT", -2, 0)
        b:SetScript("OnClick", function(self)
            if self.s then PL.Go(big.card.map, self.s.x, self.s.y, big.card.zone and PL.ItemName(big.row.items[1]) or big.card.title, big.key) end
        end)
        win.lines[i] = b
    end
    win.info = Text(side); win.info:SetWordWrap(true); win.info:SetJustifyV("TOP")
    win.info:SetPoint("TOPLEFT", 12, -260); win.info:SetPoint("RIGHT", -10, 0)
    if win.info.SetSpacing then win.info:SetSpacing(3) end
    win.go = Btn(side, TX("Start the round", "Runde starten"), 180, 32)
    win.go:SetPoint("BOTTOM", 0, 14)
    win.go:SetScript("OnClick", function() Start(KeyOf(big.row), big.row, big.card) end)
    win.tabs = {}
    for i = 1, 5 do
        local b = CreateFrame("Button", nil, win, BackdropTemplateMixin and "BackdropTemplate" or nil)
        b:SetSize((MW + 2 - 4 * 5) / 5, 36)
        b:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", (i - 1) * ((MW + 2 - 20) / 5 + 5), -7)
        Box(b, 0.1, 0.09, 0.07, 0.95)
        b.t1 = Text(b, "GameFontHighlightSmall", "CENTER"); b.t1:SetPoint("TOPLEFT", 4, -5); b.t1:SetPoint("RIGHT", -4, 0)
        b.t2 = Text(b, "GameFontDisableSmall", "CENTER"); b.t2:SetPoint("TOPLEFT", 4, -19); b.t2:SetPoint("RIGHT", -4, 0)
        b:SetScript("OnClick", function(self) big.card = big.cards[self.i]; FillBig() end)
        b.i = i
        win.tabs[i] = b
    end
    -- the page changes with it: the window closes with the overview (ns.CloseWindows)
end

FillBig = function()
    local card, row = big.card, big.row
    win.title:SetText(TX("Hunting map: ", "Jagdkarte: ") .. PL.ItemName(row.items[1]) .. ", " .. PL.Zone(card.map))
    local x, y = MyPlace(card.map)
    local round = Round(card.spots, x, y)
    win.map:Set(card, 0, round, function(_, s) PL.Go(card.map, s.x, s.y, card.zone and PL.ItemName(row.items[1]) or card.title, big.key) end)
    win.icon:SetTexture(Icon(row.items[1]))
    win.item:SetText(PL.ItemName(row.items[1]))
    win.sub:SetText(card.zone and (card.lv and (TX("Zone level ", "Gebiet Stufe ") .. card.lv) or "")
        or (card.title .. (card.lv and TX(", level ", ", Stufe ") .. card.lv or "")))
    for i, b in ipairs(win.lines) do
        local s = round[i]
        b.s = s
        b:SetShown(s ~= nil)
        if s then
            b.nr:SetText(i)
            b.t1:SetText(Many(s.n) .. "|r" .. (card.zone and TX(" spots", " Fundstellen") or (" " .. card.title)))
            local u = U()
            local d = ""
            if u then
                local c, px, py = u.PlayerWorld()
                d = u.DistText(u.Dist({ map = card.map, x = s.x * 100, y = s.y * 100 }, c, px, py))
            end
            b.t2:SetText(("%d, %d"):format(s.x * 100, s.y * 100) .. (d ~= "" and (" (" .. d .. ")") or ""))
        end
    end
    win.info:ClearAllPoints()
    win.info:SetPoint("TOPLEFT", 12, -72 - #round * 38); win.info:SetPoint("RIGHT", -10, 0)
    win.info:SetText(InfoText(row, card) .. "\n\n" .. GREY .. TX("The brighter, the more. Click a number: arrow there.", "Je heller, desto mehr. Klick auf eine Zahl: Richtungspfeil dorthin.") .. "|r")
    win.go:SetEnabled(card.spots[1] ~= nil)
    for i, b in ipairs(win.tabs) do
        local d = big.cards[i]
        b:SetShown(d ~= nil)
        if d then
            local on = d == card
            b.t1:SetText((on and GOLD or "") .. d.title)
            b.t2:SetText(d.zone and (d.lv and (TX("Level ", "Stufe ") .. d.lv) or "") or PL.Zone(d.map))
            b:SetBackdropColor(on and 0.23 or 0.1, on and 0.18 or 0.09, on and 0.08 or 0.07, 0.95)
            b:SetBackdropBorderColor(on and 1 or 0.35, on and 0.82 or 0.3, on and 0 or 0.2, 1)
        end
    end
end

function HU.OpenRow(row, cardNr, map, title)
    if not row then return end
    if not win then BuildBig() end
    local cards = Cards(KeyOf(row), row, RankOf(row), UnitLevel("player") or 1)
    for i, d in ipairs(cards) do if map and d.map == map and (d.zone or d.title == title) then cardNr = i break end end
    local card = cards[cardNr or 1]
    if not card then return end
    -- one that is not among the five gets the last place
    if (cardNr or 1) > 5 then cards = { cards[1], cards[2], cards[3], cards[4], card } end
    big.key, big.row, big.cards, big.card = KeyOf(row), row, cards, card
    if not win:IsShown() then
        if not (ns.Cascade and ns.Cascade(win)) then
            win:ClearAllPoints()
            local pos = S().huntPos
            if pos then win:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else win:SetPoint("CENTER") end
        end
        win:Show()
    end
    win:Raise()
    FillBig()
end

function HU.Open(key, rowNr, cardNr)
    if key ~= state.key then state.key = key; Load(key) end
    HU.OpenRow(list[rowNr or 1], cardNr)
end

------------------------------------------------------------
-- any material anywhere (gathering list, workbench, training): where a click leads, with an icon that says so
------------------------------------------------------------
-- "map", "vendor", "make" or "ah"
function HU.Way(id, source)
    if source == "vendor" or source == "make" then return source end
    local gid = PL.VEIN[id] or id
    local key, g = PL.KEYOF[gid], ns.GATHER and ns.GATHER[gid]
    if key and Rank(key) >= (g and g[2] or 1) then return "map" end
    if not key and CanDrop(id) then return "map" end
    return "ah"
end
local WAYS = { map = 0, vendor = 1, make = 2, ah = 3 }
function HU.WayIcon(t, way)
    local i = WAYS[way]
    t:SetShown(i ~= nil)
    if i then
        t:SetTexture(MEDIA .. "Fieldkit_ways")
        t:SetTexCoord(i / 4, (i + 1) / 4, 0, 1)
    end
end
function HU.WayText(way)
    return way == "map" and TX("Click: hunting map with the best places.", "Klick: Jagdkarte mit den besten Stellen.")
        or way == "vendor" and TX("Click: arrow to the nearest vendor.", "Klick: Richtungspfeil zum nächsten Händler.")
        or way == "make" and TX("Click: show the recipe in the workbench.", "Klick: Rezept in der Werkbank zeigen.")
        or TX("No good place known, better buy it at the auction house.", "Keine gute Stelle bekannt, besser im Auktionshaus kaufen.")
end
-- make = { profession, recipe name } when known
function HU.Click(id, source, make)
    local way = HU.Way(id, source)
    if way == "map" then
        local row = RowOf(id)
        if row then HU.OpenRow(row, 1) end
    elseif way == "vendor" then
        local v = ns.Gather and ns.Gather.NearestVendor and ns.Gather.NearestVendor(id)
        if v then
            FK().SetWaypoint({ map = v.map, x = v.x, y = v.y, name = v.name, title = ns.L and ns.L.VENDOR_TITLE or TX("Vendor", "Händler"), icon = Icon(id) })
        else
            FK().Print(TX("No vendor known for %s.", "Kein Händler für %s bekannt."):format(PL.ItemName(id)))
        end
    elseif way == "make" then
        if make and ns.Workbench then ns.Workbench.OpenRecipe(make[1], make[2]) end
    elseif not (ns.AHSearch and ns.AHSearch(id)) then
        FK().Print(PL.ItemName(id) .. ": " .. HU.WayText("ah"))
    end
    return way
end
function HU.OpenItem(id, map, title)
    local row = RowOf(id)
    if row then HU.OpenRow(row, 1, map, title) end
end

-- /fk jagd, /fk hunt: the map for the first gathering profession of this character
local function Command()
    local c = FK().Char()
    for _, key in ipairs({ "skinning", "herbalism", "mining", "fishing" }) do
        if c and c.profs and c.profs[key] then
            state.key = key
            Load(key)
            HU.Open(key, Pick(), 1)
            return
        end
    end
    FK().Print(TX("This character has no gathering profession.", "Dieser Charakter hat keinen Sammelberuf."))
end
if ns.Cmd then ns.Cmd.jagd, ns.Cmd.hunt, ns.Cmd.jagdkarte = Command, Command, Command end

-- new finds: the pictures are made again next time
local ev = CreateFrame("Frame")
for _, e in ipairs({ "LOOT_CLOSED", "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function()
    HU.Dirty()
    HU.rows = nil
    if page and page:IsVisible() and state.key and not InCombatLockdown() then
        local row = list[state.row]
        local off = state.off
        HU.LoadPage(row and row.items[1])
        page.slider:SetValue(off)
    end
end)
