---@diagnostic disable: undefined-global

local lootdropBlip = nil
local lootdropActive = false
local lootdropCoords = nil
local lootdropMyProgress = 0

local arenaActive = false
local arenaCoords = nil
local arenaRadius = 30
local arenaFighters = {}
local arenaFightActive = false
local isInArenaZone = false

exports('IsInArena', function()
    return isInArenaZone
end)

RegisterNUICallback('startLootdrop', function(data, cb)
    cb('ok')
    if not data then return end
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    TriggerServerEvent('slang_core:startLootdrop', {
        x = coords.x,
        y = coords.y,
        z = coords.z,
    }, data.duration or 60, data.rewardType or 'money', data.rewardData or {})
end)

RegisterNUICallback('stopLootdrop', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:stopLootdrop')
end)

RegisterNUICallback('startArena', function(data, cb)
    cb('ok')
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    TriggerServerEvent('slang_core:startArena', {
        x = coords.x,
        y = coords.y,
        z = coords.z,
    }, data.radius or 30)
end)

RegisterNUICallback('stopArena', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:stopArena')
end)

RegisterNUICallback('joinArena', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:joinArena')
end)

RegisterNUICallback('selectFighters', function(data, cb)
    cb('ok')
    if not data or not data.src1 or not data.src2 then return end
    TriggerServerEvent('slang_core:selectFighters', data.src1, data.src2)
end)

RegisterNUICallback('startFight', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:startFight')
end)

RegisterNUICallback('requestArenaPlayers', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:requestArenaPlayers')
end)

RegisterNUICallback('requestArenaHistory', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:requestArenaHistory')
end)

RegisterNetEvent('slang_core:recv_arenaHistory')
AddEventHandler('slang_core:recv_arenaHistory', function(history)
    SendNUIMessage({
        action = 'arenaHistory',
        history = history or {},
    })
end)

RegisterNetEvent('slang_core:recv_lootdropStarted')
AddEventHandler('slang_core:recv_lootdropStarted', function(data)
    lootdropActive = true
    lootdropCoords = data.coords
    lootdropMyProgress = 0

    if lootdropBlip and DoesBlipExist(lootdropBlip) then
        RemoveBlip(lootdropBlip)
    end

    lootdropBlip = AddBlipForCoord(data.coords.x, data.coords.y, data.coords.z)
    SetBlipSprite(lootdropBlip, 164)
    SetBlipScale(lootdropBlip, 1.2)
    SetBlipColour(lootdropBlip, 1)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName('LOOTDROP')
    EndTextCommandSetBlipName(lootdropBlip)

    SendNUIMessage({
        action = 'lootdropStarted',
        coords = data.coords,
        duration = data.duration,
    })

    exports['slang_core']:ShowAnnounce('Ein LOOTDROP ist erschienen! Schau auf die Karte!', 8000)
end)

RegisterNetEvent('slang_core:recv_lootdropProgress')
AddEventHandler('slang_core:recv_lootdropProgress', function(progress)
    lootdropMyProgress = progress or 0
    SendNUIMessage({
        action = 'lootdropProgress',
        progress = progress,
    })
end)

RegisterNetEvent('slang_core:recv_lootdropPlayers')
AddEventHandler('slang_core:recv_lootdropPlayers', function(players)
    SendNUIMessage({
        action = 'lootdropPlayers',
        players = players or {},
    })
end)

RegisterNetEvent('slang_core:recv_lootdropWon')
AddEventHandler('slang_core:recv_lootdropWon', function(winnerName)
    lootdropActive = false
    lootdropCoords = nil
    lootdropMyProgress = 0

    if lootdropBlip and DoesBlipExist(lootdropBlip) then
        RemoveBlip(lootdropBlip)
        lootdropBlip = nil
    end

    SendNUIMessage({ action = 'lootdropStopped' })

    exports['slang_core']:ShowAnnounce(winnerName .. ' hat den Lootdrop gewonnen!', 6000)
end)

RegisterNetEvent('slang_core:recv_lootdropStopped')
AddEventHandler('slang_core:recv_lootdropStopped', function()
    lootdropActive = false
    lootdropCoords = nil
    lootdropMyProgress = 0

    if lootdropBlip and DoesBlipExist(lootdropBlip) then
        RemoveBlip(lootdropBlip)
        lootdropBlip = nil
    end

    SendNUIMessage({ action = 'lootdropStopped' })
end)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        if lootdropActive and lootdropCoords then
            DrawMarker(
                1,
                lootdropCoords.x, lootdropCoords.y, lootdropCoords.z - 1.0,
                0.0, 0.0, 0.0,
                0.0, 0.0, 0.0,
                10.0, 10.0, 30.0,
                220, 50, 50, 80,
                false, false, 2, false, nil, nil, false
            )

            local ped = PlayerPedId()
            local myCoords = GetEntityCoords(ped)
            local dx = myCoords.x - lootdropCoords.x
            local dy = myCoords.y - lootdropCoords.y
            local dz = myCoords.z - lootdropCoords.z
            local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

            if dist <= 15.0 and lootdropMyProgress > 0 then
                SetTextFont(4)
                SetTextScale(0.0, 0.4)
                SetTextColour(220, 50, 50, 255)
                SetTextCentre(true)
                SetTextOutline()
                BeginTextCommandDisplayText('STRING')
                AddTextComponentSubstringPlayerName('LOOTDROP: ' .. lootdropMyProgress .. '%')
                EndTextCommandDisplayText(0.5, 0.9)
            end
        else
            Citizen.Wait(500)
        end
    end
end)

RegisterNetEvent('slang_core:recv_arenaStarted')
AddEventHandler('slang_core:recv_arenaStarted', function(data)
    arenaActive = true
    arenaCoords = data.coords
    arenaRadius = data.radius or 30
    arenaFighters = {}

    SendNUIMessage({
        action = 'arenaStarted',
        coords = data.coords,
        radius = data.radius,
    })

    SendNUIMessage({
        action = 'addEventSpawn',
        spawn = {
            id = 'event_arena',
            name = 'EVENT',
            image = '',
            locked = false,
            playerCount = 0,
        },
    })

    exports['slang_core']:ShowAnnounce('Eine 1v1 Arena wurde gestartet!', 6000)
end)

RegisterNetEvent('slang_core:recv_arenaStopped')
AddEventHandler('slang_core:recv_arenaStopped', function()
    arenaActive = false
    arenaCoords = nil
    arenaFighters = {}
    arenaFightActive = false
    isInArenaZone = false

    SendNUIMessage({ action = 'arenaStopped' })
    SendNUIMessage({ action = 'removeEventSpawn', spawnId = 'event_arena' })
end)

RegisterNetEvent('slang_core:recv_arenaKicked')
AddEventHandler('slang_core:recv_arenaKicked', function()
    isInArenaZone = false
    arenaFighters = {}
    arenaFightActive = false

    local ped = PlayerPedId()
    SetEntityInvincible(ped, false)
    FreezeEntityPosition(ped, false)
    SetEntityHealth(ped, 200)
    SetPedArmour(ped, 100)
    ClearPedBloodDamage(ped)
    ClearPedTasksImmediately(ped)

    local sp = nil
    if SlangConfig and SlangConfig.SpawnPoints then
        local unlocked = {}
        for _, s in ipairs(SlangConfig.SpawnPoints) do
            if not s.locked then unlocked[#unlocked + 1] = s end
        end
        if #unlocked > 0 then sp = unlocked[math.random(#unlocked)] end
    end
    if sp and sp.coords then
        local ped = PlayerPedId()
        DoScreenFadeOut(500)
        Citizen.Wait(500)
        SetEntityCoords(ped, sp.coords.x, sp.coords.y, sp.coords.z, false, false, false, true)
        if sp.coords.heading then SetEntityHeading(ped, sp.coords.heading) end
        Citizen.Wait(500)
        DoScreenFadeIn(500)
    end
    exports['slang_core']:SendNotification('Die Arena wurde beendet.', 'info', 4000)
end)

RegisterNetEvent('slang_core:recv_arenaFightersSet')
AddEventHandler('slang_core:recv_arenaFightersSet', function(name1, name2, src1, src2)
    arenaFighters = { src1, src2 }

    SendNUIMessage({
        action = 'arenaFightersSet',
        fighter1 = name1,
        fighter2 = name2,
        src1 = src1,
        src2 = src2,
    })
end)

RegisterNetEvent('slang_core:recv_arenaCountdown')
AddEventHandler('slang_core:recv_arenaCountdown', function(name1, name2)
    exports['slang_core']:ShowAnnounce(name1 .. ' vs ' .. name2 .. ' — 3', 1200)
    Citizen.Wait(1200)
    exports['slang_core']:ShowAnnounce(name1 .. ' vs ' .. name2 .. ' — 2', 1200)
    Citizen.Wait(1200)
    exports['slang_core']:ShowAnnounce(name1 .. ' vs ' .. name2 .. ' — 1', 1200)
    Citizen.Wait(1200)
    exports['slang_core']:ShowAnnounce('FIGHT!', 2000)
end)

RegisterNetEvent('slang_core:recv_arenaFightStarted')
AddEventHandler('slang_core:recv_arenaFightStarted', function()
    arenaFightActive = true
    SendNUIMessage({ action = 'arenaFightStarted' })
end)

RegisterNetEvent('slang_core:recv_arenaFightResult')
AddEventHandler('slang_core:recv_arenaFightResult', function(winnerName)
    arenaFightActive = false
    arenaFighters = {}
    exports['slang_core']:ShowAnnounce(winnerName .. ' hat den Kampf gewonnen!', 5000)
    SendNUIMessage({ action = 'arenaFightResult', winner = winnerName })
end)

RegisterNetEvent('slang_core:recv_joinArenaFromSpawn')
AddEventHandler('slang_core:recv_joinArenaFromSpawn', function()
    TriggerServerEvent('slang_core:joinArena')
end)

RegisterNetEvent('slang_core:recv_arenaJoined')
AddEventHandler('slang_core:recv_arenaJoined', function(coords)
    local ped = PlayerPedId()
    DoScreenFadeOut(500)
    Citizen.Wait(500)
    SetEntityCoords(ped, coords.x, coords.y, coords.z, false, false, false, true)
    Citizen.Wait(500)
    DoScreenFadeIn(500)
end)

RegisterNetEvent('slang_core:recv_arenaPlayers')
AddEventHandler('slang_core:recv_arenaPlayers', function(players)
    SendNUIMessage({
        action = 'arenaPlayers',
        players = players,
    })
end)

Citizen.CreateThread(function()
    local playerId = PlayerId()
    local mySource = GetPlayerServerId(playerId)
    while true do
        if arenaActive and arenaCoords then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local dx = coords.x - arenaCoords.x
            local dy = coords.y - arenaCoords.y
            local dxdy = dx * dx + dy * dy
            local dist = math.sqrt(dxdy)

            DrawMarker(
                28,
                arenaCoords.x, arenaCoords.y, arenaCoords.z,
                0.0, 0.0, 0.0,
                0.0, 0.0, 0.0,
                arenaRadius * 2.0, arenaRadius * 2.0, arenaRadius * 2.0,
                220, 50, 50, 100,
                false, true, 2, false, nil, nil, false
            )

            if dist <= arenaRadius then
                local isFighter = false
                for _, fSrc in ipairs(arenaFighters) do
                    if fSrc == mySource then
                        isFighter = true
                        break
                    end
                end

                isInArenaZone = isFighter and arenaFightActive

                if not isInArenaZone then
                    DisablePlayerFiring(playerId, true)
                    DisableControlAction(0, 24, true)
                    DisableControlAction(0, 25, true)
                    DisableControlAction(0, 140, true)
                    DisableControlAction(0, 141, true)
                    DisableControlAction(0, 142, true)
                end
            else
                isInArenaZone = false
            end
            Citizen.Wait(0)
        else
            isInArenaZone = false
            Citizen.Wait(500)
        end
    end
end)
