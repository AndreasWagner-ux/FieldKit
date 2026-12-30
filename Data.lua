-- Fieldkit [Forever] - static data
-- License: GPL-3.0-or-later

local ADDON, ns = ...

-- Number of the last bag you carry: Forever has a fifth bag slot, for crafting materials (20 Dec 2026)
ns.LAST_BAG = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag or 4
-- In dungeons the game locks what it knows about creatures (name, ID): such a value looks like normal
-- text, but every use of it is an error. ns.Open(v) gives v back, or nil when it is locked.
-- 23 Dec 2026: an error for every creature under the mouse in a dungeon.
function ns.Open(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

-- /fk <word>: a module adds its own words here, ns.Cmd.word = function(rest) (23 Dec 2026)
ns.Cmd = {}

-- Small helpers every file uses (30 Dec 2026: before, nearly every file had its own copy)
local DE = GetLocale() == "deDE"
function ns.TX(en, de) return DE and de or en end -- a text in the language of the game
function ns.MyKey() return (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?") end -- this character in FieldkitDB.chars
function ns.ShortName(ck) return ck:match("^(.-)%-") or ck end -- its name without the realm
function ns.Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff8fbf5aFieldkit:|r " .. tostring(msg)) end

ns.Data = {}
local D = ns.Data

-- Display order in the Overview tab
D.ORDER = {
    "alchemy", "blacksmithing", "enchanting", "engineering", "leatherworking", "tailoring",
    "mining", "herbalism", "skinning",
    "cooking", "firstaid", "fishing",
}

-- spell:  profession spell, used for the localized name and the icon
-- names:  skill line names (English and German) as shown in the Skills tab
-- opener: spell that opens the profession window (none for pure gathering)
-- gather: gathering profession
-- secondary: secondary skill
D.PROFS = {
    alchemy        = { spell = 2259, names = { "Alchemy", "Alchemie" },                opener = 2259 },
    blacksmithing  = { spell = 2018, names = { "Blacksmithing", "Schmiedekunst" },     opener = 2018 },
    enchanting     = { spell = 7411, names = { "Enchanting", "Verzauberkunst" },       opener = 7411 },
    engineering    = { spell = 4036, names = { "Engineering", "Ingenieurskunst" },     opener = 4036 },
    leatherworking = { spell = 2108, names = { "Leatherworking", "Lederverarbeitung" }, opener = 2108 },
    tailoring      = { spell = 3908, names = { "Tailoring", "Schneiderei" },           opener = 3908 },
    mining         = { spell = 2575, names = { "Mining", "Bergbau" },                  opener = 2656, gather = true }, -- 2656 = Smelting
    herbalism      = { spell = 2366, names = { "Herbalism", "Kräuterkunde" },          gather = true },
    skinning       = { spell = 8613, names = { "Skinning", "Kürschnerei" },            gather = true },
    cooking        = { spell = 2550, names = { "Cooking", "Kochkunst" },               opener = 2550, secondary = true },
    firstaid       = { spell = 3273, names = { "First Aid", "Erste Hilfe" },           opener = 3273, secondary = true },
    fishing        = { spell = 7620, names = { "Fishing", "Angeln" },                  gather = true, secondary = true },
}

-- Recipes the Forever client lists in every profession window,
-- but which belong to Cooking only (e.g. Basic Campfire / Lagerfeuer).
-- ids: recipe (spell) IDs, patterns: lower-case name parts (English and German)
D.COOKING_ONLY = {
    ids = { [818] = true }, -- Basic Campfire
    patterns = { "campfire", "lagerfeuer" },
}

------------------------------------------------------------
-- Rating: what can each class wear and use
------------------------------------------------------------
-- Armor subclass IDs: 1 cloth, 2 leather, 3 mail, 4 plate, 6 shield
-- base = best armor type from level 1, up/at = better type from level "at"
D.ARMOR_CLASS = {
    WARRIOR = { base = 3, up = 4, at = 40 },
    PALADIN = { base = 3, up = 4, at = 40 },
    HUNTER  = { base = 2, up = 3, at = 40 },
    SHAMAN  = { base = 2, up = 3, at = 40 },
    ROGUE   = { base = 2 },
    DRUID   = { base = 2 },
    MAGE    = { base = 1 },
    PRIEST  = { base = 1 },
    WARLOCK = { base = 1 },
}
D.SHIELD = { WARRIOR = true, PALADIN = true, SHAMAN = true }

-- Weapon subclass IDs: 0 1H axe, 1 2H axe, 2 bow, 3 gun, 4 1H mace, 5 2H mace,
-- 6 polearm, 7 1H sword, 8 2H sword, 10 staff, 13 fist, 15 dagger, 16 thrown,
-- 18 crossbow, 19 wand
local function set(t) local s = {} for _, v in ipairs(t) do s[v] = true end return s end
-- 23 Dec 2026: as in Forever (rogues one-handed axes, druids polearms, shamans two-handers without a
-- talent). Whether this character has learned the weapon skill: Upgrades.lua, UP.Unlearned.
D.WEAPONS = {
    WARRIOR = set({ 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }),
    PALADIN = set({ 0, 1, 4, 5, 6, 7, 8 }),
    HUNTER  = set({ 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 }),
    ROGUE   = set({ 0, 2, 3, 4, 7, 13, 15, 16, 18 }),
    PRIEST  = set({ 4, 10, 15, 19 }),
    SHAMAN  = set({ 0, 1, 4, 5, 10, 13, 15 }),
    MAGE    = set({ 7, 10, 15, 19 }),
    WARLOCK = set({ 7, 10, 15, 19 }),
    DRUID   = set({ 4, 5, 6, 10, 13, 15 }),
}

-- Stat keys as returned by GetItemStats
local S = {
    STR = "ITEM_MOD_STRENGTH_SHORT", AGI = "ITEM_MOD_AGILITY_SHORT",
    STA = "ITEM_MOD_STAMINA_SHORT", INT = "ITEM_MOD_INTELLECT_SHORT",
    SPI = "ITEM_MOD_SPIRIT_SHORT", ARMOR = "RESISTANCE0_NAME",
    DPS = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", AP = "ITEM_MOD_ATTACK_POWER_SHORT",
    RAP = "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", SP = "ITEM_MOD_SPELL_POWER_SHORT",
    HEAL = "ITEM_MOD_SPELL_HEALING_DONE_SHORT", DEF = "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT",
    BLOCK = "ITEM_MOD_BLOCK_VALUE_SHORT", CRIT = "ITEM_MOD_CRIT_RATING_SHORT",
    HIT = "ITEM_MOD_HIT_RATING_SHORT", MP5 = "ITEM_MOD_MANA_REGENERATION_SHORT",
}

-- Simple stat weights per class (how much one point is worth).
-- Paladin is tuned for tanking.
local W = {
    PALADIN = { STR = 1, STA = 1.2, AGI = 0.5, INT = 0.4, SPI = 0.1, ARMOR = 0.02, DPS = 3,
                AP = 0.4, SP = 0.3, HEAL = 0.2, DEF = 1, BLOCK = 0.3, CRIT = 8, HIT = 8, MP5 = 0.5 },
    WARRIOR = { STR = 1, STA = 1, AGI = 0.7, ARMOR = 0.02, DPS = 3, AP = 0.45, DEF = 0.8,
                BLOCK = 0.2, CRIT = 10, HIT = 10 },
    HUNTER  = { AGI = 1, STA = 0.6, INT = 0.3, STR = 0.1, ARMOR = 0.01, DPS = 2, AP = 0.3,
                RAP = 0.4, CRIT = 10, HIT = 10, MP5 = 0.5 },
    ROGUE   = { AGI = 1, STR = 0.5, STA = 0.6, ARMOR = 0.01, DPS = 3, AP = 0.45, CRIT = 10, HIT = 10 },
    DRUID   = { STR = 0.6, AGI = 0.6, STA = 0.8, INT = 0.6, SPI = 0.4, ARMOR = 0.02, DPS = 1,
                AP = 0.3, SP = 0.6, HEAL = 0.4, CRIT = 6, HIT = 6, MP5 = 0.8 },
    SHAMAN  = { STR = 0.7, AGI = 0.4, STA = 0.8, INT = 0.7, SPI = 0.3, ARMOR = 0.01, DPS = 2,
                AP = 0.35, SP = 0.6, HEAL = 0.4, CRIT = 6, HIT = 6, MP5 = 0.8 },
    PRIEST  = { INT = 1, SPI = 0.6, STA = 0.7, ARMOR = 0.005, DPS = 0.2, SP = 1, HEAL = 0.6,
                CRIT = 6, HIT = 6, MP5 = 1 },
    MAGE    = { INT = 1, SPI = 0.4, STA = 0.6, ARMOR = 0.005, DPS = 0.2, SP = 1, CRIT = 6, HIT = 6, MP5 = 1 },
    WARLOCK = { INT = 1, SPI = 0.3, STA = 0.8, ARMOR = 0.005, DPS = 0.2, SP = 1, CRIT = 6, HIT = 6, MP5 = 1 },
    DEFAULT = { STR = 0.5, AGI = 0.5, STA = 1, INT = 0.5, SPI = 0.3, ARMOR = 0.01, DPS = 1 },
}
D.WEIGHTS = {}
for cls, t in pairs(W) do
    D.WEIGHTS[cls] = {}
    for short, w in pairs(t) do D.WEIGHTS[cls][S[short]] = w end
end

-- Equip location -> inventory slot(s) to compare with
D.SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 },
    INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 },
    INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
    INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
    INVTYPE_RELIC = { 18 },
}

-- Names of NPCs the data knows only by number ("NPC 253004"), from the game (13 Dec 2026).
-- Fieldkit also learns missing names itself when you point at or target such an NPC.
D.NPC_NAMES = {
    [253004] = "Iaadaria Bitterwind", -- alchemy trainer, Zephras Isle
}

-- Recipe difficulty colours (same as the Blizzard window)
D.DIFF_COLOR = {
    optimal = "ff8040",
    medium  = "ffff00",
    easy    = "40bf40",
    trivial = "808080",
}
D.DIFF_ORDER = { optimal = 1, medium = 2, easy = 3, trivial = 4 }
