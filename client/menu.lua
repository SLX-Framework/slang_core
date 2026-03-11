---@diagnostic disable: undefined-global

local menuOpen = false
local spawnCooldown = false
local preferredSpawnId = GetResourceKvpString('slang_preferredSpawn') or nil

---@return table
local function GetShopItemsForNUI()
    if not SlangConfig or not SlangConfig.ShopItems then return {} end
    local items = {}
    for _, item in ipairs(SlangConfig.ShopItems) do
        items[#items + 1] = {
            id    = item.id,
            name  = item.name,
            price = item.price,
        }
    end
    return items
end

---@return table
local function GetSpawnPointsForNUI()
    if not SlangConfig or not SlangConfig.SpawnPoints then return {} end
    local points = {}
    for _, sp in ipairs(SlangConfig.SpawnPoints) do
        points[#points + 1] = {
            id = sp.id,
            name = sp.name,
            image = sp.image or '',
            locked = sp.locked,
            playerCount = 0,
        }
    end
    return points
end

---@return table
local function GetFFAMapsForNUI()
    if not SlangConfig or not SlangConfig.FFAMaps then return {} end
    local maps = {}
    for _, m in ipairs(SlangConfig.FFAMaps) do
        maps[#maps + 1] = {
            id    = m.id,
            name  = m.name,
            image = m.image or '',
        }
    end
    return maps
end

local function OpenMenu()
    if menuOpen then return end
    menuOpen = true

    local lp = exports['slx-core']:getLocalPlayer()
    local playerName = lp and (GetPlayerName(PlayerId())) or 'Spieler'
    local playerGroup = lp and lp.group and lp.group.label or 'User'
    local groupName = lp and lp.group and lp.group.name or 'user'

    local ownedWeapons = {}
    if lp and lp.weapons then
        for _, w in ipairs(lp.weapons) do
            if w.weapon then
                ownedWeapons[#ownedWeapons + 1] = w.weapon:upper()
            end
        end
    end

    SetNuiFocus(true, true)
    SendNUIMessage({
        action      = 'toggleMenu',
        visible     = true,
        playerName  = playerName,
        playerGroup = playerGroup,
        groupName   = groupName,
        money       = lp and lp.money or 0,
        spawnPoints = GetSpawnPointsForNUI(),
        shopItems   = GetShopItemsForNUI(),
        ffaMaps     = GetFFAMapsForNUI(),
        ownedWeapons = ownedWeapons,
        preferredSpawnId = preferredSpawnId,
    })
end

function CloseMenu()
    if not menuOpen then return end
    menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({
        action = 'toggleMenu',
        visible = false,
    })
end

RegisterNUICallback('closeMenu', function(data, cb)
    cb('ok')
    CloseMenu()
end)

RegisterNUICallback('spawnSelected', function(data, cb)
    cb('ok')
    if spawnCooldown then return end
    if not data or not data.spawnId then return end

    if data.spawnId ~= 'event_arena' then
        preferredSpawnId = data.spawnId
        SetResourceKvp('slang_preferredSpawn', data.spawnId)
    end

    spawnCooldown = true
    TriggerServerEvent('slang_core:requestSpawnTeleport', data.spawnId)

    Citizen.SetTimeout(3000, function()
        spawnCooldown = false
    end)
end)

exports('GetPreferredSpawnId', function()
    return preferredSpawnId
end)

RegisterNetEvent('slang_core:recv_spawnTeleport')
AddEventHandler('slang_core:recv_spawnTeleport', function(coords)
    if not coords then return end
    local ped = PlayerPedId()

    DoScreenFadeOut(500)
    Citizen.Wait(500)

    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, true)
    if coords.heading then
        SetEntityHeading(ped, coords.heading)
    end

    Citizen.Wait(500)
    DoScreenFadeIn(500)
end)

RegisterNetEvent('slang_core:recv_spawnCounts')
AddEventHandler('slang_core:recv_spawnCounts', function(counts)
    if menuOpen then
        SendNUIMessage({
            action = 'updateSpawnCounts',
            counts = counts,
        })
    end
end)

RegisterNUICallback('purchaseItem', function(data, cb)
    cb('ok')
    if not data or not data.itemId then return end
    TriggerServerEvent('slang_core:purchaseItem', data.itemId)
end)

RegisterNetEvent('slang_core:recv_purchaseResult')
AddEventHandler('slang_core:recv_purchaseResult', function(success, payload)
    if success and type(payload) == 'table' then
        SendNUIMessage({
            action     = 'purchaseResult',
            success    = true,
            itemId     = payload.id,
            newMoney   = payload.money,
        })
    else
        SendNUIMessage({
            action  = 'purchaseResult',
            success = false,
            reason  = type(payload) == 'string' and payload or 'Fehler.',
        })
    end
end)

RegisterNetEvent('slang_core:recv_spawnLocks')
AddEventHandler('slang_core:recv_spawnLocks', function(locks)
    SendNUIMessage({
        action = 'updateSpawnLocks',
        locks = locks,
    })
end)

RegisterNUICallback('requestLeaderboard', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:requestLeaderboard')
end)

RegisterNetEvent('slang_core:recv_leaderboard')
AddEventHandler('slang_core:recv_leaderboard', function(leaderboard)
    SendNUIMessage({
        action = 'leaderboardData',
        data = leaderboard or {},
    })
end)

RegisterCommand('+openmenu', function()
    if not exports['slx-core']:isPlayerLoaded() then return end
    if exports['slang_core']:IsInFFA() then
        exports['slang_core']:SendNotification('Benutze /quitffa um die FFA Zone zu verlassen.', 'error', 3000)
        return
    end
    if menuOpen then
        CloseMenu()
    else
        OpenMenu()
    end
end, false)

RegisterCommand('-openmenu', function() end, false)

RegisterKeyMapping('+openmenu', 'Spawn Menu oeffnen', 'keyboard', 'F3')
