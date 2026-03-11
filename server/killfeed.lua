---@diagnostic disable: undefined-global

local killStreaks = {}
local STREAK_TIMEOUT = 15

local WEAPON_NAMES = {
    [GetHashKey('WEAPON_PISTOL')]         = 'Pistol',
    [GetHashKey('WEAPON_COMBATPISTOL')]   = 'Combat Pistol',
    [GetHashKey('WEAPON_APPISTOL')]       = 'AP Pistol',
    [GetHashKey('WEAPON_PISTOL50')]       = 'Pistol .50',
    [GetHashKey('WEAPON_SNSPISTOL')]      = 'SNS Pistol',
    [GetHashKey('WEAPON_HEAVYPISTOL')]    = 'Heavy Pistol',
    [GetHashKey('WEAPON_VINTAGEPISTOL')]  = 'Vintage Pistol',
    [GetHashKey('WEAPON_MARKSMANPISTOL')] = 'Marksman Pistol',
    [GetHashKey('WEAPON_REVOLVER')]       = 'Revolver',
    [GetHashKey('WEAPON_MICROSMG')]       = 'Micro SMG',
    [GetHashKey('WEAPON_SMG')]            = 'SMG',
    [GetHashKey('WEAPON_ASSAULTSMG')]     = 'Assault SMG',
    [GetHashKey('WEAPON_COMBATPDW')]      = 'Combat PDW',
    [GetHashKey('WEAPON_MACHINEPISTOL')]  = 'Machine Pistol',
    [GetHashKey('WEAPON_MINISMG')]        = 'Mini SMG',
    [GetHashKey('WEAPON_PUMPSHOTGUN')]    = 'Pump Shotgun',
    [GetHashKey('WEAPON_SAWNOFFSHOTGUN')] = 'Sawed-Off',
    [GetHashKey('WEAPON_ASSAULTSHOTGUN')] = 'Assault Shotgun',
    [GetHashKey('WEAPON_BULLPUPSHOTGUN')] = 'Bullpup Shotgun',
    [GetHashKey('WEAPON_HEAVYSHOTGUN')]   = 'Heavy Shotgun',
    [GetHashKey('WEAPON_DBSHOTGUN')]      = 'Double Barrel',
    [GetHashKey('WEAPON_ASSAULTRIFLE')]   = 'Assault Rifle',
    [GetHashKey('WEAPON_CARBINERIFLE')]   = 'Carbine Rifle',
    [GetHashKey('WEAPON_ADVANCEDRIFLE')]  = 'Advanced Rifle',
    [GetHashKey('WEAPON_SPECIALCARBINE')] = 'Special Carbine',
    [GetHashKey('WEAPON_BULLPUPRIFLE')]   = 'Bullpup Rifle',
    [GetHashKey('WEAPON_COMPACTRIFLE')]   = 'Compact Rifle',
    [GetHashKey('WEAPON_MG')]             = 'MG',
    [GetHashKey('WEAPON_COMBATMG')]       = 'Combat MG',
    [GetHashKey('WEAPON_GUSENBERG')]      = 'Gusenberg',
    [GetHashKey('WEAPON_SNIPERRIFLE')]    = 'Sniper Rifle',
    [GetHashKey('WEAPON_HEAVYSNIPER')]    = 'Heavy Sniper',
    [GetHashKey('WEAPON_MARKSMANRIFLE')]  = 'Marksman Rifle',
    [GetHashKey('WEAPON_MUSKET')]         = 'Musket',
    [GetHashKey('WEAPON_RPG')]            = 'RPG',
    [GetHashKey('WEAPON_GRENADELAUNCHER')] = 'Grenade Launcher',
    [GetHashKey('WEAPON_MINIGUN')]        = 'Minigun',
    [GetHashKey('WEAPON_GRENADE')]        = 'Grenade',
    [GetHashKey('WEAPON_MOLOTOV')]        = 'Molotov',
    [GetHashKey('WEAPON_STICKYBOMB')]     = 'Sticky Bomb',
    [GetHashKey('WEAPON_KNIFE')]          = 'Knife',
    [GetHashKey('WEAPON_BAT')]            = 'Bat',
    [GetHashKey('WEAPON_HAMMER')]         = 'Hammer',
    [GetHashKey('WEAPON_MACHETE')]        = 'Machete',
    [GetHashKey('WEAPON_SWITCHBLADE')]    = 'Switchblade',
    [GetHashKey('WEAPON_UNARMED')]        = 'Fist',
    [GetHashKey('WEAPON_DAGGER')]         = 'Dagger',
    [GetHashKey('WEAPON_HATCHET')]        = 'Hatchet',
    [GetHashKey('WEAPON_KNUCKLE')]        = 'Knuckle',
    [GetHashKey('WEAPON_STUNGUN')]        = 'Stun Gun',
    [GetHashKey('WEAPON_PETROLCAN')]      = 'Petrol Can',
    [GetHashKey('WEAPON_RUN_OVER_BY_CAR')] = 'Vehicle',
    [GetHashKey('WEAPON_FALL')]           = 'Fall',
    [GetHashKey('WEAPON_DROWNING')]       = 'Drowning',
    [GetHashKey('WEAPON_EXPLOSION')]      = 'Explosion',
    [GetHashKey('WEAPON_FIRE')]           = 'Fire',
}

---@param hash number|nil
---@return string
local function GetWeaponName(hash)
    if not hash then return 'Unknown' end
    return WEAPON_NAMES[hash] or 'Unknown'
end

---@param src number
local function ResetStreak(src)
    killStreaks[src] = nil
end

---@param src number
---@return number
local function IncrementStreak(src)
    local now = os.time()
    local data = killStreaks[src]

    if data and (now - data.lastKill) <= STREAK_TIMEOUT then
        data.count = data.count + 1
        data.lastKill = now
    else
        killStreaks[src] = { count = 1, lastKill = now }
    end

    return killStreaks[src].count
end

RegisterNetEvent('slx:playerDied')
AddEventHandler('slx:playerDied', function(killerServerId, weaponHash)
    local victimSrc  = source
    local victimName = GetPlayerName(victimSrc) or 'Unknown'
    local victimPed  = GetPlayerPed(victimSrc)

    local victimCoords = GetEntityCoords(victimPed)
    local vx = victimCoords[1]
    local vy = victimCoords[2]
    local vz = victimCoords[3]

    ResetStreak(victimSrc)

    local killerName = nil
    local streak = 0
    if killerServerId and killerServerId > 0 then
        killerName = GetPlayerName(killerServerId)
        streak = IncrementStreak(killerServerId)
    end

    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            local ped    = GetPlayerPed(pSrc)
            local coords = GetEntityCoords(ped)
            local dx = coords[1] - vx
            local dy = coords[2] - vy
            local dz = coords[3] - vz
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

            if dist <= 200.0 then
                TriggerClientEvent('slang_core:recv_killfeed', pSrc, {
                    killer = killerName,
                    victim = victimName,
                    streak = streak,
                    weapon = GetWeaponName(weaponHash),
                })
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    ResetStreak(src)
end)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(30000)
        for _, rawId in ipairs(GetPlayers()) do
            local pSrc = tonumber(rawId)
            if pSrc then
                local player = exports['slx-core']:GetPlayer(pSrc)
                if player then
                    TriggerClientEvent('slang_core:recv_statsSync', pSrc, player:GetKills() or 0, player:GetDeaths() or 0)
                end
            end
        end
    end
end)
