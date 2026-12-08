-- Fieldkit [Forever] - which materials can be gathered or bought from vendors (0.4.0)
-- Classic item IDs. Gathering skill is what you need to gather it at all.
-- Leather depends on the level of the animal, so its values are rough.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

-- item ID -> { profession key, skill needed }
ns.GATHER = {
    -- Mining: ore
    [2770] = { "mining", 1 },     -- Copper Ore
    [2771] = { "mining", 65 },    -- Tin Ore
    [2775] = { "mining", 75 },    -- Silver Ore
    [2772] = { "mining", 125 },   -- Iron Ore
    [2776] = { "mining", 155 },   -- Gold Ore
    [3858] = { "mining", 175 },   -- Mithril Ore
    [7911] = { "mining", 230 },   -- Truesilver Ore
    [11370] = { "mining", 230 },  -- Dark Iron Ore
    [10620] = { "mining", 245 },  -- Thorium Ore
    -- Mining: stone
    [2835] = { "mining", 1 },     -- Rough Stone
    [2836] = { "mining", 65 },    -- Coarse Stone
    [2838] = { "mining", 125 },   -- Heavy Stone
    [7912] = { "mining", 175 },   -- Solid Stone
    [12365] = { "mining", 245 },  -- Dense Stone
    -- Mining: gems (from the same veins)
    [774] = { "mining", 1 },      -- Malachite
    [818] = { "mining", 1 },      -- Tigerseye
    [1210] = { "mining", 65 },    -- Shadowgem
    [1705] = { "mining", 75 },    -- Lesser Moonstone
    [1206] = { "mining", 125 },   -- Moss Agate
    [1529] = { "mining", 125 },   -- Jade
    [3864] = { "mining", 155 },   -- Citrine
    [7909] = { "mining", 175 },   -- Aquamarine
    [7910] = { "mining", 230 },   -- Star Ruby
    -- Herbalism
    [2447] = { "herbalism", 1 },    -- Peacebloom
    [765] = { "herbalism", 1 },     -- Silverleaf
    [2449] = { "herbalism", 15 },   -- Earthroot
    [785] = { "herbalism", 50 },    -- Mageroyal
    [2450] = { "herbalism", 70 },   -- Briarthorn
    [3820] = { "herbalism", 85 },   -- Stranglekelp
    [2453] = { "herbalism", 100 },  -- Bruiseweed
    [3355] = { "herbalism", 115 },  -- Wild Steelbloom
    [3369] = { "herbalism", 120 },  -- Grave Moss
    [3356] = { "herbalism", 125 },  -- Kingsblood
    [3357] = { "herbalism", 150 },  -- Liferoot
    [3818] = { "herbalism", 160 },  -- Fadeleaf
    [3821] = { "herbalism", 170 },  -- Goldthorn
    [3358] = { "herbalism", 185 },  -- Khadgar's Whisker
    [3819] = { "herbalism", 195 },  -- Wintersbite
    [4625] = { "herbalism", 205 },  -- Firebloom
    [8831] = { "herbalism", 210 },  -- Purple Lotus
    [8836] = { "herbalism", 220 },  -- Arthas' Tears
    [8838] = { "herbalism", 230 },  -- Sungrass
    [8839] = { "herbalism", 235 },  -- Blindweed
    [8845] = { "herbalism", 245 },  -- Ghost Mushroom
    [8846] = { "herbalism", 250 },  -- Gromsblood
    [13464] = { "herbalism", 260 }, -- Golden Sansam
    [13463] = { "herbalism", 270 }, -- Dreamfoil
    [13465] = { "herbalism", 280 }, -- Mountain Silversage
    [13466] = { "herbalism", 285 }, -- Plaguebloom
    [13467] = { "herbalism", 290 }, -- Icecap
    [13468] = { "herbalism", 300 }, -- Black Lotus
    -- Skinning (rough values)
    [2934] = { "skinning", 1 },     -- Ruined Leather Scraps
    [2318] = { "skinning", 1 },     -- Light Leather
    [783] = { "skinning", 1 },      -- Light Hide
    [2319] = { "skinning", 75 },    -- Medium Leather
    [4232] = { "skinning", 75 },    -- Medium Hide
    [4234] = { "skinning", 125 },   -- Heavy Leather
    [4235] = { "skinning", 125 },   -- Heavy Hide
    [4304] = { "skinning", 175 },   -- Thick Leather
    [8169] = { "skinning", 175 },   -- Thick Hide
    [8170] = { "skinning", 225 },   -- Rugged Leather
    [8171] = { "skinning", 225 },   -- Rugged Hide
    -- Fishing (8 Dec 2026): raw fish and fishing materials. The skill is rough: it depends
    -- on the water you fish in, not on the fish.
    [6291] = { "fishing", 1 },    -- Raw Brilliant Smallfish
    [6303] = { "fishing", 1 },    -- Raw Slitherskin Mackerel
    [6317] = { "fishing", 1 },    -- Raw Loch Frenzy
    [6289] = { "fishing", 1 },    -- Raw Longjaw Mud Snapper
    [6361] = { "fishing", 1 },    -- Raw Rainbow Fin Albacore
    [6522] = { "fishing", 50 },   -- Deviate Fish
    [6308] = { "fishing", 55 },   -- Raw Bristle Whisker Catfish
    [21071] = { "fishing", 55 },  -- Raw Sagefish
    [6358] = { "fishing", 75 },   -- Oily Blackmouth
    [6362] = { "fishing", 100 },  -- Raw Rockscale Cod
    [6359] = { "fishing", 100 },  -- Firefin Snapper
    [8365] = { "fishing", 130 },  -- Raw Mithril Head Trout
    [4603] = { "fishing", 130 },  -- Raw Spotted Yellowtail
    [21153] = { "fishing", 130 }, -- Raw Greater Sagefish
    [13422] = { "fishing", 175 }, -- Stonescale Eel
    [13754] = { "fishing", 180 }, -- Raw Glossy Mightfish
    [13758] = { "fishing", 180 }, -- Raw Redgill
    [13755] = { "fishing", 180 }, -- Raw Winter Squid
    [13756] = { "fishing", 180 }, -- Raw Summer Bass
    [8959] = { "fishing", 205 },  -- Raw Spinefin Halibut
    [13759] = { "fishing", 205 }, -- Raw Nightfin Snapper
    [13760] = { "fishing", 205 }, -- Raw Sunscale Salmon
    [13888] = { "fishing", 205 }, -- Darkclaw Lobster
    [13889] = { "fishing", 225 }, -- Raw Whitescale Salmon
    [13893] = { "fishing", 225 }, -- Large Raw Mightfish
    [13890] = { "fishing", 225 }, -- Raw Plated Armorfish
}

-- Items vendors sell (Fieldkit also learns more at every vendor visit)
ns.VENDOR = {}
for _, id in ipairs({
    2320, 2321, 4291, 8343, 14341,          -- Coarse, Fine, Silken, Heavy Silken, Rune Thread
    2880, 3466,                             -- Weak Flux, Strong Flux
    3371, 3372, 8925, 18256,                -- Empty, Leaded, Crystal, Imbued Vial
    2678, 2692, 3713,                       -- Mild Spices, Hot Spices, Soothing Spices
    159, 1179,                              -- Refreshing Spring Water, Ice Cold Milk
    2324, 2325, 2604, 2605, 4340, 4341, 4342, 6260, 6261, 10290, -- Bleach and dyes
    4289, 8150,                             -- Salt, Deeprock Salt
    6217, 6218,                             -- Copper Rod, Runed Copper Rod
    4399, 4400,                             -- Wooden Stock, Heavy Stock
    3857,                                   -- Coal
    4470,                                   -- Simple Wood
    7005, 2901,                             -- Skinning Knife, Mining Pick
    5956,                                   -- Blacksmith Hammer
    10647, 10648,                           -- Engineer's Ink, Blank Parchment
    17020, 17194, 17196,                    -- Arcane Powder, Holiday Spices, Holiday Spirits
}) do
    ns.VENDOR[id] = true
end
