---@diagnostic disable: undefined-global

local isInFFA = false
local currentFFAMap = nil
local currentFFAMapName = nil
local ffaSpawnCoords = nil
local ffaWeapons = {}
local ffaRespawning = false
local ffaCenterPoint = nil
local ffaZoneRadius = 0

---@param ped number
---@param weapons table
local function GiveFFAWeapons(ped, weapons)
    if not weapons then return end
    for _, w in ipairs(weapons) do
        local hash = GetHashKey(w.weapon)
        GiveWeaponToPed(ped, hash, w.ammo or 250, false, true)
    end
end

---@param ped number
local function RemoveFFAWeapons(ped)
    RemoveAllPedWeapons(ped, true)
end

RegisterNUICallback('joinFFA', function(data, cb)
    cb('ok')
    if not data or not data.mapId then return end
    if isInFFA then return end
    TriggerServerEvent('slang_core:joinFFA', data.mapId)
end)

RegisterNUICallback('leaveFFA', function(data, cb)
    cb('ok')
    if not isInFFA then return end
    TriggerServerEvent('slang_core:leaveFFA')
end)

RegisterNUICallback('requestFFACounts', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:requestFFACounts')
end)

RegisterNetEvent('slang_core:recv_ffaJoined')
AddEventHandler('slang_core:recv_ffaJoined', function(coords, mapId, mapName, weapons, centerPoint, radius)
    isInFFA = true
    currentFFAMap = mapId
    currentFFAMapName = mapName
    ffaSpawnCoords = coords
    ffaWeapons = weapons or {}
    ffaCenterPoint = centerPoint
    ffaZoneRadius = radius or 0

    if CloseMenu then CloseMenu() end

    SendNUIMessage({
        action = 'ffaJoined',
        mapId = mapId,
        mapName = mapName,
    })

    local ped = PlayerPedId()
    DoScreenFadeOut(500)
    Citizen.Wait(500)
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, true)
    if coords.heading then SetEntityHeading(ped, coords.heading) end
    SetEntityHealth(ped, 200)
    SetPedArmour(ped, 100)
    RemoveFFAWeapons(ped)
    GiveFFAWeapons(ped, ffaWeapons)
    Citizen.Wait(500)
    DoScreenFadeIn(500)
end)

RegisterNetEvent('slang_core:recv_ffaLeft')
AddEventHandler('slang_core:recv_ffaLeft', function(teleportCoords, savedWeapons)
    isInFFA = false
    currentFFAMap = nil
    currentFFAMapName = nil
    ffaSpawnCoords = nil
    ffaWeapons = {}
    ffaRespawning = false
    ffaCenterPoint = nil
    ffaZoneRadius = 0

    SendNUIMessage({ action = 'ffaLeft' })

    local ped = PlayerPedId()
    RemoveFFAWeapons(ped)

    if teleportCoords then
        DoScreenFadeOut(500)
        Citizen.Wait(500)
        SetEntityCoords(ped, teleportCoords.x, teleportCoords.y, teleportCoords.z, false, false, false, true)
        if teleportCoords.heading then SetEntityHeading(ped, teleportCoords.heading) end
        SetEntityHealth(ped, 200)
        SetPedArmour(ped, 100)
        if savedWeapons then
            for _, w in ipairs(savedWeapons) do
                local hash = GetHashKey(w.weapon)
                GiveWeaponToPed(ped, hash, w.ammo or 250, false, true)
            end
        end
        Citizen.Wait(500)
        DoScreenFadeIn(500)
    end

    local lp = exports['slx-core']:getLocalPlayer()
    if lp and lp.status then
        lp.status.is_dead = false
    end
    TriggerEvent('slx:respawnComplete')
end)

RegisterNetEvent('slang_core:recv_ffaCounts')
AddEventHandler('slang_core:recv_ffaCounts', function(counts)
    SendNUIMessage({
        action = 'ffaCounts',
        counts = counts,
    })
end)

RegisterNetEvent('slang_core:recv_ffaRespawn')
AddEventHandler('slang_core:recv_ffaRespawn', function(coords, weapons)
    if not isInFFA then return end
    ffaSpawnCoords = coords
    if weapons and #weapons > 0 then
        ffaWeapons = weapons
    end

    local lp = exports['slx-core']:getLocalPlayer()
    if lp and lp.status then
        lp.status.is_dead = false
    end

    local ped = PlayerPedId()
    DoScreenFadeOut(500)
    Citizen.Wait(500)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, coords.heading or 0.0, true, false)
    ped = PlayerPedId()
    SetEntityHealth(ped, 200)
    SetPedArmour(ped, 100)
    SetEntityInvincible(ped, false)
    FreezeEntityPosition(ped, false)
    ClearPedBloodDamage(ped)
    RemoveFFAWeapons(ped)
    GiveFFAWeapons(ped, ffaWeapons)
    Citizen.Wait(500)
    DoScreenFadeIn(500)
    ffaRespawning = false
end)

RegisterNetEvent('slx:playerDied')
AddEventHandler('slx:playerDied', function(killerServerId)
    if not isInFFA then return end
    if ffaRespawning then return end
    ffaRespawning = true

    local ped = PlayerPedId()
    SetPedToRagdoll(ped, 5000, 5000, 0, false, false, false)

    local timer = 5

    Citizen.CreateThread(function()
        while timer > 0 and isInFFA and ffaRespawning do
            DisableAllControlActions(0)
            EnableControlAction(0, 1, true)
            EnableControlAction(0, 2, true)

            SetTextFont(4)
            SetTextScale(0.0, 0.5)
            SetTextColour(220, 50, 50, 255)
            SetTextCentre(true)
            SetTextOutline()
            BeginTextCommandDisplayText('STRING')
            AddTextComponentSubstringPlayerName('~r~DU BIST GESTORBEN~s~\nRespawn in ' .. timer .. 's')
            EndTextCommandDisplayText(0.5, 0.45)

            Citizen.Wait(0)
        end
    end)

    Citizen.CreateThread(function()
        while timer > 0 and isInFFA and ffaRespawning do
            Citizen.Wait(1000)
            timer = timer - 1
        end

        if isInFFA and ffaRespawning then
            TriggerServerEvent('slang_core:requestFFArespawn')
        end
    end)
end)

RegisterNetEvent('slx:respawnComplete')
AddEventHandler('slx:respawnComplete', function()
    if not isInFFA or not ffaSpawnCoords then return end
    DoScreenFadeOut(500)
    Citizen.Wait(500)
    local ped = PlayerPedId()
    SetEntityCoords(ped, ffaSpawnCoords.x, ffaSpawnCoords.y, ffaSpawnCoords.z, false, false, false, true)
    if ffaSpawnCoords.heading then SetEntityHeading(ped, ffaSpawnCoords.heading) end
    RemoveFFAWeapons(ped)
    GiveFFAWeapons(ped, ffaWeapons)
    Citizen.Wait(500)
    DoScreenFadeIn(500)
end)

Citizen.CreateThread(function()
    while true do
        if isInFFA and ffaRespawning then
            local ped = PlayerPedId()
            if IsEntityDead(ped) then
                local coords = GetEntityCoords(ped)
                NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, GetEntityHeading(ped), true, false)
                ped = PlayerPedId()
                SetEntityHealth(ped, 1)
                SetEntityInvincible(ped, true)
                FreezeEntityPosition(ped, true)
            end
            Citizen.Wait(50)
        else
            Citizen.Wait(500)
        end
    end
end)

Citizen.CreateThread(function()
    while true do
        if isInFFA and ffaCenterPoint and ffaZoneRadius > 0 then
            DrawMarker(
                28,
                ffaCenterPoint.x, ffaCenterPoint.y, ffaCenterPoint.z,
                0, 0, 0,
                0, 0, 0,
                ffaZoneRadius * 2.0,
                ffaZoneRadius * 2.0,
                ffaZoneRadius * 2.0,
                255, 0, 0, 100,
                false, true, 2, false, nil, nil, false
            )
            Citizen.Wait(0)
        else
            Citizen.Wait(500)
        end
    end
end)

RegisterCommand('quitffa', function()
    if not isInFFA then
        exports['slang_core']:SendNotification('Du bist in keiner FFA Zone.', 'error', 3000)
        return
    end
    TriggerServerEvent('slang_core:leaveFFA')
end, false)

exports('IsInFFA', function()
    return isInFFA
end)

exports('GetFFAMap', function()
    return currentFFAMap
end)
