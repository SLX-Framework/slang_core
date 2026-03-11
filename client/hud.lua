---@diagnostic disable: undefined-global

local hudVisible = true
local playerLoaded = false
local lastVoiceMode = 0
local lastTalking = false
local serverName = "CrimeLife"
local progressbarActive = false
local progressbarCallback = nil
local localKills = 0
local localDeaths = 0

RegisterNetEvent('slx:playerLoaded')
AddEventHandler('slx:playerLoaded', function(data)
    playerLoaded = true

    TriggerServerEvent('slang_core:requestDiscordAvatar')

    Citizen.Wait(1000)

    local lp = exports['slx-core']:getLocalPlayer()
    if not lp then return end

    local job = exports['slx-core']:getJob() or { name = 'unemployed', label = 'Unemployed', grade = 0, salary = 0 }

    localKills = lp.kills or 0
    localDeaths = lp.deaths or 0

    SendNUIMessage({
        action = 'initHud',
        servername = serverName,
        id = lp.id or 0,
        money = lp.money or 0,
        job = job.label or 'Unemployed',
        jobgrade = job.salary and ('$' .. job.salary) or '$0',
        kills = localKills,
        deaths = localDeaths,
        players = #GetActivePlayers(),
        voiceMode = exports['slx-core']:GetVoiceMode() or 2,
        talking = exports['slx-core']:IsPlayerTalking() or false,
    })

    Citizen.Wait(500)
    SendNUIMessage({ action = 'requestWorldSettings' })
end)

RegisterNetEvent('slx:moneyUpdated')
AddEventHandler('slx:moneyUpdated', function(newMoney)
    SendNUIMessage({
        action = 'updateMoney',
        money = newMoney
    })
    SendNUIMessage({
        action = 'menuUpdateMoney',
        money = newMoney
    })
end)

RegisterNetEvent('slx:jobUpdated')
AddEventHandler('slx:jobUpdated', function(jobData)
    SendNUIMessage({
        action = 'updateJob',
        job = jobData.label or jobData.name or 'Unemployed',
        jobgrade = jobData.salary and ('$' .. jobData.salary) or '$0',
    })
end)

RegisterNetEvent('slx:playerDied')
AddEventHandler('slx:playerDied', function()
    localDeaths = localDeaths + 1
    SendNUIMessage({
        action = 'updateStats',
        kills = localKills,
        deaths = localDeaths,
    })
end)

RegisterNetEvent('slx:recv_killConfirm')
AddEventHandler('slx:recv_killConfirm', function()
    localKills = localKills + 1
    SendNUIMessage({
        action = 'updateStats',
        kills = localKills,
        deaths = localDeaths,
    })
end)

RegisterNetEvent('slang_core:recv_statsSync')
AddEventHandler('slang_core:recv_statsSync', function(kills, deaths)
    localKills = kills
    localDeaths = deaths
    SendNUIMessage({
        action = 'updateStats',
        kills = localKills,
        deaths = localDeaths,
    })
end)

Citizen.CreateThread(function()
    local playerId = PlayerId()
    local voicePoll = 0
    while true do
        if playerLoaded then
            local talking = NetworkIsPlayerTalking(playerId)
            local changed = talking ~= lastTalking

            voicePoll = voicePoll + 1
            if voicePoll >= 8 then
                voicePoll = 0
                local ok, vm = pcall(function() return exports['slx-core']:GetVoiceMode() end)
                if ok and vm and vm ~= lastVoiceMode then
                    lastVoiceMode = vm
                    changed = true
                end
            end

            if changed then
                lastTalking = talking
                SendNUIMessage({
                    action = 'updateVoice',
                    voiceMode = lastVoiceMode,
                    talking = talking,
                })
            end
        end
        Citizen.Wait(250)
    end
end)

Citizen.CreateThread(function()
    while true do
        if playerLoaded then
            SendNUIMessage({
                action = 'updatePlayers',
                players = #GetActivePlayers(),
            })
        end
        Citizen.Wait(10000)
    end
end)

exports('SendNotification', function(message, notifyType, length)
    if not message then return end
    SendNUIMessage({
        action = 'showNotification',
        message = tostring(message),
        type = notifyType or 'info',
        duration = length or 5000,
    })
end)

exports('ShowAnnounce', function(message, duration)
    if not message then return end
    PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
    SendNUIMessage({
        action = 'showAnnounce',
        message = tostring(message),
        duration = duration or 8000,
    })
end)

exports('Progressbar', function(message, length, options)
    if progressbarActive then return false end
    if not message or not length then return false end

    progressbarActive = true

    local p = promise.new()

    progressbarCallback = function(completed)
        progressbarActive = false
        progressbarCallback = nil
        p:resolve(completed)
    end

    SendNUIMessage({
        action = 'startProgressbar',
        message = tostring(message),
        duration = length,
    })

    return Citizen.Await(p)
end)

exports('CancelProgressbar', function()
    if not progressbarActive then return false end
    SendNUIMessage({ action = 'cancelProgressbar' })
    return true
end)

RegisterNetEvent('slang_core:recv_discordAvatar')
AddEventHandler('slang_core:recv_discordAvatar', function(avatarUrl)
    SendNUIMessage({
        action    = 'setDiscordAvatar',
        avatarUrl = avatarUrl or '',
    })
end)

RegisterNetEvent('slang_core:recv_killfeed')
AddEventHandler('slang_core:recv_killfeed', function(entry)
    if not entry then return end
    SendNUIMessage({
        action = 'showKillfeed',
        killer = entry.killer,
        victim = entry.victim,
        streak = entry.streak or 0,
        weapon = entry.weapon or nil,
    })
end)

RegisterNUICallback('applyWorldSettings', function(data, cb)
    cb('ok')
    if not data then return end
    if data.weather and type(data.weather) == 'string' then
        SetWeatherTypeNow(data.weather)
    end
    local hour = tonumber(data.hour)
    local minute = tonumber(data.minute)
    if hour and minute then
        NetworkOverrideClockTime(hour, minute, 0)
    end
end)

RegisterNUICallback('progressbarComplete', function(data, cb)
    cb('ok')
    if progressbarCallback then
        progressbarCallback(data.completed == true)
    end
end)

RegisterNetEvent('hud:showNotification')
AddEventHandler('hud:showNotification', function(message, notifyType, length)
    if not message then return end
    SendNUIMessage({
        action = 'showNotification',
        message = tostring(message),
        type = notifyType or 'info',
        duration = length or 5000,
    })
end)

RegisterNetEvent('hud:startProgressbar')
AddEventHandler('hud:startProgressbar', function(message, length)
    if not message or not length then return end
    SendNUIMessage({
        action = 'startProgressbar',
        message = tostring(message),
        duration = length,
    })
end)

RegisterNetEvent('slang_core:announce')
AddEventHandler('slang_core:announce', function(message, duration)
    if not message then return end
    PlaySoundFrontend(-1, 'CHECKPOINT_NORMAL', 'HUD_MINI_GAME_SOUNDSET', true)
    SendNUIMessage({
        action = 'showAnnounce',
        message = tostring(message),
        duration = duration or 8000,
    })
end)
