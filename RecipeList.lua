-- Fieldkit [Forever] - own recipe list over the profession window (11 Dec 2026, Andreas)
-- A window that lies exactly over the left half of Blizzard's profession window (search,
-- filter and recipe list) and shows every recipe of the open profession: the learned ones in
-- the skill-up colours, the ones not learned yet in the quality colour of what they make.
-- A click on a learned recipe shows it on Blizzard's recipe page on the right, a click on a
-- recipe not learned yet opens its materials and where to get it, right in the list.
-- Search by name and skill, filter by source and more, four views.
-- License: GPL-3.0-or-later

local ADDON, ns = ...
local D = ns.Data

local RL = {}
ns.RecipeList = RL

local RDP = ns.RecipeData and ns.RecipeData.profs or {}
local RDN = ns.RecipeData and ns.RecipeData.npcs or {}
local TD = ns.TrainerData

local ROW_H = 20
local GOLD, GREY, WHITE = "|cffffd100", "|cff9d9d9d", "|cffffffff"
-- heading over the lines Fieldkit adds to a game tooltip
local FK_HEAD = "|cff8fbf5aFieldkit|r"

local function FK() return ns.FK end
-- German until the proper locale files come (Andreas, 11 Dec 2026)
local DE = GetLocale() == "deDE"
local function TX(en, de) return DE and de or en end

------------------------------------------------------------
-- Settings: filters and view are kept (account), search and skill range are not
------------------------------------------------------------
local DEFAULTS = {
    known = true, unknown = true,
    srcT = true, srcV = true, srcQ = true, srcL = true,
    faction = true, skillup = false, craftable = false, new = false, upgrade = false,
    view = "group", starsFirst = false,
}
local function Settings()
    FieldkitDB = FieldkitDB or {}
    FieldkitDB.settings = FieldkitDB.settings or {}
    local s = FieldkitDB.settings
    if s.recipeList == nil then s.recipeList = true end
    return s
end
local function S()
    local s = Settings()
    s.rl = s.rl or {}
    for k, v in pairs(DEFAULTS) do if s.rl[k] == nil then s.rl[k] = v end end
    return s.rl
end
local function Collapsed()
    local c = FK() and FK().Char()
    if not c then return {} end
    c.rlCollapsed = c.rlCollapsed or {}
    return c.rlCollapsed
end

------------------------------------------------------------
-- Category names: the data has them in English. Learned recipes give Blizzard's own name,
-- which is remembered for the English one; otherwise this table (German), else English.
------------------------------------------------------------
local CAT_DE = {
    ["Agility Food"] = "Beweglichkeitsessen", ["Ammo Pouches"] = "Munitionsbeutel", ["Ammunition"] = "Munition",
    ["Amulet Enchants"] = "Amulettverzauberungen", ["Armor Food"] = "Rüstungsessen", ["Armor Kits"] = "Rüstungssets",
    ["Attack Power Food"] = "Angriffskraftessen", ["Bags"] = "Taschen", ["Bandages"] = "Verbände", ["Belts"] = "Gürtel",
    ["Boots Enchants"] = "Stiefelverzauberungen", ["Bracer Enchants"] = "Armschienenverzauberungen", ["Bracers"] = "Armschienen",
    ["Camping"] = "Lager aufschlagen", ["Chest Enchants"] = "Brustverzauberungen", ["Cloak Enchants"] = "Umhangverzauberungen",
    ["Cloaks"] = "Umhänge", ["Cloth Headgear"] = "Stoffkopfbedeckungen", ["Combat Prowess Food"] = "Kampfkraftessen",
    ["Consumable Devices"] = "Verbrauchbare Geräte", ["Curatives"] = "Heilmittel", ["Curios"] = "Kuriositäten",
    ["Daggers"] = "Dolche", ["Delightful Drinks"] = "Köstliche Getränke", ["Devices"] = "Geräte", ["Draughts"] = "Tränke",
    ["Dressed for the Occasion"] = "Passend gekleidet", ["Elixirs"] = "Elixiere", ["Everyday Meals"] = "Alltagsgerichte",
    ["Explosives"] = "Sprengstoffe", ["Fireworks"] = "Feuerwerk", ["Fisherman's Delights"] = "Anglerfreuden",
    ["Fist Weapons"] = "Faustwaffen", ["Flasks"] = "Fläschchen", ["Gadgets"] = "Apparate", ["Glove Enchants"] = "Handschuhverzauberungen",
    ["Gloves"] = "Handschuhe", ["Greater Transmutations"] = "Große Transmutationen", ["Healing Potions"] = "Heiltränke",
    ["Hoods"] = "Kapuzen", ["Inert Enchanting Rods"] = "Träge Verzauberungsruten", ["Intellect Food"] = "Intelligenzessen",
    ["Leather Belts"] = "Ledergürtel", ["Leather Boots"] = "Lederstiefel", ["Leather Bracers"] = "Lederarmschienen",
    ["Leather Chestguards"] = "Lederbrustharnische", ["Leather Gauntlets"] = "Lederhandschuhe", ["Leather Headgear"] = "Lederkopfbedeckungen",
    ["Leather Helmets"] = "Lederhelme", ["Leather Legguards"] = "Lederbeinschützer", ["Leather Pauldrons"] = "Lederschulterstücke",
    ["Leggings"] = "Gamaschen", ["Lesser Transmutations"] = "Kleine Transmutationen", ["Mail Belts"] = "Kettengürtel",
    ["Mail Boots"] = "Kettenstiefel", ["Mail Bracers"] = "Kettenarmschienen", ["Mail Chestguards"] = "Kettenbrustharnische",
    ["Mail Gauntlets"] = "Kettenhandschuhe", ["Mail Headgear"] = "Kettenkopfbedeckungen", ["Mail Helmets"] = "Kettenhelme",
    ["Mail Legguards"] = "Kettenbeinschützer", ["Mail Pauldrons"] = "Kettenschulterstücke", ["Miscellaneous"] = "Verschiedenes",
    ["Miscellaneous Cuisines"] = "Verschiedene Küche", ["Off-Hand Enchants"] = "Schildhandverzauberungen", ["Off-Hands"] = "Schildhand",
    ["One-Handed Axes"] = "Einhandäxte", ["One-Handed Maces"] = "Einhandstreitkolben", ["One-Handed Swords"] = "Einhandschwerter",
    ["Parts"] = "Teile", ["Pets and Guardians"] = "Haustiere und Wächter", ["Plate Belts"] = "Plattengürtel",
    ["Plate Boots"] = "Plattenstiefel", ["Plate Bracers"] = "Plattenarmschienen", ["Plate Chestguards"] = "Plattenbrustharnische",
    ["Plate Gauntlets"] = "Plattenhandschuhe", ["Plate Headgear"] = "Plattenkopfbedeckungen", ["Plate Helmets"] = "Plattenhelme",
    ["Plate Legguards"] = "Plattenbeinschützer", ["Plate Pauldrons"] = "Plattenschulterstücke", ["Polearms"] = "Stangenwaffen",
    ["Potions"] = "Tränke", ["Quivers"] = "Köcher", ["Ranged Weapons"] = "Fernkampfwaffen", ["Reagents"] = "Reagenzien",
    ["Recovery Potions"] = "Erholungstränke", ["Relics"] = "Relikte", ["Robes and Vests"] = "Roben und Westen",
    ["Runed Enchanting Rods"] = "Runenverzierte Verzauberungsruten", ["Scopes"] = "Zielfernrohre", ["Shield Enchants"] = "Schildverzauberungen",
    ["Shields"] = "Schilde", ["Shirts"] = "Hemden", ["Shoes"] = "Schuhe", ["Smelted Bars"] = "Geschmolzene Barren",
    ["Soothing Drinks"] = "Wohltuende Getränke", ["Spaulders"] = "Schultern", ["Specialty Bags"] = "Spezialtaschen",
    ["Spell Damage Food"] = "Zauberschadenessen", ["Stamina Food"] = "Ausdaueressen", ["Staves"] = "Stäbe",
    ["Strength Food"] = "Stärkeessen", ["Thrown"] = "Wurfwaffen", ["Two-Handed Axes"] = "Zweihandäxte",
    ["Two-Handed Maces"] = "Zweihandstreitkolben", ["Two-Handed Swords"] = "Zweihandschwerter",
    ["Two-Handed Weapon Enchants"] = "Zweihandwaffenverzauberungen", ["Wands"] = "Zauberstäbe", ["Weapon Enchants"] = "Waffenverzauberungen",
    ["Weapon Oils"] = "Waffenöle", ["Weapon Stones"] = "Waffensteine", ["Winter Veil Treats"] = "Winterhauchleckereien",
    ["Wizard Oils"] = "Zauberöle", ["SEASON OF DISCOVERY"] = "Saison der Entdeckungen", ["Zephras Isle"] = "Zephras-Insel",
}
local catSeen = {} -- English category -> Blizzard's name, learned from known recipes

local function CatName(en)
    if not en or en == "" then return TX("Other", "Sonstiges") end
    return catSeen[en] or (DE and CAT_DE[en]) or en
end

------------------------------------------------------------
-- Data helpers
------------------------------------------------------------
local trainerIdx = {}
local function TrainerRec(key, spell)
    if not trainerIdx[key] then
        local t = {}
        local p = TD and TD.profs and TD.profs[key]
        for _, r in ipairs(p and p.recipes or {}) do t[r[1]] = r end
        trainerIdx[key] = t
    end
    return trainerIdx[key][spell]
end

-- which ways lead to the recipe: T trainer, V vendor, Q quest, L loot (drop or chest)
local function Ways(key, spell, e)
    local s, w = {}, (e and e[14]) or ""
    if w:find("T", 1, true) or w:find("A", 1, true) or TrainerRec(key, spell) then s.T = true end
    if w:find("V", 1, true) then s.V = true end
    if w:find("Q", 1, true) then s.Q = true end
    if w:find("D", 1, true) or (e and e[18]) then s.L = true end
    return s
end

-- can my faction get it at all?
local function ForMe(key, spell, e, fac)
    if not e then return true end
    local w = e[14] or ""
    if w == "" or w:find("A", 1, true) or w:find("D", 1, true) then return true end
    local tr = TrainerRec(key, spell)
    if tr then
        local l = (fac == "H") and tr[8] or tr[7]
        if l and #l > 0 then return true end
    elseif w:find("T", 1, true) then
        return true
    end
    local v = e[15]
    if v then
        for i = 1, #v, 4 do
            local n = RDN[v[i]]
            if not n or n[5] == fac or n[5] == "B" then return true end
        end
    end
    local q = e[19]
    if q then
        for i = 1, #q, 3 do
            local sd = q[i + 2]
            if sd == nil or sd == "" or sd == fac or sd == "B" then return true end
        end
    end
    return false
end

-- the map you stand on and the zones above it (a city district counts for the city)
local function HereMaps()
    local set = {}
    local m = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local guard = 0
    while m and m > 0 and guard < 6 do
        set[m] = true
        local info = C_Map.GetMapInfo(m)
        if not info or (info.mapType and info.mapType < 3) then break end
        m = info.parentMapID
        guard = guard + 1
    end
    return set, C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
end

-- learnable or buyable in this zone (trainer or vendor of my faction)
local function InRegion(key, spell, e, fac, maps)
    local tr = TrainerRec(key, spell)
    if tr and TD.trainers then
        for _, id in ipairs(((fac == "H") and tr[8] or tr[7]) or {}) do
            local t = TD.trainers[math.abs(id)]
            if t and maps[t[2]] then return true end
        end
    end
    local v = e and e[15]
    if v then
        for i = 1, #v, 4 do
            local n = RDN[v[i]]
            if n and maps[n[2]] and (n[5] == fac or n[5] == "B") then return true end
        end
    end
    return false
end

local function Craftable(e)
    local m = e and e[11]
    if not m or #m == 0 then return 0 end
    local n = math.huge
    for i = 1, #m, 2 do
        local need = m[i + 1] or 1
        n = math.min(n, math.floor(FK().BagCount(m[i]) / need))
    end
    return n == math.huge and 0 or n
end

local function Quality(id)
    if not id or id <= 0 then return nil end
    local q = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
    if q == nil and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return q
end
local function QualityHex(q)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    return (c and c.hex) or WHITE
end

local MODERN_DIFF = { [0] = "optimal", [1] = "medium", [2] = "easy", [3] = "trivial" }

------------------------------------------------------------
-- Collect every recipe of a profession (cached until something changes)
------------------------------------------------------------
local cache = { key = nil, list = nil }
function RL.Invalidate() cache.list = nil end

local function Collect(key)
    if cache.key == key and cache.list then return cache.list end
    local list, byId = {}, {}
    local rank = FK().Rank(key)
    local T = C_TradeSkillUI
    local data = RDP[key] or {}

    local function BlizzInfo(id)
        if not (T and T.GetRecipeInfo) then return nil end
        local ok, info = pcall(T.GetRecipeInfo, id)
        return ok and type(info) == "table" and info or nil
    end
    local function BlizzCat(info)
        if not (info and info.categoryID and T.GetCategoryInfo) then return nil end
        local ok, c = pcall(T.GetCategoryInfo, info.categoryID)
        return ok and type(c) == "table" and c.name or nil
    end

    -- rating from the old "Useful" tab: makes me stronger, best food and potions (11 Dec 2026)
    local rmap = {}
    local okR, rated = pcall(FK().RatedList, key)
    for _, rx in ipairs(okR and rated or {}) do
        if rx.r and rx.r.recipeID then rmap[rx.r.recipeID] = rx end
    end

    local function AddKnown(id, e, r)
        if byId[id] then return end
        r = r or (rmap[id] and rmap[id].r)
        local info = BlizzInfo(id)
        local kind = info and info.relativeDifficulty and MODERN_DIFF[info.relativeDifficulty]
        kind = kind or (e and FK().KindFor(e, rank)) or (r and r.kind) or "easy"
        local cat = BlizzCat(info)
        if cat and e and e[23] and e[23] ~= "" then catSeen[e[23]] = cat end
        local x = {
            spell = id, e = e, known = true, kind = kind,
            name = (info and info.name) or (r and r.name) or FK().SpellName(id) or (e and e[1]) or ("#" .. id),
            skill = e and e[9], catEn = e and e[23], cat = cat,
            craft = e and Craftable(e) or (r and ns.Core and ns.Core.Craftable(r)) or 0,
            rate = rmap[id] and rmap[id].rate, rec = r,
        }
        byId[id] = x
        list[#list + 1] = x
    end

    -- learned: what the game told Fieldkit, then everything in the data the character knows
    for _, r in ipairs(FK().KnownList(key)) do
        if r.recipeID then AddKnown(r.recipeID, data[r.recipeID], r) end
    end
    for id, e in pairs(data) do
        if not byId[id] and FK().Known(key, id) then AddKnown(id, e, nil) end
    end
    -- not learned yet
    for id, e in pairs(data) do
        if not byId[id] then
            local x = {
                spell = id, e = e, known = false,
                name = FK().SpellName(id) or e[1] or ("#" .. id),
                skill = e[9], catEn = e[23], q = Quality(e[2]), craft = 0,
            }
            byId[id] = x
            list[#list + 1] = x
        end
    end
    for _, x in ipairs(list) do
        x.cat = x.cat or CatName(x.catEn)
        -- materials as { id, need } (data first, else what the game told Fieldkit)
        x.mats = {}
        local m = x.e and x.e[11]
        if m and #m > 0 then
            for i = 1, #m, 2 do x.mats[#x.mats + 1] = { m[i], m[i + 1] } end
        elseif x.rec and x.rec.reagents then
            for _, rg in ipairs(x.rec.reagents) do
                if rg.ids and rg.ids[1] then x.mats[#x.mats + 1] = { rg.ids[1], rg.need } end
            end
        end
        -- 11 Dec 2026: the skill a trainer really showed beats ForeverDB's value
        local seen = FK().SeenSkill and FK().SeenSkill(x.spell)
        if seen and (not x.skill or seen < x.skill) then x.skill = seen end
        -- learned, but the data says a higher skill: it was at most your skill
        if x.known and x.skill and x.skill > rank then x.skill, x.est = rank, true end
    end
    cache.key, cache.list = key, list
    return list
end

------------------------------------------------------------
-- The window
------------------------------------------------------------
local f = CreateFrame("Frame", "FieldkitRecipeList", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
f:Hide()
f:EnableMouse(true)
f:EnableMouseWheel(true)
local bg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
bg:SetAllPoints()
bg:SetColorTexture(0.075, 0.065, 0.055, 1)
local bgTop = f:CreateTexture(nil, "BACKGROUND", nil, -7)
bgTop:SetPoint("TOPLEFT"); bgTop:SetPoint("TOPRIGHT"); bgTop:SetHeight(64)
bgTop:SetColorTexture(0, 0, 0, 0.35)
local edge = f:CreateTexture(nil, "BORDER")
edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetWidth(1)
edge:SetColorTexture(1, 0.82, 0, 0.25)

local function Tip(w, head, text)
    w:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(head, 1, 1, 1)
        if text then GameTooltip:AddLine(text, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    w:HookScript("OnLeave", GameTooltip_Hide)
end

-- row 1: search and filter
local search = CreateFrame("EditBox", "FieldkitRecipeListSearch", f, "SearchBoxTemplate")
search:SetPoint("TOPLEFT", 12, -6)
search:SetPoint("RIGHT", f, "RIGHT", -96, 0)
search:SetHeight(22)
search:SetAutoFocus(false)
if search.Instructions then search.Instructions:SetText(TX("Search", "Suchen")) end

local fbtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
fbtn:SetSize(80, 22)
fbtn:SetPoint("TOPRIGHT", -10, -6)
fbtn:SetText("Filter")

-- row 2: skill from / to, view
local skLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
skLabel:SetPoint("TOPLEFT", 14, -38)
skLabel:SetText(TX("Skill", "Skill"))
local function NumBox(anchor, x)
    local b = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    b:SetSize(34, 18)
    b:SetPoint("LEFT", anchor, "RIGHT", x, 0)
    b:SetAutoFocus(false)
    b:SetNumeric(true)
    b:SetMaxLetters(3)
    b:SetJustifyH("CENTER")
    b:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    b:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return b
end
local minBox = NumBox(skLabel, 10)
local dash = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
dash:SetPoint("LEFT", minBox, "RIGHT", 4, 0)
dash:SetText(TX("to", "bis"))
local maxBox = NumBox(dash, 8)
Tip(minBox, TX("Skill from", "Skill von"), TX("Only recipes learned from this skill on (1 to 300).", "Nur Rezepte, die ab diesem Skill lernbar sind (1 bis 300)."))
Tip(maxBox, TX("Skill to", "Skill bis"), TX("Only recipes learned up to this skill.", "Nur Rezepte, die bis zu diesem Skill lernbar sind."))

local vbtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
vbtn:SetSize(80, 22)
vbtn:SetPoint("TOPRIGHT", -10, -34)
vbtn:SetText(TX("Sort", "Sortieren"))


local topLine = f:CreateTexture(nil, "ARTWORK")
topLine:SetPoint("TOPLEFT", 10, -62); topLine:SetPoint("TOPRIGHT", -10, -62); topLine:SetHeight(1)
topLine:SetColorTexture(1, 0.82, 0, 0.35)

-- the list: a fixed set of rows that show a window of the display list
local body = CreateFrame("Frame", nil, f)
body:SetPoint("TOPLEFT", 8, -68)
body:SetPoint("BOTTOMRIGHT", -18, 8)

local slider = CreateFrame("Slider", nil, f)
slider:SetOrientation("VERTICAL")
slider:SetPoint("TOPLEFT", body, "TOPRIGHT", 4, 0)
slider:SetPoint("BOTTOMLEFT", body, "BOTTOMRIGHT", 4, 0)
slider:SetWidth(8)
local track = slider:CreateTexture(nil, "BACKGROUND")
track:SetAllPoints(); track:SetColorTexture(0, 0, 0, 0.5)
slider:SetThumbTexture("Interface\\Buttons\\WHITE8x8")
slider:GetThumbTexture():SetSize(8, 40)
slider:GetThumbTexture():SetVertexColor(1, 0.82, 0, 0.6)
slider:SetMinMaxValues(0, 0)
slider:SetValueStep(1)
slider:SetObeyStepOnDrag(true)

local empty = body:CreateFontString(nil, "OVERLAY", "GameFontDisable")
empty:SetPoint("TOPLEFT", 10, -12); empty:SetPoint("TOPRIGHT", -10, -12)
empty:SetJustifyH("LEFT")

------------------------------------------------------------
-- State
------------------------------------------------------------
local curKey
local needle, skMin, skMax
local shown, rows = {}, {}
local open = {}       -- spell -> expanded (recipes not learned yet)
local offset = 0
local selected        -- spell shown on Blizzard's recipe page
local jumpTo          -- spell to scroll into view after the next layout

-- 13 Dec 2026: after a jump from a material ("dein Rezept >") back to where you were.
-- The button sits on the recipe page under the icon of the recipe you jumped to (Andreas),
-- made when first needed; ShowBack(true) shows it only while that recipe is on the page.
local backBtn
local back            -- state before the jump (set in the row click)
local function ShowBack(on)
    if on and not backBtn then
        local PF = _G.ProfessionsFrame
        local form = PF and PF.CraftingPage and PF.CraftingPage.SchematicForm
        if not form then return end
        backBtn = CreateFrame("Button", nil, form, "UIPanelButtonTemplate")
        backBtn:SetSize(84, 22)
        local icon = form.OutputIcon
        if icon then
            backBtn:SetPoint("TOP", icon, "BOTTOM", 0, -8)
        else
            backBtn:SetPoint("TOPLEFT", form, "TOPLEFT", 26, -120)
        end
        backBtn:SetFrameLevel(form:GetFrameLevel() + 20)
        backBtn:SetText(TX("< Back", "< Zurück"))
        Tip(backBtn, TX("Back", "Zurück"), TX("Back to the recipe you came from.", "Zurück zum Rezept, von dem du gekommen bist."))
        backBtn:SetScript("OnClick", function() if f.GoBack then f.GoBack() end end)
    end
    if backBtn then backBtn:SetShown(on and back ~= nil and back.target == selected or false) end
end
local Fill, Layout
local BarLayout, BarFill -- the icon bar (further down)

------------------------------------------------------------
-- Filters and views
------------------------------------------------------------
local function Passes(x, s, rank, fac)
    if x.known and not s.known then return false end
    if not x.known and not s.unknown then return false end
    local e = x.e
    if e then
        local w = Ways(curKey, x.spell, e)
        if next(w) and not ((w.T and s.srcT) or (w.V and s.srcV) or (w.Q and s.srcQ) or (w.L and s.srcL)) then return false end
    end
    if s.faction and not x.known and not ForMe(curKey, x.spell, e, fac) then return false end
    if s.skillup then
        if x.known then
            if x.kind == "trivial" then return false end
        elseif e and e[8] and rank >= e[8] then
            return false
        end
    end
    if s.craftable and (not x.known or (x.craft or 0) <= 0) then return false end
    if s.new and not (e and e[22]) then return false end
    if s.upgrade and not (x.rate and x.rate.state == "up") then return false end
    if needle and not x.name:lower():find(needle, 1, true) then
        -- also by material: "Mittleres Leder" shows every recipe that needs it
        local hit = false
        for _, mm in ipairs(x.mats or {}) do
            local n = FK().ItemName(mm[1])
            if n and n:lower():find(needle, 1, true) then hit = true; break end
        end
        if not hit then return false end
    end
    if skMin and (x.skill or 0) < skMin then return false end
    if skMax and (x.skill or 0) > skMax then return false end
    return true
end

local function BySkill(a, b)
    local sa, sb = a.skill or 0, b.skill or 0
    if sa ~= sb then return sa < sb end
    return a.name < b.name
end

local function Head(id, text, n)
    local col = Collapsed()[curKey .. ":" .. id]
    shown[#shown + 1] = { kind = "head", id = id, text = text, n = n, collapsed = col }
    return col
end

local products -- item id -> { key, r }: what this character makes (set in Layout)
local function AddRecipe(x)
    shown[#shown + 1] = { kind = "recipe", x = x }
    if not open[x.spell] then return end
    local e = x.e
    local Source = ns.Gather and ns.Gather.Source
    for _, mm in ipairs(x.mats or {}) do
        local id, need = mm[1], mm[2]
        local mine = products and products[id]
        local learn = not mine and ns.LearnableFor and ns.LearnableFor(id)
        local kind = Source and Source(id) or "ah"
        local hint
        if mine then hint = "|cff80c0ff" .. TX("your recipe", "dein Rezept") .. " >|r"
        elseif learn then hint = "|cffc080ff" .. TX("recipe to learn", "Rezept zum Lernen") .. " >|r"
        elseif kind == "gather" then hint = "|cff40ff40" .. TX("own", "selbst") .. "|r"
        elseif kind == "vendor" then hint = "|cffffd100" .. TX("vendor", "Händler") .. "|r"
        else hint = "|cffff8040AH|r" end
        shown[#shown + 1] = { kind = "mat", id = id, have = FK().BagCount(id), need = need, hint = hint, mine = mine, learn = learn,
            vend = kind == "vendor" and ns.Vendors ~= nil }
    end
    if x.known then return end
    if e and e[9] then
        shown[#shown + 1] = { kind = "info", text = GREY .. TX("Learn at skill ", "Lernbar ab Skill ") .. "|r" .. GOLD .. e[9] .. "|r" }
    end
    local ok, chips = pcall(FK().Chips, curKey, x.spell, e)
    if ok and chips then
        for k, c in ipairs(chips) do
            if k > 4 then break end
            shown[#shown + 1] = { kind = "chip", chip = c, x = x }
        end
    end
end

Layout = function()
    wipe(shown)
    if not curKey then return end
    local s = S()
    local rank = FK().Rank(curKey)
    local fac = FK().Faction()
    local list = {}
    local maps, here
    if s.view == "region" then maps, here = HereMaps() end
    products = FK().MyProducts()
    BarLayout()
    local tracked = FK().TrackedSet()
    for _, x in ipairs(Collect(curKey)) do
        -- on the gathering list: Blizzard's "Track recipe" or pinned (shift + right-click)
        x.tracked = tracked[x.spell] or false
        x.pinned = x.known and FK().IsPinned(curKey, x.name) or false
        if Passes(x, s, rank, fac) then
            if s.view ~= "region" or (not x.known and InRegion(curKey, x.spell, x.e, fac, maps)) then
                list[#list + 1] = x
            end
        end
    end
    if s.starsFirst then
        table.sort(list, function(a, b)
            local la, lb = (a.tracked or a.pinned) and true or false, (b.tracked or b.pinned) and true or false
            if la ~= lb then return la end
            return BySkill(a, b)
        end)
    else
        table.sort(list, BySkill)
    end

    if s.view == "skill" then
        for _, x in ipairs(list) do AddRecipe(x) end
    elseif s.view == "known" then
        local k, u = {}, {}
        for _, x in ipairs(list) do if x.known then k[#k + 1] = x else u[#u + 1] = x end end
        if #k > 0 and not Head("known", TX("Learned", "Bekannt"), #k) then for _, x in ipairs(k) do AddRecipe(x) end end
        if #u > 0 and not Head("unknown", TX("Not learned", "Unbekannt"), #u) then for _, x in ipairs(u) do AddRecipe(x) end end
    elseif s.view == "region" then
        local zone = here and FK().ZoneName(here) or "?"
        if #list > 0 and not Head("region", zone, #list) then for _, x in ipairs(list) do AddRecipe(x) end end
    else
        local groups, order = {}, {}
        for _, x in ipairs(list) do
            local g = groups[x.cat]
            if not g then g = { name = x.cat, list = {}, min = x.skill or 0 }; groups[x.cat] = g; order[#order + 1] = g end
            g.list[#g.list + 1] = x
            g.min = math.min(g.min, x.skill or 0)
        end
        table.sort(order, function(a, b)
            if a.min ~= b.min then return a.min < b.min end
            return a.name < b.name
        end)
        for _, g in ipairs(order) do
            if not Head("cat:" .. g.name, g.name, #g.list) then
                for _, x in ipairs(g.list) do AddRecipe(x) end
            end
        end
    end

    if jumpTo then
        for i, d in ipairs(shown) do
            if d.kind == "recipe" and d.x.spell == jumpTo then offset = math.max(0, i - 3); break end
        end
        jumpTo = nil
    end
    if #shown == 0 then
        if s.view == "region" then
            empty:SetText(TX("No new recipes from a trainer or vendor in this zone.", "In dieser Zone gibt es keine neuen Rezepte beim Lehrer oder Händler."))
        else
            empty:SetText(TX("No recipe matches the search and filters.", "Kein Rezept passt zu Suche und Filter."))
        end
        empty:Show()
    else
        empty:Hide()
    end
end

------------------------------------------------------------
-- Rows
------------------------------------------------------------
local KIND_HEX = {}
for k, v in pairs(D.DIFF_COLOR or {}) do KIND_HEX[k] = "|cff" .. v end
local CHIP_COLOR = { T = { 1, 0.82, 0 }, V = { 0.25, 0.75, 1 }, D = { 1, 0.5, 0.25 }, Q = { 0.75, 0.5, 1 }, O = { 0.75, 0.63, 0.38 } }

local function NumRows() return math.max(1, math.floor((body:GetHeight() or 0) / ROW_H)) end

local function WayNames(w)
    local t = {}
    if w.T then t[#t + 1] = TX("Trainer", "Lehrer") end
    if w.V then t[#t + 1] = TX("Vendor", "Händler") end
    if w.Q then t[#t + 1] = TX("Quest", "Quest") end
    if w.L then t[#t + 1] = TX("Loot", "Loot") end
    return table.concat(t, ", ")
end

local function RecipeTooltip(row, x)
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    local e = x.e
    local ok = false
    if e and e[2] and e[2] > 0 then ok = pcall(GameTooltip.SetItemByID, GameTooltip, e[2]) end
    if not ok then pcall(GameTooltip.SetSpellByID, GameTooltip, x.spell) end
    -- 11 Dec 2026 (Andreas): what Fieldkit adds starts with "Fieldkit"
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(FK_HEAD)
    if e and e[5] and e[6] and e[7] and e[8] then
        GameTooltip:AddDoubleLine(TX("Skill", "Skill"),
            "|cffff8040" .. e[5] .. "|r  |cffffff00" .. e[6] .. "|r  |cff40bf40" .. e[7] .. "|r  |cff808080" .. e[8] .. "|r", 1, 0.82, 0)
    end
    if x.known then
        -- what the old "Useful" tab said: stronger or not, stat by stat, best food and potions
        for _, l in ipairs(x.rate and x.rate.lines or {}) do
            if l.left then
                GameTooltip:AddDoubleLine(l.left, l.right or "", 1, 0.82, 0, 1, 1, 1)
            else
                GameTooltip:AddLine(l[1], l[2], l[3], l[4], true)
            end
        end
        if (x.craft or 0) > 0 then
            GameTooltip:AddLine(TX("You can make %d from your bags.", "Aus deinen Taschen kannst du %d herstellen."):format(x.craft), 0.85, 0.85, 0.85, true)
        end
        local L = ns.L or {}
        if x.tracked or x.pinned then
            GameTooltip:AddLine(TX("On the gathering list.", "Auf der Sammelliste."), 0.25, 1, 0.25, true)
        end
        GameTooltip:AddLine(TX("Click: show it on the right, open its materials.", "Klick: rechts anzeigen und Materialien aufklappen."), 0.5, 0.75, 1, true)
        if L.PIN_HINT then GameTooltip:AddLine(L.PIN_HINT, 0.5, 0.75, 1, true) end
    else
        if e and e[9] then GameTooltip:AddDoubleLine(TX("Learn at skill", "Lernbar ab Skill"), tostring(e[9]), 1, 0.82, 0, 1, 1, 1) end
        local w = e and WayNames(Ways(curKey, x.spell, e)) or ""
        if w ~= "" then GameTooltip:AddDoubleLine(TX("Source", "Herkunft"), w, 1, 0.82, 0, 1, 1, 1) end
        -- tradeable or not, and the quest to finish first (19 Dec 2026)
        local L = ns.L or {}
        if e and e[13] == 1 and L.SRC_BIND_BOP then GameTooltip:AddLine(L.SRC_BIND_BOP, 1, 0.5, 0.25, true)
        elseif e and (e[13] == 2 or e[13] == 0) and L.SRC_BIND_BOE then GameTooltip:AddLine(L.SRC_BIND_BOE, 0.5, 0.75, 1, true) end
        if e and e[24] and L.SRC_NEEDQUEST then
            GameTooltip:AddLine(L.SRC_NEEDQUEST:format(ns.QuestTitle(e[24][1], e[24][2])), 1, 0.5, 0.25, true)
        end
        -- another of my characters already knows it (11 Dec 2026)
        local who = ns.Chars and ns.Chars.WhoKnows(x.spell)
        if who then GameTooltip:AddDoubleLine(TX("Known by", "Kennt"), who, 1, 0.82, 0, 0.25, 1, 0.25) end
        GameTooltip:AddLine(TX("Click: materials and where to get it.", "Klick: Materialien und Herkunft aufklappen."), 0.5, 0.75, 1, true)
    end
    -- wearable from which level, and which of my characters gains from it (11 Dec 2026)
    local gl = ns.Chars and e and e[2] and e[2] > 0 and ns.Chars.GearLines(e[2])
    for _, l in ipairs(gl or {}) do if l.left then GameTooltip:AddDoubleLine(l.left, l.right, l[1], l[2], l[3], l[1], l[2], l[3]) else GameTooltip:AddLine(l[1], l[2], l[3], l[4], l[5]) end end
    if e and e[22] then GameTooltip:AddLine(TX("New in Forever", "Neu in Forever"), 0.56, 0.75, 0.35) end
    GameTooltip:AddLine(TX("Shift + click: link in the chat.", "Umschalt + Klick: Link in den Chat."), 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function ChatLink(x)
    local link
    if C_Spell and C_Spell.GetSpellLink then link = C_Spell.GetSpellLink(x.spell) end
    if not link and GetSpellLink then link = GetSpellLink(x.spell) end
    if not link and x.e and x.e[2] and x.e[2] > 0 then
        local _, il = ((C_Item and C_Item.GetItemInfo) or GetItemInfo)(x.e[2])
        link = il
    end
    if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
end

local function RowEnter(self)
    local d = self.d
    if not d then return end
    if d.kind == "recipe" then
        RecipeTooltip(self, d.x)
    elseif d.kind == "mat" then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetItemByID, GameTooltip, d.id)
        if d.mine then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(FK_HEAD)
            GameTooltip:AddLine(TX("Click: jump to your recipe %s.", "Klick: springt zu deinem Rezept %s."):format(d.mine.r.name or "?"), 0.5, 0.75, 1, true)
        elseif d.learn then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(FK_HEAD)
            GameTooltip:AddLine(TX("Click: show where you learn the recipe for it.", "Klick: zeigt, wo du das Rezept dafür lernst."), 0.5, 0.75, 1, true)
        end
        local p, src = FK().Price(d.id)
        if p then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(FK_HEAD)
            GameTooltip:AddDoubleLine(TX("Price each", "Preis pro Stück") .. (src == "vendor" and TX(" (vendor)", " (Händler)") or " (AH)"),
                FK().Coins(p), 1, 0.82, 0, 1, 1, 1)
            local w = src == "ah" and ns.Prices and ns.Prices.When and ns.Prices.When(d.id)
            if w then GameTooltip:AddLine(TX("Price: ", "Preis: ") .. w, 0.6, 0.6, 0.6) end
        end
        GameTooltip:Show()
    elseif d.kind == "chip" then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        for i, l in ipairs(d.chip.lines or {}) do
            if i == 1 then GameTooltip:SetText(l[1], l[2], l[3], l[4]) else GameTooltip:AddLine(l[1], l[2], l[3], l[4], true) end
        end
        GameTooltip:AddLine(TX("Click: open the list.", "Klick: Liste öffnen."), 0.5, 0.75, 1, true)
        if d.chip.way then GameTooltip:AddLine(TX("Right-click: Arrow to the nearest one.", "Rechtsklick: Richtungspfeil zum nächsten."), 0.5, 0.75, 1, true) end
        GameTooltip:Show()
    elseif d.kind == "head" then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(d.text, 1, 0.82, 0)
        GameTooltip:AddLine(d.collapsed and TX("Click: open", "Klick: aufklappen") or TX("Click: close", "Klick: zuklappen"), 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end
end

local function RowClick(self, button)
    local d = self.d
    if not d then return end
    if d.kind == "head" then
        local c, k = Collapsed(), curKey .. ":" .. d.id
        c[k] = (not c[k]) or nil
        Layout(); Fill()
    elseif d.kind == "recipe" then
        local x = d.x
        -- shift + right-click: pin on the gathering list or take it off (as in the old "Useful" tab)
        if button == "RightButton" then
            if IsShiftKeyDown() and x.known and ns.Gather then
                ns.Gather.TogglePin(curKey, x.name)
                C_Timer.After(0.25, function() if f:IsVisible() then Layout(); Fill() end end)
            elseif x.known then
                RL.RowMenu(x)
            end
            return
        end
        if IsModifiedClick and IsModifiedClick("CHATLINK") then ChatLink(x); return end
        if x.known then
            selected = x.spell
            if not InCombatLockdown() then FK().OpenRecipe(x.spell, x.name) end
        end
        open[x.spell] = (not open[x.spell]) or nil
        Layout(); Fill()
    elseif d.kind == "mat" then
        if IsModifiedClick and IsModifiedClick("CHATLINK") then
            local _, il = ((C_Item and C_Item.GetItemInfo) or GetItemInfo)(d.id)
            if il and ChatEdit_InsertLink then ChatEdit_InsertLink(il) end
            return
        end
        if d.mine then
            -- jump to the recipe that makes this material
            local rid = d.mine.r and d.mine.r.recipeID
            if d.mine.key ~= curKey or not rid then
                FK().Print(TX("You make %s with %s: open that profession.", "%s stellst du mit %s her: öffne diesen Beruf."):format(
                    d.mine.r.name or "?", (D.PROFS[d.mine.key] and FK().SpellName(D.PROFS[d.mine.key].spell)) or d.mine.key))
                return
            end
            -- 13 Dec 2026: remember where we were (only the first jump of a chain), for "< Zurück"
            if not back then
                local name
                for _, s in ipairs(shown) do
                    if s.kind == "recipe" and s.x.spell == selected then name = s.x.name; break end
                end
                local col = {}
                for k, v in pairs(Collapsed()) do if k:find("^" .. curKey .. ":") then col[k] = v end end
                back = { key = curKey, selected = selected, name = name, offset = offset, open = {}, collapsed = col }
                for k, v in pairs(open) do back.open[k] = v end
            end
            back.target = rid
            open[rid] = true
            selected = rid
            jumpTo = rid
            local c = Collapsed()
            for k in pairs(c) do if k:find("^" .. curKey .. ":") then c[k] = nil end end
            if not InCombatLockdown() then FK().OpenRecipe(rid, d.mine.r.name) end
            Layout(); Fill()
            ShowBack(true)
        elseif d.learn and ns.Sources then
            -- where to learn the recipe for it: trainer, else vendor, else drops or quests
            local k, sp = d.learn.key, d.learn.spell
            if not (ns.Sources.OpenNear(k, sp, "T", f) or ns.Sources.OpenNear(k, sp, "V", f)
                or ns.Sources.Open(k, sp, "D", f) or ns.Sources.Open(k, sp, "Q", f)) then
                FK().Print(TX("Fieldkit does not know where this recipe comes from.", "Fieldkit weiß nicht, woher dieses Rezept kommt."))
            end
        end
    elseif d.kind == "chip" then
        if button ~= "RightButton" and ns.Sources and ns.Sources.Open(curKey, d.x.spell, d.chip.kind, f) then return end
        if d.chip.way then FK().SetWaypoint(d.chip.way) end
    end
end

local function GetRow(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, body)
    r:SetHeight(ROW_H)
    r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
    r:SetPoint("RIGHT", body, "RIGHT", 0, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.headBg = r:CreateTexture(nil, "BACKGROUND")
    r.headBg:SetPoint("TOPLEFT", 0, -1); r.headBg:SetPoint("BOTTOMRIGHT", 0, 1)
    r.headBg:SetColorTexture(0.3, 0.2, 0.05, 0.55)
    r.headLine = r:CreateTexture(nil, "BORDER")
    r.headLine:SetPoint("BOTTOMLEFT", 0, 1); r.headLine:SetPoint("BOTTOMRIGHT", 0, 1); r.headLine:SetHeight(1)
    r.headLine:SetColorTexture(1, 0.82, 0, 0.45)
    r.sel = r:CreateTexture(nil, "BACKGROUND", nil, 1)
    r.sel:SetAllPoints()
    r.sel:SetColorTexture(1, 0.82, 0, 0.18)
    r.chipBg = r:CreateTexture(nil, "BACKGROUND", nil, 2)
    r.chipBg:SetPoint("TOPLEFT", 34, -2); r.chipBg:SetPoint("BOTTOMRIGHT", -40, 2)
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.left:SetJustifyH("LEFT"); r.left:SetWordWrap(false)
    r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.right:SetPoint("RIGHT", -6, 0); r.right:SetJustifyH("RIGHT")
    r.left:SetPoint("RIGHT", r.right, "LEFT", -6, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(14, 14)
    -- star = on the gathering list (Blizzard's "Track recipe" or pinned); a click puts it on or takes it off
    r.star = CreateFrame("Button", nil, r)
    r.star:SetSize(12, 12)
    r.star:SetPoint("LEFT", 3, 0)
    r.star.tex = r.star:CreateTexture(nil, "ARTWORK")
    r.star.tex:SetAllPoints()
    r.star.tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
    r.star:SetScript("OnClick", function()
        local d = r.d
        local x = d and d.kind == "recipe" and d.x
        if not (x and x.known and ns.Gather) then return end
        if x.tracked or x.pinned then
            ns.Gather.Remove(curKey, { r = { recipeID = x.spell, name = x.name } })
        else
            ns.Gather.Add(curKey, { recipeID = x.spell, name = x.name })
        end
        C_Timer.After(0.25, function() if f:IsVisible() then Layout(); Fill() end end)
    end)
    r.star:SetScript("OnEnter", function(self)
        local d = r.d
        local x = d and d.x
        local L = ns.L or {}
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(x and (x.tracked or x.pinned) and (L.STAR_TIP_ON or "On the gathering list. Click: take it off.")
            or (L.STAR_TIP_OFF or "Click: put it on the gathering list."), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    r.star:SetScript("OnLeave", GameTooltip_Hide)
    r.star:Hide()
    -- 14 Dec 2026 (Andreas): arrow to the nearest vendor of a material, on the material row
    r.varrow = CreateFrame("Button", nil, r)
    r.varrow:SetSize(14, 14)
    r.varrow:SetPoint("RIGHT", r.right, "LEFT", -4, 0)
    r.varrow.tex = r.varrow:CreateTexture(nil, "ARTWORK")
    r.varrow.tex:SetAllPoints()
    r.varrow.tex:SetTexture("Interface\\Minimap\\MiniMap-QuestArrow")
    r.varrow:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    r.varrow:SetScript("OnClick", function()
        local d = r.d
        if d and d.kind == "mat" and ns.Vendors then ns.Vendors.ArrowItem(d.id) end
    end)
    r.varrow:SetScript("OnEnter", function(self)
        local d = r.d
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        if not (d and ns.Vendors and ns.Vendors.AddNearestLines(GameTooltip, d.id)) then
            GameTooltip:AddLine(TX("No vendor known.", "Kein Händler bekannt."), 0.7, 0.7, 0.7)
        end
        GameTooltip:AddLine(TX("Click: arrow to this vendor.", "Klick: Richtungspfeil zu diesem Händler."), 0.5, 0.75, 1, true)
        GameTooltip:Show()
    end)
    r.varrow:SetScript("OnLeave", GameTooltip_Hide)
    r.varrow:Hide()
    r:SetScript("OnEnter", RowEnter)
    r:SetScript("OnLeave", GameTooltip_Hide)
    r:SetScript("OnClick", RowClick)
    rows[i] = r
    return r
end

Fill = function()
    local n = NumRows()
    local max = math.max(0, #shown - n)
    if offset > max then offset = max end
    slider:SetMinMaxValues(0, max)
    slider:SetShown(max > 0)
    for i = 1, math.max(n, #rows) do
        local row = GetRow(i)
        local d = (i <= n) and shown[offset + i] or nil
        row.d = d
        row.headBg:Hide(); row.headLine:Hide(); row.sel:Hide(); row.chipBg:Hide(); row.icon:Hide(); row.star:Hide(); row.varrow:Hide()
        row.left:SetFontObject("GameFontHighlight")
        row.left:ClearAllPoints()
        row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
        row.left:SetText(""); row.right:SetText("")
        if not d then
            row:Hide()
        else
            row:Show()
            if d.kind == "head" then
                row.headBg:Show(); row.headLine:Show()
                row.left:SetFontObject("GameFontNormal")
                row.left:SetPoint("LEFT", 6, 0)
                row.left:SetText(d.text .. "  " .. GREY .. d.n .. "|r")
                row.right:SetText(GOLD .. (d.collapsed and "+" or "-") .. "|r")
            elseif d.kind == "recipe" then
                local x = d.x
                row.left:SetPoint("LEFT", 18, 0)
                local col = x.known and (KIND_HEX[x.kind] or WHITE) or QualityHex(x.q)
                local pre = (not x.known) and (GREY .. (open[x.spell] and "- " or "+ ") .. "|r") or ""
                -- the count in the skill-up colour (as in the old "Useful" tab)
                local count = (x.known and (x.craft or 0) > 0) and (" " .. col .. "[" .. x.craft .. "]|r") or ""
                local up = (x.rate and x.rate.state == "up") and " |cff40ff40+|r" or ""
                row.left:SetText(pre .. col .. x.name .. "|r" .. up .. count)
                if x.known then
                    row.star:Show()
                    local on = x.tracked or x.pinned
                    row.star.tex:SetDesaturated(not on)
                    row.star:SetAlpha(on and 1 or 0.25)
                end
                row.right:SetText(x.skill and (GREY .. (x.est and "~" or "") .. x.skill .. "|r") or "")
                if x.known and selected == x.spell then row.sel:Show() end
            elseif d.kind == "mat" then
                row.left:SetFontObject("GameFontHighlightSmall")
                row.icon:Show()
                row.icon:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(d.id)) or 134400)
                row.icon:ClearAllPoints(); row.icon:SetPoint("LEFT", 34, 0)
                row.left:SetPoint("LEFT", 52, 0)
                if d.vend then
                    row.varrow:Show()
                    row.left:SetPoint("RIGHT", row.varrow, "LEFT", -4, 0)
                end
                local name = FK().ItemName(d.id) or ("item " .. d.id)
                local col = d.have >= d.need and "|cff40ff40" or "|cffff6060"
                row.left:SetText(col .. d.have .. "/" .. d.need .. "|r  |cffd0d0d0" .. name .. "|r  " .. (d.hint or ""))
                local p = FK().Price(d.id)
                local buy = math.max(0, d.need - d.have)
                row.right:SetText((buy > 0 and p) and FK().Coins(p * buy) or "")
            elseif d.kind == "info" then
                row.left:SetFontObject("GameFontHighlightSmall")
                row.left:SetPoint("LEFT", 34, 0)
                row.left:SetText(d.text)
            elseif d.kind == "chip" then
                local c = CHIP_COLOR[d.chip.kind] or { 0.8, 0.8, 0.8 }
                row.chipBg:Show()
                row.chipBg:SetColorTexture(c[1], c[2], c[3], 0.16)
                row.left:SetFontObject("GameFontHighlightSmall")
                row.left:SetPoint("LEFT", 40, 0)
                row.left:SetText(d.chip.label or "")
            end
        end
    end
    slider:SetValue(offset)
    BarFill()
end

slider:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v + 0.5)
    if v ~= offset then offset = v; Fill() end
end)
f:SetScript("OnMouseWheel", function(_, delta)
    local _, max = slider:GetMinMaxValues()
    offset = math.max(0, math.min(max, offset - delta * 3))
    Fill()
end)
body:SetScript("OnSizeChanged", function() if f:IsVisible() then Fill() end end)

------------------------------------------------------------
-- Icon bar over the list (27 Dec 2026, Andreas): the recipes you need again and again, so
-- nobody has to look for them. By itself: learned recipes whose product goes into at least
-- BAR_USES other recipes (bolts, bars, leather, grinding stones, parts). Pinned by hand:
-- right-click on a recipe. Per character and profession, by recipe ID:
-- char.rlBar[key][spell] = true (pinned) or false (taken off, although it would come by itself).
-- A click makes them: all the bags allow; of a pinned recipe one.
------------------------------------------------------------
local BAR_USES, BAR_SIZE, BAR_GAP, BAR_H = 10, 26, 4, 34
-- needed all the time, although few recipes use it: tin bar (for bronze)
local BAR_ALWAYS = { [3576] = true }

local uses -- item ID -> number of recipes that need it, over all professions
local function Uses(id)
    if not uses then
        uses = {}
        for _, recipes in pairs(RDP) do
            for _, e in pairs(recipes) do
                local m = type(e) == "table" and e[11]
                if m then for i = 1, #m, 2 do uses[m[i]] = (uses[m[i]] or 0) + 1 end end
            end
        end
    end
    return uses[id] or 0
end

local function BarMarks()
    local c = FK() and FK().Char()
    if not c then return {} end
    c.rlBar = c.rlBar or {}
    c.rlBar[curKey] = c.rlBar[curKey] or {}
    return c.rlBar[curKey]
end

local function BarAuto(x)
    local e = x.e
    local item = e and e[2]
    if not (x.known and item and item > 0) then return false end
    -- transmutes have a cooldown: never by itself
    if e[23] and e[23]:find("Transmutation", 1, true) then return false end
    return BAR_ALWAYS[item] or Uses(item) >= BAR_USES
end

local bar = CreateFrame("Frame", nil, f)
bar:SetPoint("TOPLEFT", 10, -64)
bar:SetPoint("TOPRIGHT", -10, -64)
bar:SetHeight(BAR_H)
bar:Hide()
local barLine = bar:CreateTexture(nil, "ARTWORK")
barLine:SetPoint("BOTTOMLEFT"); barLine:SetPoint("BOTTOMRIGHT"); barLine:SetHeight(1)
barLine:SetColorTexture(1, 0.82, 0, 0.35)
local barSplit = bar:CreateTexture(nil, "ARTWORK")
barSplit:SetSize(1, BAR_SIZE - 4)
barSplit:SetColorTexture(1, 0.82, 0, 0.5)
local barItems, barBtns, barOn = {}, {}, false

local function BarCount(x)
    return x.e and Craftable(x.e) or x.craft or 0
end
-- how many a click makes; enchants without a product need a target, those are only opened
local function BarAmount(d, shift)
    local x = d.x
    if not (x.e and x.e[2] and x.e[2] > 0) then return 0 end
    local n = BarCount(x)
    if d.pinned ~= (shift and true or false) then n = math.min(n, 1) end
    return n
end

local function BarTip(b)
    local d = b.d
    if not d then return end
    local x = d.x
    local item = x.e and x.e[2]
    GameTooltip:SetOwner(b, "ANCHOR_TOP")
    GameTooltip:SetText(x.name, 1, 1, 1)
    GameTooltip:AddLine(FK_HEAD)
    local n = BarCount(x)
    GameTooltip:AddLine(TX("From your bags: %d", "Aus deinen Taschen herstellbar: %d"):format(n), 1, 0.82, 0)
    for _, mm in ipairs(x.mats or {}) do
        local have = FK().BagCount(mm[1])
        local ok = have >= mm[2]
        GameTooltip:AddLine(("%d/%d %s"):format(have, mm[2], FK().ItemName(mm[1]) or ("item " .. mm[1])), ok and 0.8 or 1, ok and 0.8 or 0.4, ok and 0.8 or 0.4)
    end
    if item and item > 0 then
        GameTooltip:AddLine(TX("You have: %d", "Du hast schon: %d"):format(FK().BagCount(item)), 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(" ")
    local a, s = BarAmount(d, false), BarAmount(d, true)
    if a > 0 then
        GameTooltip:AddLine(TX("Click: make %d", "Klick: %d herstellen"):format(a), 0.5, 0.75, 1)
        if s ~= a then GameTooltip:AddLine(TX("Shift + click: make %d", "Umschalt + Klick: %d herstellen"):format(s), 0.5, 0.75, 1) end
        if math.max(a, s) > 1 then GameTooltip:AddLine(TX("Moving stops it.", "Bewegen bricht ab."), 0.6, 0.6, 0.6) end
    else
        GameTooltip:AddLine(TX("Click: open the recipe", "Klick: Rezept öffnen"), 0.5, 0.75, 1)
    end
    GameTooltip:AddLine(TX("Right-click: take it off the bar", "Rechtsklick: aus der Leiste nehmen"), 0.5, 0.75, 1)
    GameTooltip:Show()
end

local function BarBusy()
    local T = C_TradeSkillUI
    if T and T.GetRemainingRecasts then
        local ok, n = pcall(T.GetRemainingRecasts)
        if ok and type(n) == "number" and n > 0 then return true end
    end
    return UnitCastingInfo and UnitCastingInfo("player") ~= nil or false
end

local function BarClick(self, button)
    local d = self.d
    if not d then return end
    local x = d.x
    if button == "RightButton" then
        RL.SetOnBar(x, false)
        GameTooltip:Hide()
        return
    end
    if InCombatLockdown() then
        FK().Print(TX("Not in combat.", "Im Kampf geht das nicht."))
        return
    end
    if BarBusy() then return end
    local n = BarAmount(d, IsShiftKeyDown())
    selected = x.spell
    FK().OpenRecipe(x.spell, x.name)
    local T = C_TradeSkillUI
    if n > 0 and T and T.CraftRecipe then T.CraftRecipe(x.spell, n) end
    Fill()
end

local function BarBtn(i)
    local b = barBtns[i]
    if b then return b end
    b = CreateFrame("Button", nil, bar)
    b:SetSize(BAR_SIZE, BAR_SIZE)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.edge = b:CreateTexture(nil, "BACKGROUND")
    b.edge:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 1, -1); b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    b.n:SetPoint("BOTTOMRIGHT", -1, 2)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetScript("OnEnter", BarTip)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:SetScript("OnClick", BarClick)
    barBtns[i] = b
    return b
end

-- which recipes are on the bar; it takes its place over the list only when there are some
BarLayout = function()
    local marks = BarMarks()
    local auto, pins = {}, {}
    for _, x in ipairs(Collect(curKey)) do
        if x.known then
            if BarAuto(x) then
                if marks[x.spell] ~= false then auto[#auto + 1] = { x = x, pinned = false } end
            elseif marks[x.spell] then
                pins[#pins + 1] = { x = x, pinned = true }
            end
        end
    end
    local function Order(a, b)
        local sa, sb = (a.x.e and a.x.e[9]) or a.x.skill or 0, (b.x.e and b.x.e[9]) or b.x.skill or 0
        if sa ~= sb then return sa < sb end
        return a.x.spell < b.x.spell
    end
    table.sort(auto, Order); table.sort(pins, Order)
    -- one row: pinned ones first come in, then the newest of the others
    local w = f:GetWidth() or 0
    if w < 150 then w = 274 end
    local max = math.max(1, math.floor((w - 20 - 9 + BAR_GAP) / (BAR_SIZE + BAR_GAP)))
    while #pins > max do table.remove(pins, 1) end
    while #auto > max - #pins do table.remove(auto, 1) end
    wipe(barItems)
    for _, d in ipairs(auto) do barItems[#barItems + 1] = d end
    for _, d in ipairs(pins) do barItems[#barItems + 1] = d end
    local on = #barItems > 0
    if on ~= barOn then
        barOn = on
        bar:SetShown(on)
        body:SetPoint("TOPLEFT", 8, on and -(68 + BAR_H) or -68)
    end
end

BarFill = function()
    local x0, split = 0, false
    barSplit:Hide()
    for i = 1, math.max(#barItems, #barBtns) do
        local b, d = BarBtn(i), barItems[i]
        b.d = d
        if d then
            if d.pinned and not split then
                split = true
                if i > 1 then
                    barSplit:ClearAllPoints()
                    barSplit:SetPoint("LEFT", bar, "LEFT", x0 + 2, 1)
                    barSplit:Show()
                    x0 = x0 + 9
                end
            end
            b:ClearAllPoints()
            b:SetPoint("LEFT", bar, "LEFT", x0, 1)
            x0 = x0 + BAR_SIZE + BAR_GAP
            local item = d.x.e and d.x.e[2]
            local tex = item and item > 0 and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item)
            tex = tex or (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(d.x.spell)) or 134400
            b.icon:SetTexture(tex)
            local n = BarCount(d.x)
            b.icon:SetDesaturated(n == 0)
            b.icon:SetAlpha(n == 0 and 0.45 or 1)
            b.n:SetText(n > 999 and "999" or tostring(n))
            if selected == d.x.spell then b.edge:SetColorTexture(1, 0.82, 0, 1) else b.edge:SetColorTexture(0.35, 0.3, 0.22, 1) end
            b:Show()
            if GameTooltip:IsOwned(b) then BarTip(b) end
        else
            b:Hide()
        end
    end
end

function RL.OnBar(x)
    local m = BarMarks()[x.spell]
    if BarAuto(x) then return m ~= false end
    return m == true
end
function RL.SetOnBar(x, on)
    local marks = BarMarks()
    if BarAuto(x) then
        if on then marks[x.spell] = nil else marks[x.spell] = false end
    else
        marks[x.spell] = on and true or nil
    end
    Layout(); Fill()
end

-- right-click on a learned recipe (own flat menu, same look as in "Berufe aller Charaktere")
local rowMenu = CreateFrame("Frame", "FieldkitRecipeMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
rowMenu:Hide()
rowMenu:SetFrameStrata("FULLSCREEN_DIALOG")
rowMenu:SetClampedToScreen(true)
rowMenu:EnableMouse(true)
if rowMenu.SetBackdrop then
    rowMenu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    rowMenu:SetBackdropColor(0.06, 0.05, 0.04, 0.97)
    rowMenu:SetBackdropBorderColor(1, 0.82, 0, 0.6)
end
tinsert(UISpecialFrames, "FieldkitRecipeMenu")
rowMenu.title = rowMenu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
rowMenu.title:SetPoint("TOPLEFT", 10, -8)
rowMenu.items = {}
for i = 1, 2 do
    local b = CreateFrame("Button", nil, rowMenu)
    b:SetHeight(20)
    b:SetPoint("TOPLEFT", 4, -26 - (i - 1) * 20)
    b:SetPoint("RIGHT", rowMenu, "RIGHT", -4, 0)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.t = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.t:SetPoint("LEFT", 8, 0)
    b:SetScript("OnClick", function(self) rowMenu:Hide(); self.fn() end)
    rowMenu.items[i] = b
end
rowMenu:SetScript("OnShow", function(self) pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
rowMenu:SetScript("OnHide", function(self) pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
rowMenu:SetScript("OnEvent", function(self)
    C_Timer.After(0, function() if not self:IsMouseOver() then self:Hide() end end)
end)
f:HookScript("OnHide", function() rowMenu:Hide() end)

function RL.RowMenu(x)
    GameTooltip:Hide()
    local key, on, listed = curKey, RL.OnBar(x), x.tracked or x.pinned
    rowMenu.title:SetText(x.name)
    local a, b = rowMenu.items[1], rowMenu.items[2]
    a.t:SetText(on and TX("Take it off the icon bar", "Aus der Icon-Leiste nehmen") or TX("Pin to the icon bar", "An die Icon-Leiste heften"))
    a.fn = function() if key == curKey then RL.SetOnBar(x, not on) end end
    b.t:SetText(listed and TX("Take it off the gathering list", "Von der Sammelliste nehmen") or TX("Put it on the gathering list", "Auf die Sammelliste setzen"))
    b.fn = function()
        if not ns.Gather then return end
        if listed then ns.Gather.Remove(key, { r = { recipeID = x.spell, name = x.name } })
        else ns.Gather.Add(key, { recipeID = x.spell, name = x.name }) end
        C_Timer.After(0.25, function() if f:IsVisible() then Layout(); Fill() end end)
    end
    rowMenu:SetSize(math.max(180, rowMenu.title:GetStringWidth() + 20, a.t:GetStringWidth() + 24, b.t:GetStringWidth() + 24), 72)
    local cx, cy = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    rowMenu:ClearAllPoints()
    rowMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cx / s - 4, cy / s + 4)
    rowMenu:Show()
end

------------------------------------------------------------
-- Menus: Filter and View
------------------------------------------------------------
local FILTER_DEFS = {
    { head = TX("Show", "Anzeigen") },
    { id = "known", l = TX("Learned", "Bekannt") },
    { id = "unknown", l = TX("Not learned", "Unbekannt") },
    { head = TX("Source", "Herkunft") },
    { id = "srcT", l = TX("Trainer", "Lehrer") },
    { id = "srcV", l = TX("Vendor", "Händler") },
    { id = "srcQ", l = TX("Quest", "Quest") },
    { id = "srcL", l = TX("Loot (drop, chest)", "Loot (Drop, Truhe)") },
    { head = TX("More", "Weitere") },
    { id = "faction", l = TX("Only my faction", "Nur meine Fraktion") },
    { id = "skillup", l = TX("Still gives skill points", "Bringt noch Skillpunkte") },
    { id = "craftable", l = TX("Can make it now", "Jetzt herstellbar") },
    { id = "new", l = TX("New in Forever", "Neu in Forever") },
    { id = "upgrade", l = TX("Makes me stronger (+)", "Macht mich stärker (+)") },
}
local VIEW_DEFS = {
    { head = TX("Sort", "Sortieren") },
    { radio = "view", v = "group", l = TX("By group", "Nach Gruppe") },
    { radio = "view", v = "skill", l = TX("By skill", "Nach Skill") },
    { radio = "view", v = "known", l = TX("Learned / not learned", "Bekannt / Unbekannt") },
    { radio = "view", v = "region", l = TX("In this zone (trainer, vendor)", "In dieser Region (Lehrer, Händler)") },
    { head = TX("Order", "Reihenfolge") },
    { id = "starsFirst", l = TX("Gathering list first", "Sammelliste zuerst") },
}

local menus = {}
local function MakeMenu(defs, anchor, withReset)
    local m = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    m:SetFrameStrata("DIALOG")
    m:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    m:SetBackdropColor(0.06, 0.05, 0.04, 0.97)
    m:SetBackdropBorderColor(1, 0.82, 0, 0.6)
    m:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
    m:EnableMouse(true)
    m:Hide()
    m.items = {}
    local y, w = -8, 160
    for i, d in ipairs(defs) do
        if d.head then
            local h = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            if i > 1 then y = y - 4 end
            h:SetPoint("TOPLEFT", 12, y - 2)
            h:SetText(d.head)
            y = y - 18
        else
            local it = CreateFrame("CheckButton", nil, m, "UICheckButtonTemplate")
            it:SetSize(22, 22)
            it:SetPoint("TOPLEFT", 10, y)
            it.def = d
            it.label = it:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            it.label:SetPoint("LEFT", it, "RIGHT", 2, 0)
            it.label:SetText(d.l)
            w = math.max(w, it.label:GetStringWidth() + 48)
            -- 11 Dec 2026 (Andreas): changes wait for "Apply"
            it:SetScript("OnClick", function(self)
                if d.radio then m.pending[d.radio] = d.v else m.pending[d.id] = self:GetChecked() and true or false end
                m.Ticks()
            end)
            m.items[#m.items + 1] = it
            y = y - 22
        end
    end
    m.pending = {}
    -- Apply: take over what is ticked, refresh the list, close the menu
    local apply = CreateFrame("Button", nil, m, "UIPanelButtonTemplate")
    apply:SetHeight(20)
    apply:SetText(TX("Apply", "Anwenden"))
    apply:SetScript("OnClick", function()
        local s = S()
        for k, v in pairs(m.pending) do s[k] = v end
        if m.clearSearch then
            search:SetText(""); minBox:SetText(""); maxBox:SetText("")
            needle, skMin, skMax = nil, nil, nil
            m.clearSearch = nil
        end
        offset = 0
        m:Hide()
        RL.Refresh()
    end)
    if withReset then
        -- Reset ticks the defaults; they count only after "Apply"
        local b = CreateFrame("Button", nil, m, "UIPanelButtonTemplate")
        b:SetSize(100, 20)
        b:SetPoint("TOPLEFT", 12, y - 6)
        b:SetText(TX("Reset", "Zurücksetzen"))
        b:SetScript("OnClick", function()
            for k, v in pairs(DEFAULTS) do if k ~= "view" and k ~= "starsFirst" then m.pending[k] = v end end
            m.clearSearch = true
            m.Ticks()
        end)
        apply:SetWidth(100)
        apply:SetPoint("LEFT", b, "RIGHT", 6, 0)
        w = math.max(w, 230)
    else
        apply:SetWidth(120)
        apply:SetPoint("TOPLEFT", 12, y - 6)
    end
    y = y - 32
    m:SetSize(w, -y + 8)
    -- show the ticks of what is pending (not applied yet) or else the current settings
    function m.Ticks()
        local s = S()
        for _, it in ipairs(m.items) do
            local d = it.def
            local key = d.radio or d.id
            local v = m.pending[key]
            if v == nil then v = s[key] end
            if d.radio then it:SetChecked(v == d.v) else it:SetChecked(v and true or false) end
        end
    end
    function m.Sync()
        wipe(m.pending)
        m.clearSearch = nil
        m.Ticks()
    end
    menus[#menus + 1] = m
    return m
end

local fmenu = MakeMenu(FILTER_DEFS, fbtn, true)
fmenu:ClearAllPoints(); fmenu:SetPoint("TOPRIGHT", fbtn, "BOTTOMRIGHT", 0, -2)
local vmenu = MakeMenu(VIEW_DEFS, vbtn, false)
vmenu:ClearAllPoints(); vmenu:SetPoint("TOPRIGHT", vbtn, "BOTTOMRIGHT", 0, -2)

local function ToggleMenu(m)
    local was = m:IsShown()
    for _, o in ipairs(menus) do o:Hide() end
    if not was then m.Sync(); m:Show() end
end
fbtn:SetScript("OnClick", function() ToggleMenu(fmenu) end)
vbtn:SetScript("OnClick", function() ToggleMenu(vmenu) end)
f:HookScript("OnHide", function() for _, o in ipairs(menus) do o:Hide() end end)

local function UpdateButtons()
    local s, n = S(), 0
    for k, v in pairs(DEFAULTS) do if k ~= "view" and k ~= "starsFirst" and s[k] ~= v then n = n + 1 end end
    fbtn:SetText(n > 0 and ("Filter (" .. n .. ")") or "Filter")
    -- 11 Dec 2026 (Andreas): the button always says "Sort"; the menu shows what is ticked
    vbtn:SetText(TX("Sort", "Sortieren"))
end
Tip(fbtn, "Filter", TX("Which recipes are shown.", "Welche Rezepte gezeigt werden."))
Tip(vbtn, TX("Sort", "Sortieren"), TX("How the list is sorted: by group, by skill, learned and not learned, or what you can learn or buy in this zone.",
    "Wie die Liste geordnet ist: nach Gruppe, nach Skill, bekannt und unbekannt, oder was du in dieser Region lernen oder kaufen kannst."))

-- search and skill range (short delay while typing)
local typing
local function Later()
    if typing then typing:Cancel() end
    typing = C_Timer.NewTimer(0.25, function() typing = nil; offset = 0; RL.Refresh() end)
end
search:HookScript("OnTextChanged", function(self)
    local t = (self:GetText() or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    needle = t ~= "" and t or nil
    Later()
end)
search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
minBox:SetScript("OnTextChanged", function(self) skMin = tonumber(self:GetText()); Later() end)
maxBox:SetScript("OnTextChanged", function(self) skMax = tonumber(self:GetText()); Later() end)

------------------------------------------------------------
-- Lying over Blizzard's list
------------------------------------------------------------
local function BlizzList()
    local PF = _G.ProfessionsFrame
    local page = PF and PF.CraftingPage
    return page and page.RecipeList
end

function RL.Refresh()
    if not f:IsVisible() then return end
    UpdateButtons()
    Layout()
    Fill()
end

-- show or hide over the list, follow the profession
local function Update()
    local list = BlizzList()
    local key = FK() and FK().OpenProfKey()
    local on = Settings().recipeList and list and list:IsVisible() and key and (RDP[key] or #FK().KnownList(key) > 0)
    if not on then
        f:Hide()
        return
    end
    if f:GetParent() ~= list then
        f:SetParent(list)
        f:ClearAllPoints()
        f:SetAllPoints(list)
    end
    f:SetFrameStrata(list:GetFrameStrata())
    f:SetFrameLevel(list:GetFrameLevel() + 60)
    if key ~= curKey then
        curKey = key
        offset = 0
        selected = nil
        back = nil
        ShowBack(false)
        wipe(open)
        RL.Invalidate()
    end
    f:Show()
    RL.Refresh()
end
RL.Update = Update

-- 13 Dec 2026: "< Zurück": the recipe, folded groups, open entries and position from before the jump
f.GoBack = function()
    local b = back
    back = nil
    ShowBack(false)
    if not (b and b.key == curKey) then return end
    wipe(open)
    for k, v in pairs(b.open) do open[k] = v end
    local c = Collapsed()
    for k, v in pairs(b.collapsed) do c[k] = v end
    selected = b.selected
    if b.selected and not InCombatLockdown() then FK().OpenRecipe(b.selected, b.name) end
    Layout()
    offset = b.offset or 0
    Fill()
end
f:HookScript("OnHide", function() back = nil; ShowBack(false) end)

-- jump to a learned recipe from outside (the old Fieldkit window, "your recipe >"): open it,
-- unfold its group and scroll it into view
function RL.JumpTo(spell)
    if not (spell and f:IsVisible() and curKey) then return end
    open[spell] = true
    selected = spell
    jumpTo = spell
    local c = Collapsed()
    for k in pairs(c) do if k:find("^" .. curKey .. ":") then c[k] = nil end end
    Layout(); Fill()
end

local function UpdateSoon()
    for _, d in ipairs({ 0, 0.15, 0.5 }) do C_Timer.After(d, Update) end
end

-- remember what Blizzard selects (also when it was not our click)
local hooked
local function Hook()
    if hooked then return end
    local PF = _G.ProfessionsFrame
    local page = PF and PF.CraftingPage
    if not (PF and page and page.RecipeList) then return end
    hooked = true
    PF:HookScript("OnShow", UpdateSoon)
    if PF.SetProfessionInfo then hooksecurefunc(PF, "SetProfessionInfo", function() RL.Invalidate(); UpdateSoon() end) end
    page:HookScript("OnShow", UpdateSoon)
    page.RecipeList:HookScript("OnShow", UpdateSoon)
    if page.SelectRecipe then
        hooksecurefunc(page, "SelectRecipe", function(_, info)
            if type(info) == "table" and info.recipeID then
                selected = info.recipeID
                ShowBack(back ~= nil)
                if f:IsShown() then Fill() end
            end
        end)
    end
end

-- data changes: rebuild a moment later (bags, item names, skill, new recipe, zone)
local pending
local function Soon(invalidate)
    if invalidate then RL.Invalidate() end
    if pending then return end
    pending = true
    C_Timer.After(0.3, function()
        pending = nil
        if f:IsVisible() then RL.Refresh() end
    end)
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "BAG_UPDATE_DELAYED",
    "GET_ITEM_INFO_RECEIVED", "SKILL_LINES_CHANGED", "NEW_RECIPE_LEARNED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED",
    "TRACKED_RECIPE_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" or event == "ADDON_LOADED" or event == "TRADE_SKILL_SHOW" then
        Hook()
        if event == "TRADE_SKILL_SHOW" then RL.Invalidate(); UpdateSoon() end
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        -- quality and names come in late: refill the qualities on the next build
        Soon(true)
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" then
        if S().view == "region" then Soon(false) end
    elseif event == "TRACKED_RECIPE_UPDATE" then
        Soon(false)
    else
        Soon(true)
    end
end)

-- /fk rezepte: Fieldkit's list over the profession window on or off
function ns.Cmd.recipes()
    local s = Settings()
    s.recipeList = not s.recipeList
    FK().Print(s.recipeList and TX("Recipe list over the profession window: on.", "Rezeptliste über dem Berufefenster: an.")
        or TX("Recipe list over the profession window: off (Blizzard's list).", "Rezeptliste über dem Berufefenster: aus (Blizzards Liste)."))
    Update()
end
ns.Cmd.rezepte = ns.Cmd.recipes

------------------------------------------------------------
-- Recipe book, info window and setup in the title bar of Blizzard's profession window,
-- far right next to its close button (11 Dec 2026, Andreas)
------------------------------------------------------------
local titleHooked
local function T2(k, d) return (ns.L and ns.L[k]) or d end
local function TitleTip(b, head, text)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Fieldkit", 0.56, 0.75, 0.35)
        GameTooltip:AddLine(head, 1, 1, 1)
        if text then GameTooltip:AddLine(text, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
end
local function TitleButtons()
    if titleHooked then return end
    local PF = _G.ProfessionsFrame
    local close = PF and (PF.CloseButton or (PF.GetName and PF:GetName() and _G[PF:GetName() .. "CloseButton"]))
    if not (PF and close) then return end
    titleHooked = true
    local level = close:GetFrameLevel() + 2

    local gear = CreateFrame("Button", nil, PF)
    gear:SetSize(18, 18)
    gear:SetFrameLevel(level)
    gear:SetPoint("RIGHT", close, "LEFT", -6, 0)
    gear:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    gear:SetHighlightTexture("Interface\\Buttons\\UI-OptionsButton", "ADD")
    gear:SetScript("OnClick", function() if ns.ToggleSettings then ns.ToggleSettings() end end)
    TitleTip(gear, T2("SETTINGS", TX("Settings", "Einstellungen")), TX("Fieldkit's setup. Also /fk config.", "Fieldkits Setup. Auch /fk config."))

    local help = CreateFrame("Button", nil, PF)
    help:SetSize(18, 18)
    help:SetFrameLevel(level)
    help:SetPoint("RIGHT", gear, "LEFT", -6, 0)
    help.text = help:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    help.text:SetPoint("CENTER")
    help.text:SetText("?")
    help:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    help:SetScript("OnClick", function() if ns.ToggleInfo then ns.ToggleInfo() end end)
    TitleTip(help, TX("Info", "Info"), TX("What Fieldkit shows and what the buttons do.", "Was Fieldkit zeigt und was die Buttons tun."))

    local book = CreateFrame("Button", nil, PF)
    book:SetSize(20, 20)
    book:SetFrameLevel(level)
    book:SetPoint("RIGHT", help, "LEFT", -6, 0)
    book:SetNormalTexture("Interface\\Icons\\INV_Misc_Book_09")
    book:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    book:SetScript("OnClick", function() if ns.Book then ns.Book.Toggle() end end)
    TitleTip(book, T2("BOOK_TITLE", TX("Recipe book", "Rezeptbuch")),
        T2("TIP_BOOK", TX("Every recipe of every profession with materials and prices.", "Alle Rezepte aller Berufe mit Materialien und Preisen.")))
    -- my characters (11 Dec 2026): professions and recipes of every character
    local chars = CreateFrame("Button", nil, PF)
    chars:SetSize(20, 20)
    chars:SetFrameLevel(level)
    -- 14 Dec 2026 (Andreas): vendors around you, between characters and recipe book
    local vend = CreateFrame("Button", nil, PF)
    vend:SetSize(20, 20)
    vend:SetFrameLevel(level)
    vend:SetPoint("RIGHT", book, "LEFT", -6, 0)
    vend:SetNormalTexture("Interface\\GossipFrame\\VendorGossipIcon")
    vend:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    vend:SetScript("OnClick", function() if ns.Vendors then ns.Vendors.Toggle() end end)
    TitleTip(vend, TX("Vendors", "Händler"),
        TX("Vendors around you with what they sell and their prices; search an item. Also /fk haendler.",
            "Händler in deiner Umgebung mit Waren und Preisen; Gegenstände suchen. Auch /fk haendler."))
    -- 15 Dec 2026 (Andreas): trainers ("Lehrer") between characters and vendors, with the
    -- spellbook icon of the game's menu bar
    local teach = CreateFrame("Button", nil, PF)
    teach:SetSize(20, 20)
    teach:SetFrameLevel(level)
    teach:SetPoint("RIGHT", vend, "LEFT", -6, 0)
    teach.icon = teach:CreateTexture(nil, "ARTWORK")
    teach.icon:SetSize(17, 20)
    teach.icon:SetPoint("CENTER")
    if ns.Teachers then ns.Teachers.SetIcon(teach.icon) end
    teach:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    teach:SetScript("OnClick", function() if ns.Teachers then ns.Teachers.Toggle() end end)
    TitleTip(teach, TX("Trainers", "Lehrer"),
        TX("Trainers around you with the ranks and recipes they teach. Also /fk trainer.",
            "Lehrer in deiner Umgebung mit den Rängen und Rezepten, die sie lehren. Auch /fk lehrer."))
    chars:SetPoint("RIGHT", teach, "LEFT", -6, 0)
    chars:SetNormalTexture("Interface\\Icons\\INV_Misc_GroupNeedMore")
    chars:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    chars:SetScript("OnClick", function() if ns.Chars then ns.Chars.Toggle() end end)
    TitleTip(chars, TX("Professions of all characters", "Berufe aller Charaktere"),
        TX("Which of your characters has which profession and skill, and their recipes. Also /fk chars.",
            "Welcher deiner Charaktere welchen Beruf mit welchem Skill hat, und ihre Rezepte. Auch /fk chars."))
    -- gathering list on or off (11 Dec 2026), right of the FieldKit button; dim while it is off
    local list = CreateFrame("Button", nil, PF)
    list:SetSize(20, 20)
    list:SetFrameLevel(level)
    list:SetNormalTexture("Interface\\Icons\\INV_Misc_Note_02")
    list:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    local function ListState()
        local on = FieldkitDB and FieldkitDB.settings and FieldkitDB.settings.gatherShow
        local tex = list:GetNormalTexture()
        if tex then tex:SetDesaturated(not on) end
        list:SetAlpha(on and 1 or 0.6)
    end
    list:SetScript("OnClick", function()
        if ns.Gather then ns.Gather.Toggle() end
        ListState()
    end)
    list:HookScript("OnShow", ListState)
    TitleTip(list, TX("Gathering list", "Sammelliste"),
        TX("Click: show or hide the gathering list. Also /fk list.", "Klick: Sammelliste zeigen oder verstecken. Auch /fk list."))
    PF.FieldkitListButton = list
    ListState()
    -- 13 Dec 2026 (Andreas): the workbench, right after the FieldKit button
    local bench = CreateFrame("Button", nil, PF)
    bench:SetSize(20, 20)
    bench:SetFrameLevel(level)
    bench:SetNormalTexture("Interface\\Icons\\Trade_BlackSmithing")
    bench:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    bench:SetScript("OnClick", function() if ns.Workbench then ns.Workbench.Toggle() end end)
    TitleTip(bench, TX("Workbench", "Werkbank"),
        TX("What to make now: the cheapest skill point, the most gold and the easiest recipe, with materials and prices. Also /fk werkbank.",
            "Was du jetzt herstellen solltest: billigster Skillpunkt, meistes Gold und das einfachste Rezept, mit Materialien und Preisen. Auch /fk werkbank."))
    PF.FieldkitBenchButton = bench
    -- 23 Dec 2026 (Andreas): "Upgrades", right after the workbench
    local ups = CreateFrame("Button", nil, PF)
    ups:SetSize(20, 20)
    ups:SetFrameLevel(level)
    ups:SetNormalTexture("Interface\\Icons\\INV_Chest_Leather_08")
    ups:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    ups:SetScript("OnClick", function() if ns.Upgrades then ns.Upgrades.Toggle() end end)
    TitleTip(ups, "Upgrades",
        TX("Which armor and weapons you can make would help one of your characters. Also /fk upgrades.",
            "Welche Rüstung und Waffen, die du herstellen kannst, einem deiner Charaktere helfen. Auch /fk upgrades."))
    -- 24 Dec 2026 (Andreas): "Training", right after Upgrades
    local train = CreateFrame("Button", nil, PF)
    train:SetSize(20, 20)
    train:SetFrameLevel(level)
    train:SetNormalTexture("Interface\\Icons\\INV_Scroll_03")
    train:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    train:SetScript("OnClick", function() if ns.Training then ns.Training.Toggle() end end)
    TitleTip(train, TX("Training", "Ausbildung"),
        TX("The whole way of a profession up to a goal: what to make, what to learn where, and one shopping list. For every crafting profession, Cooking and First Aid. Also /fk training.",
            "Der ganze Weg eines Berufs bis zu einem Ziel: was herstellen, was wo lernen, und eine Einkaufsliste. Für alle Handwerksberufe, Kochkunst und Erste Hilfe. Auch /fk ausbildung."))
    -- a lighter plate behind Fieldkit's buttons, so the icons stand out on the dark title bar
    local plate = CreateFrame("Frame", nil, PF, BackdropTemplateMixin and "BackdropTemplate" or nil)
    plate:SetFrameLevel(level - 1)
    plate:SetHeight(26)
    if plate.SetBackdrop then
        plate:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        plate:SetBackdropColor(0.02, 0.02, 0.02, 0.92)
        plate:SetBackdropBorderColor(1, 0.82, 0, 0.9)
    end
    plate:SetPoint("RIGHT", gear, "RIGHT", 5, 0)
    -- the FieldKit button (Core.lua) moves into the title bar too, left of the others
    PF.FieldkitPlaceToggle = function()
        local b = PF.FieldkitToggle
        -- order from the left: FieldKit, workbench, upgrades, training, gathering list, characters, book, ?, settings
        list:ClearAllPoints()
        list:SetPoint("RIGHT", chars, "LEFT", -6, 0)
        bench:ClearAllPoints()
        ups:ClearAllPoints()
        train:ClearAllPoints()
        train:SetPoint("RIGHT", list, "LEFT", -6, 0)
        ups:SetPoint("RIGHT", train, "LEFT", -6, 0)
        bench:SetPoint("RIGHT", ups, "LEFT", -6, 0)
        plate:ClearAllPoints()
        plate:SetPoint("RIGHT", gear, "RIGHT", 5, 0)
        if not b then
            plate:SetPoint("LEFT", bench, "LEFT", -5, 0)
            return
        end
        b:ClearAllPoints()
        b:SetPoint("RIGHT", bench, "LEFT", -8, 0)
        b:SetFrameLevel(level)
        plate:SetPoint("LEFT", b, "LEFT", -4, 0)
    end
    PF.FieldkitPlaceToggle()
    -- 14 Dec 2026 (Andreas): Blizzard's title ("Schmiedekunst") sits in the middle and our
    -- buttons covered it: it now sits between the round portrait and our plate, centered
    local function MoveTitle()
        local tt = (PF.TitleContainer and PF.TitleContainer.TitleText) or PF.TitleText
            or (PF.GetTitleText and PF:GetTitleText())
        if not (tt and tt.ClearAllPoints) then return end
        local box = PF.TitleContainer or PF
        tt:ClearAllPoints()
        if PF.TitleContainer then
            tt:SetPoint("LEFT", box, "LEFT", 62, 0)
        else
            tt:SetPoint("TOPLEFT", PF, "TOPLEFT", 62, -5)
        end
        -- centered between the portrait and our plate (Andreas)
        tt:SetJustifyH("CENTER")
        if tt.SetWordWrap then tt:SetWordWrap(false) end
        -- as wide as the room up to our plate (a long title is cut off with "...")
        C_Timer.After(0, function()
            local l, pl = tt:GetLeft(), plate:GetLeft()
            if l and pl then tt:SetWidth(math.max(40, pl - l - 8)) end
        end)
    end
    pcall(MoveTitle)
    PF:HookScript("OnShow", function() pcall(MoveTitle) end)
end
local tev = CreateFrame("Frame")
tev:RegisterEvent("PLAYER_LOGIN")
tev:RegisterEvent("ADDON_LOADED")
tev:RegisterEvent("TRADE_SKILL_SHOW")
tev:SetScript("OnEvent", function() pcall(TitleButtons) end)
