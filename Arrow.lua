-- Fieldkit [Forever] - own waypoint arrow (0.4.1, 6 Dec 2026, idea from NodeSight).
-- A round icon of the target (profession for a trainer, item for a vendor) with a small
-- arrow circling it in the direction to walk, the yards and the name below. Short sounds
-- when you turn away from the target (higher = turn right, lower = turn left), a click when
-- you are back on course and a chime on arrival, then the arrow clears itself.
-- Shift + drag moves it, a right-click removes the target, Shift + right-click opens a menu.
-- 20 Dec 2026 (Andreas): without a target Fieldkit's round icon stays, paler, so the menu can
-- always be opened; as a ghost the arrow leads to your corpse.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

local floor, sqrt, sin, cos, atan2, abs, pi = math.floor, math.sqrt, math.sin, math.cos, math.atan2, math.abs, math.pi

local SIZE = 64
local ICON = 34
local ORBIT = 27
local ARRIVED = 10          -- yards: you are there
local OFF_COURSE = pi / 4   -- 45 degrees: a sound
local ON_COURSE = pi / 9    -- 20 degrees: back on course (click)
local SOUND_GAP = 3         -- seconds between two "turn" sounds

local frame, ring, icon, arrow, dist, name, hint
local target                -- { map, x, y, name, icon, wx, wy, cont }
local offCourse = false
local lastSound, lastX, lastY, lastMove = -100, nil, nil, 0
local movable = false

local function S() return ns.Core.DB().settings end
local function L() return ns.L or {} end

local function Play(kind)
    if S().arrowSound == false then return end
    local names = {
        right = { "IG_MINIMAP_ZOOM_IN", 864 },
        left = { "IG_MINIMAP_ZOOM_OUT", 867 },
        back = { "IG_MAINMENU_OPTION_CHECKBOX_ON", 856 },
        there = { "MAP_PING", 3175 },
    }
    local n = names[kind]
    if not n then return end
    local id = (SOUNDKIT and SOUNDKIT[n[1]]) or n[2]
    pcall(PlaySound, id, "SFX")
end

-- world position of a map point: continent, north (x), west (y) in yards
local function World(map, x, y)
    if not (map and C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not ok or not cont or not pos then return end
    local wx, wy = pos.x, pos.y
    if pos.GetXY then wx, wy = pos:GetXY() end
    if type(wx) ~= "number" then return end
    return cont, wx, wy
end

local function PlayerWorld()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return end
    local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or type(map) ~= "number" then return end
    local ok2, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not ok2 or not pos or not pos.GetXY then return end
    local x, y = pos:GetXY()
    if type(x) ~= "number" then return end
    return World(map, x * 100, y * 100)
end

-- saved in the screen's units: the frame's own ones are bigger or smaller with the arrow size
-- (20 Dec 2026, Andreas: at 120 % it jumped away from where it was dropped)
local function Size() return (S().arrowSize or 100) / 100 end
local function SavePlace()
    local k = Size()
    local x, top = frame:GetCenter(), frame:GetTop()
    local middle, screenTop = UIParent:GetCenter(), UIParent:GetTop()
    if x and top and middle and screenTop then
        S().arrowX, S().arrowY = floor(x * k - middle + 0.5), floor(top * k - screenTop + 0.5)
    end
end

local function Place()
    local scale = Size()
    frame:SetScale(scale)
    frame:ClearAllPoints()
    frame:SetPoint("TOP", UIParent, "TOP", (S().arrowX or 0) / scale, (S().arrowY or -150) / scale)
end

---------------------------------------------------------------------------
-- Herb mode (6 Dec 2026): the arrow points to the nearest herb spawn you can gather,
-- from GatherMate2 (your own finds and imported data) and the GatherMate2_Data package
-- (loaded on demand by Fieldkit if it is installed), else from NexusDB and what Fieldkit saw you find.
-- A trainer or vendor target comes first; afterwards the herbs come back.
-- Within 15 yards a spawn is skipped for two minutes and the next one is taken.
---------------------------------------------------------------------------
local HERB_REACHED = 15
local HERB_SKIP = 120
-- skill needed per GatherMate2 herb node ID (Classic values; unknown IDs are allowed)
local HERB_SKILL = {
    [401] = 1, [402] = 1, [403] = 15, [404] = 50, [405] = 70, [406] = 1, [407] = 85, [408] = 100,
    [409] = 115, [410] = 120, [411] = 125, [412] = 150, [413] = 160, [414] = 170, [415] = 185,
    [416] = 195, [417] = 205, [418] = 210, [419] = 1, [420] = 220, [421] = 230, [422] = 235,
    [423] = 245, [424] = 250, [425] = 260, [426] = 270, [427] = 280, [428] = 285, [429] = 290,
    [430] = 1, [431] = 300,
}
-- skill needed per GatherMate2 ore node ID (Classic values; unknown IDs are allowed)
local ORE_SKILL = {
    [201] = 1, [202] = 65, [203] = 125, [204] = 75, [205] = 155, [206] = 175, [207] = 175, [208] = 230,
    [209] = 75, [210] = 155, [211] = 230, [212] = 275, [213] = 245, [214] = 245, [215] = 275,
    [216] = 275, [217] = 230, [218] = 75, [219] = 65, [220] = 150,
}
-- the two kinds the gather arrow knows (6 Dec 2026: ore added)
local KINDS = {
    { setting = "herbArrow", gm = "Herb Gathering", data = "GatherMateData2HerbDB", prof = "herbalism",
      skill = HERB_SKILL, icon = "Interface\\Icons\\INV_Misc_Herb_01" },
    { setting = "oreArrow", gm = "Mining", data = "GatherMateData2MineDB", prof = "mining",
      skill = ORE_SKILL, icon = "Interface\\Icons\\INV_Ore_Copper_01" },
}
local herbSkipped = {}   -- "kind:map:coord" -> time it may be taken again
local herbTarget         -- like target, plus key
local herbNext = 0       -- next time the nearest herb is worked out again
local mapCache = {}      -- map -> { cont, x0, y0, dxx, dxy, dyx, dyy } (map 0..1 to world)
local triedData = false

local function GM()
    local A = LibStub and LibStub("AceAddon-3.0", true)
    return A and A:GetAddon("GatherMate2", true)
end

local function ProfSkill(key)
    local c = ns.Core.Char and ns.Core.Char()
    local p = c and c.profs and c.profs[key]
    return p and p.rank or nil
end

-- is the gather arrow on for at least one kind?
-- herb and ore arrow are per character (6 Dec 2026: the paladin inherited the druid's
-- herb arrow) and only count when the character knows the profession
local function CharSet()
    local c = ns.Core.Char and ns.Core.Char()
    return c or {}
end
local KIND_PROF = { herbArrow = "herbalism", oreArrow = "mining" }
local function KindOn(setting)
    return CharSet()[setting] == true and ProfSkill(KIND_PROF[setting]) ~= nil
end
local function GatherOn()
    return S().arrow ~= false and (KindOn("herbArrow") or KindOn("oreArrow"))
end

local function MapToWorld(map)
    local m = mapCache[map]
    if m ~= nil then return m end
    local c0, x0, y0 = World(map, 0, 0)
    local c1, x1, y1 = World(map, 100, 0)
    local c2, x2, y2 = World(map, 0, 100)
    if c0 and c1 and c2 then
        m = { c0, x0, y0, x1 - x0, y1 - y0, x2 - x0, y2 - y0 }
    else
        m = false
    end
    mapCache[map] = m
    return m
end

local function Decode(coord)
    local x = floor(coord / 1000000) / 10000
    local y = floor((coord % 1000000) / 100) / 10000
    return x, y
end

-- the six capitals (14 Dec 2026, Andreas): gathering pauses there unless "also in cities" is on;
-- a target you set (trainer, vendor, forge) still shows
local CAPITALS = { [1453] = true, [1455] = true, [1457] = true, [1454] = true, [1456] = true, [1458] = true }
local function InCapital(map)
    for _ = 1, 4 do
        if not map or map == 0 then return false end
        if CAPITALS[map] then return true end
        local ok, info = pcall(C_Map.GetMapInfo, map)
        map = ok and info and info.parentMapID or nil
        -- stop at zone level: a city's parent is its zone, not a capital
        if ok and info and info.mapType and info.mapType <= 3 then return false end
    end
    return false
end

local function PickHerb()
    if not (C_Map and C_Map.GetBestMapForUnit) then return end
    local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or type(map) ~= "number" then return end
    if not S().gatherCities and InCapital(map) then herbTarget = nil return end
    local pc, px, py = PlayerWorld()
    local m = MapToWorld(map)
    if not (pc and m and m[1] == pc) then herbTarget = nil return end
    if not triedData then
        triedData = true
        local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
        if load and not InCombatLockdown() and not (GatherMateData2HerbDB or GatherMateData2MineDB) then
            pcall(load, "GatherMate2_Data")
        end
    end
    local now = GetTime()
    local gm = GM()
    local best, bestD
    -- one map: its herb / ore spots; zone = map ID, mm = its transform to world coordinates
    local function Scan(zone, mm, kind, skill)
            local prefix = kind.gm .. ":" .. zone .. ":"
            local function Consider(coord, id, x, y, need)
                if type(coord) ~= "number" or type(id) ~= "number" then return end
                local item = need and id
                need = need or kind.skill[id]
                if need and skill and skill < need then return end
                if not x then x, y = Decode(coord) end
                local wx = mm[2] + mm[4] * x + mm[6] * y
                local wy = mm[3] + mm[5] * x + mm[7] * y
                local d = (wx - px) ^ 2 + (wy - py) ^ 2
                -- the key (a new text) only for spots that are nearer than the best one (30 Dec 2026)
                if not bestD or d < bestD then
                    local key = prefix .. coord
                    if (herbSkipped[key] or 0) > now then return end
                    best, bestD = { coord = coord, id = id, wx = wx, wy = wy, key = key, kind = kind, zone = zone, item = item }, d
                end
            end
            if gm and gm.GetNodesForZone then
                local okI, iter, st, init = pcall(gm.GetNodesForZone, gm, zone, kind.gm, true)
                if okI and iter then for coord, id in iter, st, init do Consider(coord, id) end end
            end
            local db = _G[kind.data]
            local data = db and db[zone]
            if data then for coord, id in pairs(data) do Consider(coord, id) end end
            -- 25 Dec 2026 (Andreas): without GatherMate2 the places of NexusDB; your own finds in any case
            local PL = ns.Places
            if PL then
                for _, p in ipairs(PL.ArrowSpots(kind.prof, zone, db ~= nil)) do
                    Consider(floor(p[1] * 1000 + 0.5) * 1000 + floor(p[2] * 1000 + 0.5), p[3], p[1], p[2], p[4])
                end
            end
    end
    for _, kind in ipairs(KINDS) do
        if KindOn(kind.setting) then Scan(map, m, kind, ProfSkill(kind.prof)) end
    end
    -- nothing in this map (a city, for example): if wanted, the nearest in any zone of
    -- this continent (6 Dec 2026, Andreas: a switch "also in cities")
    if not best and S().gatherCities then
        for _, kind in ipairs(KINDS) do
            if KindOn(kind.setting) then
                local db = _G[kind.data] or (ns.Places and ns.Places.ArrowZones())
                if db then
                    local skill = ProfSkill(kind.prof)
                    for zone in pairs(db) do
                        if zone ~= map then
                            local mm = MapToWorld(zone)
                            if mm and mm[1] == pc then Scan(zone, mm, kind, skill) end
                        end
                    end
                end
            end
        end
    end
    if not best then herbTarget = nil return end
    if herbTarget and herbTarget.key == best.key then return end
    local name, tex
    if best.item then
        name = ns.Places.ItemName(best.item)
        local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
        local okI, t = pcall(fn, best.item)
        tex = okI and t or nil
    elseif gm then
        local okN, n = pcall(gm.GetNameForNode, gm, best.kind.gm, best.id)
        name = okN and n or nil
        tex = gm.nodeTextures and gm.nodeTextures[best.kind.gm] and gm.nodeTextures[best.kind.gm][best.id]
    end
    herbTarget = { name = type(name) == "string" and name or "?", icon = tex or best.kind.icon, cont = pc,
        wx = best.wx, wy = best.wy, key = best.key, herb = true, map = best.zone }
    offCourse = false
end

-- Where your corpse lies: the game knows it, for the zone you are in or the maps above it.
-- If it does not say, the place where you died (not known in dungeons).
local deathSpot, corpse
local corpseNext = 0
local function Corpse()
    local now = GetTime()
    if now < corpseNext then return corpse end
    corpseNext = now + 1
    local cont, wx, wy
    local D = C_DeathInfo
    if D and D.GetCorpseMapPosition and C_Map and C_Map.GetBestMapForUnit then
        local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
        for _ = 1, 4 do
            if not ok or type(map) ~= "number" or map == 0 then break end
            local okP, pos = pcall(D.GetCorpseMapPosition, map)
            if okP and pos and pos.GetXY then
                local x, y = pos:GetXY()
                if type(x) == "number" and (x ~= 0 or y ~= 0) then cont, wx, wy = World(map, x * 100, y * 100) end
            end
            if cont then break end
            local okI, info = pcall(C_Map.GetMapInfo, map)
            map = okI and info and info.parentMapID
        end
    end
    if not cont and deathSpot then cont, wx, wy = deathSpot[1], deathSpot[2], deathSpot[3] end
    corpse = cont and { corpse = true, cont = cont, wx = wx, wy = wy, icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
        name = GetLocale() == "deDE" and "Deine Leiche" or "Your corpse" } or nil
    return corpse
end

-- does the arrow have anything to do at all? Then the frame runs, even while it is invisible
local function Needed()
    return target or movable or GatherOn() or (S().arrow ~= false and (S().arrowIdle ~= false or S().arrowCorpse ~= false))
end

-- what it looks like: t = target, herb or corpse, "idle" or "move"
local shown
local function Dress(t)
    if shown ~= t then
        shown = t
        if t == "idle" then
            icon:SetTexture("Interface\\AddOns\\Fieldkit\\Fieldkit_minimap")
            icon:SetTexCoord(0, 1, 0, 1)
        else
            icon:SetTexture(t == "move" and "Interface\\Icons\\INV_Misc_Map_01" or t.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- cut the icon's own frame edge
        end
        name:SetText(type(t) == "table" and t.name or "")
        offCourse, lastX = false, nil
        frame:SetAlpha(t == "idle" and 0.55 or 1)
        frame:EnableMouse(true)
    end
end
local function Away() -- invisible, but it keeps looking
    if shown == "away" then return end
    shown = "away"
    frame:SetAlpha(0)
    frame:EnableMouse(false)
end

local Update -- forward
local MapPin -- forward: the target on the world map
local pace = 0.05 -- seconds between two looks: smooth while it points somewhere, slower without a target

local function Make()
    frame = CreateFrame("Frame", "FieldkitArrow", UIParent)
    frame:SetSize(SIZE, SIZE + 28)
    frame:SetFrameStrata("DIALOG") -- 23 Dec 2026 (Andreas): always above every window
    frame:SetFrameLevel(400)
    frame:SetClampedToScreen(true)

    -- round icon in a thin gold ring (6 Dec 2026: SetMask did nothing on Forever, so the
    -- circles are cut with mask textures, the modern way)
    local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
    local function Round(tex)
        if tex.AddMaskTexture and frame.CreateMaskTexture then
            local m = frame:CreateMaskTexture()
            m:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(tex)
            tex:AddMaskTexture(m)
        elseif tex.SetMask then
            tex:SetMask(MASK)
        end
    end
    local gold = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    gold:SetSize(ICON + 6, ICON + 6)
    gold:SetPoint("CENTER", frame, "TOP", 0, -SIZE / 2)
    gold:SetTexture("Interface\\Buttons\\WHITE8x8")
    gold:SetVertexColor(0.85, 0.68, 0.25, 1)
    Round(gold)

    ring = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    ring:SetSize(ICON + 2, ICON + 2)
    ring:SetPoint("CENTER", gold, "CENTER")
    ring:SetTexture("Interface\\Buttons\\WHITE8x8")
    ring:SetVertexColor(0.05, 0.05, 0.05, 1)
    Round(ring)

    icon = frame:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON - 2, ICON - 2)
    icon:SetPoint("CENTER", ring, "CENTER")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- cut the icon's own frame edge
    Round(icon)

    arrow = frame:CreateTexture(nil, "OVERLAY")
    local ok = pcall(arrow.SetAtlas, arrow, "Navigation-Tracked-Arrow", false)
    if not ok or not arrow:GetAtlas() then arrow:SetTexture("Interface\\Minimap\\MinimapArrow") end
    arrow:SetSize(22, 18)

    dist = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dist:SetPoint("TOP", ring, "BOTTOM", 0, -6)
    name = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("TOP", dist, "BOTTOM", 0, -1)

    hint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOM", frame, "TOP", 0, 2)
    hint:SetText(L().ARROW_DRAG or "Drag to move")
    hint:Hide()

    frame:RegisterForDrag("LeftButton")
    -- 14 Dec 2026 (Andreas): Shift + drag moves it any time, as the leyline arrow and SquaredAway
    frame:SetScript("OnDragStart", function(self)
        if movable or (IsShiftKeyDown() and self:GetAlpha() > 0) then self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePlace()
        Place()
    end)
    frame:SetScript("OnMouseUp", function(_, button)
        -- 15 Dec 2026 (Andreas): Shift + right-click opens a small menu (was Ctrl + click)
        if button == "RightButton" and IsShiftKeyDown() then
            if ns.Arrow.Menu then ns.Arrow.Menu() end
            return
        end
        if button ~= "RightButton" or type(shown) ~= "table" or shown.corpse then return end
        if not target and herbTarget then
            -- herb: skip this spawn for two minutes, take the next
            herbSkipped[herbTarget.key] = GetTime() + HERB_SKIP
            herbTarget, herbNext = nil, 0
        elseif ns.Core.ClearWaypoint then
            ns.Core.ClearWaypoint()
        end
    end)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetScript("OnEnter", function(self)
        local de = GetLocale() == "deDE"
        local t = shown
        if not t or t == "away" then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        if type(t) ~= "table" then
            GameTooltip:AddLine(de and "Fieldkit-Richtungspfeil" or "Fieldkit arrow", 1, 1, 1)
            GameTooltip:AddLine(de and "Kein Ziel. Wähle eins im Menü oder klicke einen Lehrer oder Händler an."
                or "No target. Choose one in the menu or click a trainer or vendor.", 1, 0.82, 0, true)
            GameTooltip:AddLine(de and "Umschalt + Rechtsklick: Menü." or "Shift + right-click: menu.", 0.5, 0.75, 1, true)
            GameTooltip:AddLine(de and "Umschalt + Ziehen: verschieben." or "Shift + drag: move.", 0.5, 0.75, 1, true)
            GameTooltip:Show()
            return
        end
        GameTooltip:AddLine(t.title and (t.name .. ", " .. t.title) or t.name, 1, 1, 1)
        -- the zone it is in (6 Dec 2026)
        if t.map and C_Map and C_Map.GetMapInfo then
            local okM, info = pcall(C_Map.GetMapInfo, t.map)
            if okM and info and info.name then
                GameTooltip:AddLine((L().ARROW_ZONE or "Zone: %s"):format(info.name), 1, 0.82, 0)
            end
        end
        if not t.corpse then
            GameTooltip:AddLine(t.herb and (L().ARROW_TIP_HERB or "Right-click: skip this one.")
                or (L().ARROW_TIP or "Right-click: remove."), 0.5, 0.75, 1, true)
        end
        GameTooltip:AddLine(GetLocale() == "deDE" and "Umschalt + Ziehen: verschieben." or "Shift + drag: move.", 0.5, 0.75, 1, true)
        GameTooltip:AddLine(GetLocale() == "deDE" and "Umschalt + Rechtsklick: Menü." or "Shift + right-click: menu.", 0.5, 0.75, 1, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local acc = 0
    frame:SetScript("OnUpdate", function(_, el)
        acc = acc + el
        if acc < pace then return end
        acc = 0
        Update()
    end)
    frame:Hide()
end

function Update()
    if not Needed() then
        shown = nil
        frame:Hide()
        return
    end
    local t = target
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") and not movable then
        -- dead: away (13 Dec 2026, Andreas); as a ghost: to your corpse. Your own target waits.
        herbTarget = nil
        local ghost = UnitIsGhost and UnitIsGhost("player")
        t = ghost and S().arrow ~= false and S().arrowCorpse ~= false and Corpse() or nil
        if not t then Away() return end
    elseif not t and GatherOn() then
        local now = GetTime()
        if now >= herbNext then
            herbNext = now + 2
            PickHerb()
        end
        t = herbTarget
    end
    pace = t and 0.05 or 0.25
    if not t then
        arrow:Hide()
        if movable then -- a preview to move while the settings are open
            Dress("move")
            dist:SetText(L().ARROW_PREVIEW or "Fieldkit arrow")
            dist:SetTextColor(1, 0.82, 0)
        elseif S().arrow ~= false and S().arrowIdle ~= false and not InCombatLockdown()
            and not (IsInInstance and IsInInstance()) and not (UnitOnTaxi and UnitOnTaxi("player")) then
            Dress("idle")
            dist:SetText("")
        else
            Away()
        end
        return
    end
    Dress(t)
    local pc, px, py = PlayerWorld()
    if not (pc and t.cont and pc == t.cont) then
        -- other continent (or no position, e.g. in an instance): no direction
        arrow:Hide()
        dist:SetText(L().ARROW_FAR or "other region")
        dist:SetTextColor(0.7, 0.7, 0.7)
        return
    end
    local dx, dy = t.wx - px, t.wy - py -- north, west
    local yards = sqrt(dx * dx + dy * dy)
    if S().units == "m" then
        dist:SetText(floor(yards * 0.9144 + 0.5) .. " m")
    else
        dist:SetText(floor(yards + 0.5) .. " yd")
    end

    local now = GetTime()
    if not lastX or abs(px - lastX) + abs(py - lastY) > 0.3 then lastMove = now end
    lastX, lastY = px, py

    if t.herb then
        if yards <= HERB_REACHED then
            herbSkipped[t.key] = now + HERB_SKIP
            herbTarget, herbNext = nil, 0
            Play("back")
            return
        end
    elseif not t.corpse and yards <= ARRIVED then
        Play("there")
        if ns.Core.Print then ns.Core.Print((L().ARROW_THERE or "Arrived: %s"):format(t.name)) end
        if ns.Core.ClearWaypoint then ns.Core.ClearWaypoint(true) end
        return
    end

    local facing = GetPlayerFacing and GetPlayerFacing()
    if type(facing) ~= "number" then
        arrow:Hide()
        dist:SetTextColor(1, 0.82, 0)
        return
    end
    -- angle of the target, 0 = north, counter-clockwise; relative to where you face
    local rel = atan2(dy, dx) - facing
    rel = (rel + pi) % (2 * pi) - pi
    arrow:Show()
    arrow:ClearAllPoints()
    arrow:SetPoint("CENTER", ring, "CENTER", -sin(rel) * ORBIT, cos(rel) * ORBIT)
    arrow:SetRotation(rel)
    local a = abs(rel)
    if a < ON_COURSE * 1.5 then
        arrow:SetVertexColor(0.3, 1, 0.3); dist:SetTextColor(0.3, 1, 0.3)
    elseif a < pi / 2 then
        arrow:SetVertexColor(1, 0.85, 0.2); dist:SetTextColor(1, 0.85, 0.2)
    else
        arrow:SetVertexColor(1, 0.3, 0.3); dist:SetTextColor(1, 0.3, 0.3)
    end

    -- sounds: only while moving, not in combat, not on a flight path
    local quiet = (now - lastMove > 1) or InCombatLockdown() or (UnitOnTaxi and UnitOnTaxi("player"))
    if a > OFF_COURSE then
        if not offCourse and not quiet and now - lastSound > SOUND_GAP then
            Play(rel > 0 and "left" or "right")
            lastSound = now
            offCourse = true
        end
    elseif a < ON_COURSE and offCourse then
        offCourse = false
        if not quiet then Play("back") end
    end
end

ns.Arrow = {}

function ns.Arrow.IsOn()
    return S().arrow ~= false
end

-- w = { map, x, y (0..100), name, title, icon }
function ns.Arrow.Set(w)
    if not frame then Make() end
    local cont, wx, wy = World(w.map, w.x, w.y)
    target = { map = w.map, x = w.x, y = w.y, name = w.name or "?", title = w.title, cont = cont, wx = wx, wy = wy, icon = w.icon }
    Place()
    frame:Show()
    Update()
    MapPin()
end

-- show or hide the frame after a change
local function Wake()
    if not (ns.Core and ns.Core.DB and ns.Core.DB()) then return end
    if not Needed() then
        if frame then shown = nil; frame:Hide() end
        return
    end
    if not frame then Make() end
    Place()
    frame:Show()
    Update()
end
ns.Arrow.Wake = Wake

function ns.Arrow.Clear()
    target = nil
    herbTarget, herbNext = nil, 0
    Wake()
    MapPin()
end

-- herb mode on or off (settings switch, /fk kraut)
function ns.Arrow.HerbMode(on, setting)
    CharSet()[setting or "herbArrow"] = on and true or false
    herbTarget, herbNext = nil, 0
    Wake()
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_DEAD")
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_DEAD" then
        local cont, wx, wy = PlayerWorld()
        deathSpot = cont and { cont, wx, wy } or nil
        corpse, corpseNext = nil, 0
        return
    end
    herbTarget, herbNext, mapCache = nil, 0, {}
    Wake()
end)

-- movable while the settings window is open
function ns.Arrow.SetMovable(on)
    movable = on and ns.Arrow.IsOn() or false
    Wake()
    if frame then
        hint:SetShown(movable)
        frame:SetFrameStrata(movable and "FULLSCREEN_DIALOG" or "DIALOG") -- over the setup, so you always see it there
    end
end

-- are there any herb and ore spots? From GatherMate2 or (since 25 Dec 2026) from NexusDB
function ns.Arrow.GatherMateOn() return GM() ~= nil or (ns.DB and rawget(ns.DB, "NodeSpots") ~= nil) or false end

function ns.Arrow.Refresh()
    if frame then Place() end
end

------------------------------------------------------------
-- The target on the world map (30 Dec 2026, Andreas): the same round icon where the vendor or trainer
-- stands. Fieldkit's own frame on the map, so the game's waypoint and other addons stay as they are.
------------------------------------------------------------
do
    local pin
    local hookedMap = false
    -- where the target is on the map shown (0 to 1), nil: not on it
    local function Spot(map)
        if map == target.map then return target.x / 100, target.y / 100 end
        if not (target.cont and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
        local ok, m, pos = pcall(C_Map.GetMapPosFromWorldPos, target.cont, CreateVector2D(target.wx, target.wy), map)
        if not ok or m ~= map or not pos then return nil end
        local x, y = pos.x, pos.y
        if pos.GetXY then x, y = pos:GetXY() end
        if type(x) ~= "number" or type(y) ~= "number" or x <= 0 or x >= 1 or y <= 0 or y >= 1 then return nil end
        return x, y
    end
    local function MakePin(canvas)
        pin = CreateFrame("Frame", "FieldkitMapPin", canvas)
        pin:SetSize(30, 30)
        pin:SetFrameLevel(canvas:GetFrameLevel() + 3000) -- over the map's own marks
        local function Disc(layer, sub, size, r, g, b)
            local t = pin:CreateTexture(nil, layer, nil, sub)
            t:SetSize(size, size)
            t:SetPoint("CENTER")
            if r then t:SetTexture("Interface\\Buttons\\WHITE8x8"); t:SetVertexColor(r, g, b, 1) end
            if t.AddMaskTexture and pin.CreateMaskTexture then
                local m = pin:CreateMaskTexture()
                m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m:SetAllPoints(t)
                t:AddMaskTexture(m)
            end
            return t
        end
        Disc("BACKGROUND", 1, 30, 0.05, 0.05, 0.05)
        Disc("BACKGROUND", 2, 28, 1, 0.82, 0)
        Disc("BACKGROUND", 3, 24, 0.05, 0.05, 0.05)
        pin.icon = Disc("ARTWORK", 1, 22)
        pin.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        pin:SetScript("OnEnter", function(self)
            if not target then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Fieldkit", 0.56, 0.75, 0.35)
            GameTooltip:AddLine(target.name, 1, 1, 1)
            if target.title then GameTooltip:AddLine(target.title, 1, 0.82, 0) end
            GameTooltip:Show()
        end)
        pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pin:EnableMouse(true)
        if pin.SetMouseClickEnabled then pin:SetMouseClickEnabled(false) end -- clicks go on to the map
    end
    local function Show()
        local WM = _G.WorldMapFrame
        if not (WM and WM.GetCanvas and WM.GetMapID) then return end
        local x, y
        if target and S().mapPin ~= false and WM:IsShown() then
            local map = WM:GetMapID()
            if type(map) == "number" then x, y = Spot(map) end
        end
        if not x then if pin then pin:Hide() end return end
        local canvas = WM:GetCanvas()
        if not pin then MakePin(canvas) end
        -- the map is zoomed, the mark keeps its size
        local zoom = WM.GetCanvasScale and WM:GetCanvasScale() or 1
        if type(zoom) ~= "number" or zoom <= 0 then zoom = 1 end
        pin:SetScale(1 / zoom)
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", canvas, "TOPLEFT", canvas:GetWidth() * x * zoom, -canvas:GetHeight() * y * zoom)
        pin.icon:SetTexture(target.icon or "Interface\\Icons\\INV_Misc_Map_01")
        pin:Show()
    end
    function MapPin()
        local WM = _G.WorldMapFrame
        if WM and not hookedMap and WM.OnMapChanged then
            hookedMap = true
            local function Again() pcall(Show) end
            WM:HookScript("OnShow", Again)
            hooksecurefunc(WM, "OnMapChanged", Again)
            if WM.OnCanvasScaleChanged then hooksecurefunc(WM, "OnCanvasScaleChanged", Again) end
        end
        pcall(Show)
    end
    ns.Arrow.MapPin = MapPin
end

------------------------------------------------------------
-- Menu on the arrow (14 Dec 2026, Andreas): Shift + right-click. Gathering only for the
-- professions this character has, the nearest repair and trainers, Fieldkit's windows.
------------------------------------------------------------
do
    local DE = GetLocale() == "deDE"
    local TX = ns.TX
    local CHECK = "Interface\\Buttons\\UI-CheckBox-Check"
    local menu = CreateFrame("Frame", "FieldkitArrowMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    if menu.SetBackdrop then
        menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        menu:SetBackdropColor(0.06, 0.07, 0.09, 0.97)
        menu:SetBackdropBorderColor(0.22, 0.26, 0.32, 1)
    end
    menu:Hide()
    tinsert(UISpecialFrames, "FieldkitArrowMenu")
    menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    menu.title:SetPoint("TOPLEFT", 10, -8)
    menu.title:SetText("|cff8fbf5aFieldkit|r")
    menu.items, menu.lines = {}, {}

    local function Item(i)
        local b = menu.items[i]
        if b then return b end
        b = CreateFrame("Button", nil, menu)
        b:SetHeight(20)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        b.check = b:CreateTexture(nil, "ARTWORK")
        b.check:SetSize(16, 16)
        b.check:SetPoint("LEFT", 6, 0)
        b.check:SetTexture(CHECK)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(14, 14)
        b.icon:SetPoint("LEFT", 7, 0)
        b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        b.t:SetPoint("LEFT", 26, 0)
        b:SetScript("OnClick", function(self)
            if self.off then return end
            if not self.stay then menu:Hide() end
            self.fn()
            if self.stay and menu:IsShown() then ns.Arrow.Menu(true) end
        end)
        menu.items[i] = b
        return b
    end
    local function Line(i)
        local l = menu.lines[i]
        if l then return l end
        l = menu:CreateTexture(nil, "ARTWORK")
        l:SetHeight(1)
        l:SetColorTexture(0.22, 0.26, 0.32, 1)
        menu.lines[i] = l
        return l
    end

    local function Win(name) return ns[name] and ns[name].Toggle end
    local function ProfName(key)
        local p = ns.Data and ns.Data.PROFS and ns.Data.PROFS[key]
        local n = p and p.spell and ns.Src and ns.Src.SpellName and ns.Src.SpellName(p.spell)
        return (n and n ~= "") and n or (p and p.names and (DE and p.names[2] or p.names[1])) or key
    end
    local function ProfIcon(key)
        return ns.Src and ns.Src.ProfIcon and ns.Src.ProfIcon(key) or nil
    end

    local function Build()
        local list = {}
        local gm = ns.Arrow.GatherMateOn()
        -- gathering: only what this character can gather
        local any = false
        for _, k in ipairs(KINDS) do
            if ProfSkill(k.prof) then
                any = true
                local on = CharSet()[k.setting] == true
                list[#list + 1] = {
                    text = (k.prof == "herbalism" and TX("Gather herbs", "Kräuter sammeln") or TX("Gather ore", "Erz sammeln"))
                        .. (gm and "" or ("  |cff999999" .. TX("(needs a newer NexusDB)", "(braucht eine neuere NexusDB)") .. "|r")),
                    check = on, off = not gm, stay = true,
                    fn = function() ns.Arrow.HerbMode(not on, k.setting) end,
                }
            end
        end
        if any then list[#list + 1] = { line = true } end
        -- ways: repair and trainers of my professions
        if ns.Vendors and ns.Vendors.ArrowRepair then
            list[#list + 1] = { text = TX("Arrow to the nearest repair", "Richtungspfeil zum nächsten Reparierer"), icon = "Interface\\Minimap\\Tracking\\Repair",
                fn = function() ns.Vendors.ArrowRepair() end }
        end
        -- 14 Dec 2026: anvil, forge, cooking fire, only for the professions that need them
        if ns.Vendors and ns.Vendors.ArrowStation then
            for _, kind in ipairs(ns.Vendors.STATION_ORDER) do
                local st = ns.Vendors.STATION[kind]
                if ns.Vendors.StationWanted(kind) then
                    list[#list + 1] = { text = st.to, icon = st.icon, fn = function() ns.Vendors.ArrowStation(kind) end }
                end
            end
        end
        local c = ns.Core.Char and ns.Core.Char()
        if ns.Sources and ns.Sources.TrainerCommand and c and c.profs then
            for _, key in ipairs((ns.Data and ns.Data.ORDER) or {}) do
                if c.profs[key] then
                    list[#list + 1] = { text = TX("Trainer: ", "Lehrer: ") .. ProfName(key), icon = ProfIcon(key),
                        fn = function() ns.Sources.TrainerCommand(key) end }
                end
            end
        end
        list[#list + 1] = { line = true }
        -- windows
        local gs = ns.Core.DB and ns.Core.DB().settings
        if ns.Vendors then list[#list + 1] = { text = TX("Vendors", "Händlerliste"), icon = "Interface\\GossipFrame\\VendorGossipIcon", fn = Win("Vendors") } end
        if ns.Teachers then list[#list + 1] = { text = TX("Trainers", "Lehrerliste"), icon = ns.Teachers.ICON, fn = Win("Teachers") } end
        if ns.Workbench then list[#list + 1] = { text = TX("Workbench", "Werkbank"), icon = "Interface\\Icons\\Trade_BlackSmithing", fn = Win("Workbench") } end
        if ns.Book then list[#list + 1] = { text = TX("Recipe book", "Rezeptbuch"), icon = "Interface\\Icons\\INV_Misc_Book_09", fn = Win("Book") } end
        if ns.Gather and ns.Gather.Toggle then
            list[#list + 1] = { text = TX("Gathering list", "Sammelliste"), check = gs and gs.gatherShow and true or false, stay = true,
                fn = function() ns.Gather.Toggle() end }
        end
        if ns.Overview then list[#list + 1] = { text = TX("Overview", "Übersicht"), icon = "Interface\\AddOns\\Fieldkit\\Fieldkit_logo", fn = Win("Overview") } end
        if ns.Chars then list[#list + 1] = { text = TX("Professions of all characters", "Berufe aller Charaktere"), icon = "Interface\\Icons\\INV_Misc_GroupNeedMore", fn = Win("Chars") } end
        if ns.ToggleSettings then list[#list + 1] = { text = TX("Setup", "Setup"), icon = "Interface\\Buttons\\UI-OptionsButton", fn = function() ns.ToggleSettings() end } end
        -- remove the target (also a right-click on the arrow)
        if target then
            list[#list + 1] = { line = true }
            list[#list + 1] = { text = TX("Remove the target", "Ziel entfernen"), fn = function()
                if ns.Core.ClearWaypoint then ns.Core.ClearWaypoint() else ns.Arrow.Clear() end
            end }
        end
        return list
    end

    -- keep: rebuild in place (after a switch), else open at the cursor
    function ns.Arrow.Menu(keep)
        local list = Build()
        local y, nb, nl = -26, 0, 0
        local w = 150
        for _, it in ipairs(list) do
            if it.line then
                nl = nl + 1
                local l = Line(nl)
                l:ClearAllPoints()
                l:SetPoint("TOPLEFT", 8, y - 4); l:SetPoint("RIGHT", menu, "RIGHT", -8, 0)
                l:Show()
                y = y - 9
            else
                nb = nb + 1
                local b = Item(nb)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", 4, y); b:SetPoint("RIGHT", menu, "RIGHT", -4, 0)
                b.t:SetText(it.text)
                b.t:SetTextColor(it.off and 0.5 or 1, it.off and 0.5 or 1, it.off and 0.5 or 1)
                b.fn, b.off, b.stay = it.fn or function() end, it.off, it.stay
                b.check:SetShown(it.check == true)
                b.icon:SetShown(it.check == nil and it.icon ~= nil)
                if it.icon then b.icon:SetTexture(it.icon) end
                b:Show()
                w = math.max(w, b.t:GetStringWidth() + 40)
                y = y - 20
            end
        end
        for i = nb + 1, #menu.items do menu.items[i]:Hide() end
        for i = nl + 1, #menu.lines do menu.lines[i]:Hide() end
        menu:SetSize(w, -y + 6)
        if not keep then
            local x, cy = GetCursorPosition()
            local sc = UIParent:GetEffectiveScale()
            menu:ClearAllPoints()
            menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / sc - 4, cy / sc + 4)
        end
        menu:Show()
    end
    -- a click anywhere else closes it
    menu:SetScript("OnShow", function(self) pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
    menu:SetScript("OnHide", function(self) pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
    menu:SetScript("OnEvent", function(self)
        C_Timer.After(0, function() if not self:IsMouseOver() then self:Hide() end end)
    end)
end

------------------------------------------------------------
-- Minimap tracking (6 Dec 2026): switch on "Find Herbs" and "Find Minerals" in the
-- minimap tracking menu by itself when the character has the profession.
-- Per character, settings: Sammler -> "Auf der Minimap zeigen" (on by default).
------------------------------------------------------------
ns.Track = {}
do
    local SPELLS = { herbalism = 2383, mining = 2580 } -- Find Herbs, Find Minerals
    local NAMES = {
        herbalism = { "find herbs", "kräutersuche", "kräuter finden" },
        mining = { "find minerals", "mineraliensuche", "mineralien finden" },
        -- 8 Dec 2026 (Andreas): the class trainer, for every class, always ticked
        trainer = { "class trainer", "klassenlehrer", "lehrer für eine klasse" },
        -- and the profession trainer ("Berufsausbilder" in Forever)
        proftrainer = { "profession trainer", "berufsausbilder", "berufslehrer" },
    }
    -- words that must all be in the name (Forever: "Lehrer für eine Klasse"); the
    -- profession trainer has "Lehrer" but not "Klasse", so it is never hit
    local WORDS = { trainer = { { "lehrer", "klasse" }, { "trainer", "class" } } }
    local KEYS = { "herbalism", "mining", "trainer", "proftrainer" }
    local warned = false

    local function Info(i)
        local M = C_Minimap
        if M and M.GetTrackingInfo then
            local ok, a, _, c, _, _, f = pcall(M.GetTrackingInfo, i)
            if not ok then return end
            if type(a) == "table" then return a.name, a.active, a.spellID end
            return a, c, f
        elseif GetTrackingInfo then
            local ok, name, _, active = pcall(GetTrackingInfo, i)
            if ok then return name, active end
        end
    end

    local function Count()
        local M = C_Minimap
        if M and M.GetNumTrackingTypes then return M.GetNumTrackingTypes() or 0 end
        return GetNumTrackingTypes and GetNumTrackingTypes() or 0
    end

    local function SetT(i, on)
        local M = C_Minimap
        if M and M.SetTracking then return pcall(M.SetTracking, i, on) end
        if SetTracking then return pcall(SetTracking, i, on) end
    end

    local function Find(key)
        local spell, names = SPELLS[key], NAMES[key]
        for i = 1, Count() do
            local name, active, spellID = Info(i)
            local low = type(name) == "string" and name:lower() or ""
            local hit = spell ~= nil and spellID == spell
            if not hit then for _, n in ipairs(names) do if low == n then hit = true end end end
            if not hit and WORDS[key] then
                for _, set in ipairs(WORDS[key]) do
                    local all = true
                    for _, w in ipairs(set) do if not low:find(w, 1, true) then all = false end end
                    if all then hit = true end
                end
            end
            if hit then return i, active end
        end
    end

    local function Wanted(key)
        local C = ns.Core and ns.Core.Char and ns.Core.Char()
        if not C then return false end
        -- the class trainer needs no profession
        if key ~= "trainer" and key ~= "proftrainer" and (not C.profs or not C.profs[key]) then return false end
        return not (C.track and C.track[key] == false)
    end

    local function Remember(key, on)
        local C = ns.Core and ns.Core.Char and ns.Core.Char()
        if not C then return end
        C.track = C.track or {}
        if on then C.track[key] = nil else C.track[key] = false end
    end

    -- true / false from the minimap, nil when the search does not exist (profession missing)
    function ns.Track.IsOn(key)
        local i, active = Find(key)
        if not i then return nil end
        return active and true or false
    end

    -- switch in the settings: remember it and switch the minimap search
    local busy, ready = false, false
    function ns.Track.Set(key, on)
        Remember(key, on)
        local i, active = Find(key)
        if i and (active and true or false) ~= on then
            busy = true
            SetT(i, on)
            C_Timer.After(0.5, function() busy = false end)
        end
        if ns.SettingsRefresh then C_Timer.After(0.1, ns.SettingsRefresh) end
    end

    -- at login and when a profession is learned: switch on what is wanted
    function ns.Track.Apply()
        C_Timer.After(1, function() ready = true end)
        for _, k in ipairs(KEYS) do
            local i, active = Find(k)
            if i and Wanted(k) and not active then
                busy = true
                SetT(i, true)
                C_Timer.After(0.5, function() busy = false end)
            end
        end
        -- Classic rule: only one search at a time. Say so once.
        if not warned and Wanted("herbalism") and Wanted("mining") then
            local h, ha = Find("herbalism")
            local m, ma = Find("mining")
            if h and m and not (ha and ma) then
                warned = true
                local msg = (ns.L and ns.L.TRACK_ONE) or "The game shows only one search on the minimap at a time."
                DEFAULT_CHAT_FRAME:AddMessage("|cff8fbf5aFieldkit:|r " .. msg)
            end
        end
    end

    -- the player changed the tracking menu himself: take it over as the setting
    local function Sync()
        -- dying switches the search off: that is not the player's choice (6 Dec 2026)
        if busy or not ready or UnitIsDeadOrGhost("player") then return end
        for _, k in ipairs(KEYS) do
            local on = ns.Track.IsOn(k)
            if on ~= nil then Remember(k, on) end
        end
        if ns.SettingsRefresh then ns.SettingsRefresh() end
    end

    local tev = CreateFrame("Frame")
    tev:RegisterEvent("PLAYER_ENTERING_WORLD")
    tev:RegisterEvent("SKILL_LINES_CHANGED")
    tev:RegisterEvent("MINIMAP_UPDATE_TRACKING")
    tev:RegisterEvent("PLAYER_ALIVE")
    tev:RegisterEvent("PLAYER_UNGHOST")
    local known = {}
    tev:SetScript("OnEvent", function(_, event, login, reload)
        if event == "MINIMAP_UPDATE_TRACKING" then Sync(); return end
        if event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
            -- back to life: switch the search on again (PLAYER_ALIVE also comes on
            -- release as a ghost, so check that we really live)
            C_Timer.After(2, function()
                if not UnitIsDeadOrGhost("player") then ns.Track.Apply() end
            end)
            return
        end
        if event == "SKILL_LINES_CHANGED" then
            -- only when a gathering profession is new, not on every skill point
            local C = ns.Core and ns.Core.Char and ns.Core.Char()
            local new = false
            for _, k in ipairs({ "herbalism", "mining" }) do
                local has = C and C.profs and C.profs[k] ~= nil
                if has and not known[k] then new = true end
                known[k] = has
            end
            if not new then return end
        elseif not (login or reload) then
            return
        end
        C_Timer.After(3, function() ns.Track.Apply() end)
    end)
end
