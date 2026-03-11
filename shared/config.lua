-- slang_core Configuration
-- All settings for the unified UI resource (HUD + Spawn Menu + Shop)

SlangConfig = SlangConfig or {}


-- ============================================================
-- Command Permissions — minimum SLX group required
-- Console (rcon) always has full access regardless.
-- Available groups: user, mod, admin, superadmin
-- ============================================================
SlangConfig.CommandPermissions = {
    lockspawn   = 'admin',
    unlockspawn = 'admin',
}

-- ============================================================
-- Shop Items — weapons sold in the F3 shop tab
-- id:    FiveM weapon hash name (WEAPON_xxx)
-- name:  Display name shown in the shop
-- price: Cost in in-game money
-- ============================================================
SlangConfig.ShopItems = {
    { id = 'WEAPON_PISTOL',        name = 'Pistol',          price = 500  },
    { id = 'WEAPON_PISTOL50',      name = 'Pistol .50',      price = 1500 },
    { id = 'WEAPON_SNSPISTOL',     name = 'SNS Pistol',      price = 750  },
    { id = 'WEAPON_HEAVYPISTOL',   name = 'Heavy Pistol',    price = 2000 },
    { id = 'WEAPON_VINTAGEPISTOL', name = 'Vintage Pistol',  price = 1000 },
    { id = 'WEAPON_APPISTOL',      name = 'AP Pistol',       price = 2500 },
    { id = 'WEAPON_REVOLVER',      name = 'Revolver',        price = 3000 },
    { id = 'WEAPON_REVOLVER_MK2',  name = 'Revolver Mk II',  price = 4500 },
}

-- ============================================================
-- Spawn Points — configurable teleport locations for F3 menu
-- locked: server-wide lock state (can be toggled by admin commands)
-- image: filename in slang_core/html/img/ (optional)
-- ============================================================
-- ============================================================
-- FFA Maps — Free-For-All arenas accessible via F3 menu
-- ============================================================
SlangConfig.FFAMaps = {
    {
        id          = 'rooftop',
        name        = 'Rooftop',
        image       = 'https://slang-service.org/images/FFA/rooftop.png',
        maxPlayers  = 50,
        centerPoint = { x = 102.0, y = -871.0, z = 134.77 },
        radius      = 50.0,
        customOnly  = false,
        weapons = {
            { weapon = 'WEAPON_PISTOL',     ammo = 250 },
            { weapon = 'WEAPON_PISTOL_MK2', ammo = 250 },
            { weapon = 'WEAPON_PISTOL50',   ammo = 250 },
        },
        spawnPoints = {
            { x = 119.3637, y = -877.3130, z = 134.7702, heading = 0.0 },
            { x = 100.0218, y = -881.6677, z = 134.7702, heading = 0.0 },
            { x = 85.2107,  y = -866.3642, z = 134.7702, heading = 0.0 },
            { x = 101.8596, y = -861.3414, z = 134.7702, heading = 0.0 },
            { x = 113.5917, y = -865.1989, z = 134.7702, heading = 0.0 },
        },
    },
    {
        id          = 'marktplatz',
        name        = 'Marktplatz',
        image       = 'https://slang-service.org/images/FFA/marktplatz.png',
        maxPlayers  = 50,
        centerPoint = { x = 390.0, y = -345.0, z = 47.0 },
        radius      = 50.0,
        weapons = {
            { weapon = 'WEAPON_PISTOL',     ammo = 250 },
            { weapon = 'WEAPON_PISTOL_MK2', ammo = 250 },
        },
        spawnPoints = {
            { x = 361.6491, y = -321.5237, z = 46.72794, heading = 0.0 },
            { x = 360.1085, y = -326.1155, z = 46.70325, heading = 0.0 },
            { x = 351.4258, y = -355.2146, z = 46.30766, heading = 0.0 },
            { x = 377.9591, y = -373.5666, z = 46.91532, heading = 0.0 },
            { x = 402.2596, y = -342.3023, z = 46.94073, heading = 0.0 },
            { x = 432.7195, y = -328.4716, z = 47.15316, heading = 0.0 },
            { x = 390.7364, y = -336.8633, z = 46.83396, heading = 0.0 },
        },
    },
    {
        id          = 'trailerpark',
        name        = 'Trailer Park',
        image       = 'https://slang-service.org/images/FFA/trailerpark.png',
        maxPlayers  = 50,
        centerPoint = { x = 70.0, y = 3670.0, z = 40.0 },
        radius      = 100.0,
        weapons = {
            { weapon = 'WEAPON_PISTOL',     ammo = 250 },
            { weapon = 'WEAPON_PISTOL_MK2', ammo = 250 },
            { weapon = 'WEAPON_PISTOL50',   ammo = 250 },
        },
        spawnPoints = {
            { x = 99.7680,  y = 3749.3391, z = 39.7392, heading = 0.0 },
            { x = 114.1010, y = 3701.4697, z = 39.7549, heading = 0.0 },
            { x = 106.4982, y = 3674.2947, z = 39.7549, heading = 0.0 },
            { x = 95.0288,  y = 3655.3994, z = 39.8492, heading = 0.0 },
            { x = 82.0899,  y = 3598.5276, z = 39.7199, heading = 0.0 },
            { x = 30.6081,  y = 3634.3154, z = 39.9283, heading = 0.0 },
            { x = 19.5420,  y = 3652.0432, z = 40.1590, heading = 0.0 },
            { x = 23.1219,  y = 3672.7617, z = 39.7550, heading = 0.0 },
            { x = 68.2723,  y = 3686.2888, z = 39.8343, heading = 0.0 },
        },
    },
    {
        id          = 'windfarm',
        name        = 'Wind Farm',
        image       = 'https://slang-service.org/images/FFA/windfarm.png',
        maxPlayers  = 50,
        centerPoint = { x = 2200.0, y = 2100.0, z = 110.0 },
        radius      = 200.0,
        weapons = {
            { weapon = 'WEAPON_PISTOL',     ammo = 250 },
            { weapon = 'WEAPON_PISTOL_MK2', ammo = 250 },
            { weapon = 'WEAPON_PISTOL50',   ammo = 250 },
        },
        spawnPoints = {
            { x = 2281.3462, y = 1992.7847, z = 131.9557, heading = 0.0 },
            { x = 1999.6949, y = 2213.1440, z = 104.0783, heading = 0.0 },
            { x = 2148.3489, y = 2348.7290, z = 109.2150, heading = 0.0 },
            { x = 2357.6023, y = 2230.6086, z = 99.3670,  heading = 0.0 },
            { x = 2211.0371, y = 1835.2241, z = 107.6008, heading = 0.0 },
            { x = 2297.3843, y = 1951.1299, z = 129.4544, heading = 0.0 },
            { x = 2205.4756, y = 2094.4338, z = 129.0556, heading = 0.0 },
            { x = 2094.9941, y = 2155.9802, z = 109.9514, heading = 0.0 },
            { x = 2112.9187, y = 1940.7698, z = 93.6466,  heading = 0.0 },
        },
    },
    {
        id          = 'wurfelpark',
        name        = 'Würfelpark',
        image       = 'https://slang-service.org/images/FFA/wurfelpark.png',
        maxPlayers  = 50,
        centerPoint = { x = 195.0, y = -935.0, z = 30.0 },
        radius      = 90.0,
        weapons = {
            { weapon = 'WEAPON_PISTOL',     ammo = 250 },
            { weapon = 'WEAPON_PISTOL_MK2', ammo = 250 },
            { weapon = 'WEAPON_PISTOL50',   ammo = 250 },
        },
        spawnPoints = {
            { x = 241.2924, y = -864.0562, z = 29.6992, heading = 0.0 },
            { x = 207.5222, y = -1017.8266, z = 29.3017, heading = 0.0 },
            { x = 129.9919, y = -988.8824, z = 29.3240, heading = 0.0 },
            { x = 188.1863, y = -846.6290, z = 31.0459, heading = 0.0 },
            { x = 233.1938, y = -957.1852, z = 29.3196, heading = 0.0 },
            { x = 197.3925, y = -994.8069, z = 29.4975, heading = 0.0 },
        },
    },
    {
        id          = 'observatorium',
        name        = 'Observatorium',
        image       = 'https://slang-service.org/images/FFA/observatorium.png',
        maxPlayers  = 50,
        centerPoint = { x = -435.0, y = 1130.0, z = 325.85 },
        radius      = 75.0,
        weapons = {
            { weapon = 'WEAPON_PISTOL',     ammo = 250 },
            { weapon = 'WEAPON_PISTOL_MK2', ammo = 250 },
            { weapon = 'WEAPON_PISTOL50',   ammo = 250 },
        },
        spawnPoints = {
            { x = -459.5130, y = 1136.9236, z = 325.9046, heading = 0.0 },
            { x = -443.6592, y = 1165.4938, z = 325.8951, heading = 0.0 },
            { x = -398.9598, y = 1166.6704, z = 325.9259, heading = 0.0 },
            { x = -409.7194, y = 1122.1991, z = 325.9017, heading = 0.0 },
            { x = -425.5923, y = 1122.7085, z = 325.8542, heading = 0.0 },
            { x = -475.0924, y = 1118.7698, z = 325.8542, heading = 0.0 },
            { x = -384.7459, y = 1098.6880, z = 325.4671, heading = 0.0 },
        },
    },
    {
        id          = 'baustelle',
        name        = 'Baustelle',
        image       = 'https://slang-service.org/images/FFA/baustelle.png',
        maxPlayers  = 50,
        centerPoint = { x = -150.0, y = -975.0, z = 260.0 },
        radius      = 40.0,
        weapons = {
            { weapon = 'WEAPON_PISTOL',     ammo = 250 },
            { weapon = 'WEAPON_PISTOL_MK2', ammo = 250 },
            { weapon = 'WEAPON_PISTOL50',   ammo = 250 },
        },
        spawnPoints = {
            { x = -187.3670, y = -1009.7838, z = 254.3519, heading = 0.0 },
            { x = -179.5018, y = -988.1622,  z = 254.3519, heading = 0.0 },
            { x = -146.6667, y = -1000.6556, z = 254.3519, heading = 0.0 },
            { x = -153.0610, y = -1021.7515, z = 254.3519, heading = 0.0 },
            { x = -135.7134, y = -961.6710,  z = 254.1314, heading = 0.0 },
            { x = -152.6705, y = -945.1419,  z = 254.1313, heading = 0.0 },
            { x = -143.2633, y = -973.8133,  z = 259.1324, heading = 0.0 },
            { x = -142.9988, y = -973.9531,  z = 264.1341, heading = 0.0 },
            { x = -164.6171, y = -973.5043,  z = 269.2277, heading = 0.0 },
            { x = -153.1546, y = -942.5316,  z = 269.1353, heading = 0.0 },
            { x = -137.5565, y = -946.6414,  z = 269.1349, heading = 0.0 },
            { x = -142.8841, y = -980.3893,  z = 269.1349, heading = 0.0 },
        },
    },
}

SlangConfig.SpawnPoints = {
    {
        id       = 'legion_square',
        name     = 'LEGION SQUARE',
        coords   = { x = -269.4, y = -955.3, z = 31.2, heading = 205.0 },
        image    = 'legion.jpg',
        locked   = false,
    },
    {
        id       = 'army_base',
        name     = 'ARMY BASE',
        coords   = { x = -2254.0669, y = 3250.7507, z = 32.8102, heading = 63.7068 },
        image    = 'army.jpg',
        locked   = false,
    },
    {
        id       = 'airport',
        name     = 'AIRPORT',
        coords   = { x = -1034.6, y = -2733.6, z = 13.8, heading = 326.0 },
        image    = 'airport.jpg',
        locked   = false,
    },
    {
        id       = 'sandy_shores',
        name     = 'SANDY SHORES',
        coords   = { x = 1848.7, y = 3694.0, z = 34.3, heading = 218.0 },
        image    = 'sandy.jpg',
        locked   = false,
    },
}
