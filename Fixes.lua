-- Fieldkit [Forever] - corrections from the game (11 Dec 2026, Andreas)
-- ForeverDB still has Classic values for many trainer recipes. These come from what Forever's
-- trainers and the profession window really showed. Written by tools/build_fixes.py from
-- FieldkitDB.learnSeen and FieldkitDB.colorSeen; a rebuilt RecipeData.lua does not touch it.
-- learn = skill to learn (orange starts there too), y / g / gr = yellow, green, grey from.
-- License: GPL-3.0-or-later

local ADDON, ns = ...

ns.Fixes = {
    alchemy = {
        [2329] = { learn = 15 },
        [2331] = { learn = 25 },
        [2332] = { learn = 40 },
        [2334] = { learn = 50 },
        [3170] = { learn = 15 },
        [3171] = { learn = 90 },
        [3173] = { learn = 120 },
        [3176] = { learn = 125 },
        [3177] = { learn = 130 },
        [4508] = { learn = 1 },
        [7179] = { learn = 90 },
        [7836] = { learn = 80 },
        [7837] = { learn = 130 },
        [7841] = { learn = 100 },
        [7845] = { learn = 140 },
        [1230564] = { learn = 20 },
        [1231583] = { learn = 270 },
        [1244645] = { learn = 55 },
        [1244646] = { learn = 110 },
        [1244647] = { learn = 155 },
        [1244648] = { learn = 215 },
        [1249630] = { learn = 40 },
        [1249631] = { learn = 120 },
        [1249633] = { learn = 40 },
    },
    blacksmithing = {
        [2661] = { learn = 30 },
        [2662] = { learn = 15 },
        [2665] = { learn = 40 },
        [2666] = { learn = 45 },
        [2737] = { learn = 15 },
        [2738] = { learn = 20 },
        [2739] = { learn = 25 },
        [3116] = { learn = 40 },
        [3293] = { learn = 30 },
        [3294] = { learn = 45 },
        [3319] = { learn = 20 },
        [3320] = { learn = 25 },
        [3323] = { learn = 35 },
        [3324] = { learn = 35 },
        [3326] = { learn = 50 },
        [7408] = { learn = 40 },
        [8880] = { learn = 25 },
        [9983] = { learn = 25 },
        [1230171] = { learn = 20 },
        [1252229] = { learn = 35 },
        [1252230] = { learn = 35 },
        [1252231] = { learn = 35 },
    },
    cooking = {
        [2539] = { learn = 10 },
        [2541] = { learn = 50 },
        [2544] = { learn = 75 },
        [2546] = { learn = 80 },
        [6499] = { learn = 50 },
        [6500] = { learn = 125 },
        [21175] = { learn = 200 },
    },
    engineering = {
        [3922] = { learn = 30 },
        [3923] = { learn = 30 },
        [3924] = { learn = 50 },
        [3925] = { learn = 50 },
        [3926] = { learn = 65 },
        [3929] = { learn = 75 },
        [3930] = { learn = 75 },
        [3931] = { learn = 75 },
        [3977] = { learn = 60 },
        [7430] = { learn = 50 },
        [1230656] = { learn = 20 },
    },
    firstaid = {
        [3276] = { learn = 40 },
        [3277] = { learn = 80 },
        [3278] = { learn = 115 },
        [7928] = { learn = 150 },
        [7934] = { learn = 80 },
        [1230117] = { learn = 20 },
        [1244431] = { learn = 1 },
        [1244432] = { learn = 55 },
        [1244433] = { learn = 110 },
        [1259342] = { learn = 90 },
        [1259347] = { learn = 120 },
    },
    herbalism = {
        [1229705] = { learn = 20 },
    },
    leatherworking = {
        [2153] = { learn = 15 },
        [2159] = { learn = 50 },
        [2160] = { learn = 35 },
        [2161] = { learn = 50 },
        [2162] = { learn = 40 },
        [2165] = { learn = 75 },
        [2166] = { learn = 95 },
        [2167] = { learn = 75 },
        [2168] = { learn = 85 },
        [3753] = { learn = 25 },
        [3756] = { learn = 40 },
        [3759] = { learn = 50 },
        [3760] = { learn = 125 },
        [3761] = { learn = 60 },
        [3763] = { learn = 55 },
        [3764] = { learn = 120 },
        [3766] = { learn = 100 },
        [3768] = { learn = 105 },
        [3770] = { learn = 110 },
        [3780] = { learn = 125 },
        [3816] = { learn = 30 },
        [3817] = { learn = 75 },
        [3818] = { learn = 125 },
        [7135] = { learn = 90 },
        [9060] = { learn = 25 },
        [9062] = { learn = 25 },
        [9065] = { learn = 45 },
        [9068] = { learn = 70 },
        [9074] = { learn = 95 },
        [9193] = { learn = 125 },
        [9194] = { learn = 125 },
        [20648] = { learn = 75 },
        [20649] = { learn = 125 },
        [1229432] = { learn = 20 },
        [1255075] = { learn = 150 },
        [1255076] = { learn = 150 },
        [1255077] = { learn = 150 },
        [1255078] = { learn = 150 },
        [1255079] = { learn = 150 },
        [1255080] = { learn = 150 },
        [1255081] = { learn = 150 },
        [1255143] = { learn = 35 },
        [1255144] = { learn = 35 },
        [1255145] = { learn = 35 },
        [1255146] = { learn = 35 },
    },
    mining = {
        [3304] = { learn = 65 },
        [1249637] = { learn = 275 },
    },
}

-- applied right away, before Core.lua: recipe data and trainer data
do
    local RD = ns.RecipeData and ns.RecipeData.profs or {}
    local TD = ns.TrainerData and ns.TrainerData.profs or {}
    for key, list in pairs(ns.Fixes) do
        local data = RD[key]
        for id, f in pairs(list) do
            local e = data and data[id]
            if e then
                if f.learn then
                    e[9] = f.learn
                    if not e[5] or e[5] > f.learn then e[5] = f.learn end
                end
                if f.y then e[6] = f.y end
                if f.g then e[7] = f.g end
                if f.gr then e[8] = f.gr end
                if e[5] and e[6] and e[6] < e[5] then e[6] = e[5] end
                if e[6] and e[7] and e[7] < e[6] then e[7] = e[6] end
                if e[7] and e[8] and e[8] < e[7] then e[8] = e[7] end
            end
        end
        for _, r in ipairs(TD[key] and TD[key].recipes or {}) do
            local f = list[r[1]]
            if f and f.learn then r[2] = f.learn; r[10] = nil end
        end
    end
end
