---@diagnostic disable: undefined-global

local squadMembers = {}

RegisterNUICallback('createSquad', function(data, cb)
    cb('ok')
    if not data or not data.name then return end
    TriggerServerEvent('slang_core:createSquad', data.name, data.password or nil)
end)

RegisterNUICallback('joinSquad', function(data, cb)
    cb('ok')
    if not data or not data.squadId then return end
    TriggerServerEvent('slang_core:joinSquad', data.squadId, data.password or nil)
end)

RegisterNUICallback('leaveSquad', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:leaveSquad')
end)

RegisterNUICallback('kickFromSquad', function(data, cb)
    cb('ok')
    if not data or not data.targetSrc then return end
    TriggerServerEvent('slang_core:kickFromSquad', data.targetSrc)
end)

RegisterNUICallback('requestSquadList', function(data, cb)
    cb('ok')
    TriggerServerEvent('slang_core:requestSquadList')
end)

RegisterNetEvent('slang_core:recv_squadList')
AddEventHandler('slang_core:recv_squadList', function(squads)
    SendNUIMessage({
        action = 'squadList',
        squads = squads or {},
    })
end)

RegisterNetEvent('slang_core:recv_squadUpdate')
AddEventHandler('slang_core:recv_squadUpdate', function(data)
    if not data then return end

    squadMembers = {}
    if data.members then
        for _, m in ipairs(data.members) do
            squadMembers[#squadMembers + 1] = {
                src     = m.src,
                name    = m.name,
                isOwner = m.isOwner,
            }
        end
    end

    SendNUIMessage({
        action  = 'squadUpdate',
        members = data.members or {},
        isOwner = data.isOwner or false,
    })
end)

local gamerTags = {}

local function CleanupGamerTag(src)
    if gamerTags[src] then
        RemoveMpGamerTag(gamerTags[src])
        gamerTags[src] = nil
    end
end

local function CleanupAllGamerTags()
    for src, tag in pairs(gamerTags) do
        RemoveMpGamerTag(tag)
    end
    gamerTags = {}
end

Citizen.CreateThread(function()
    local myPlayerId = PlayerId()
    while true do
        local sleepTime = 1000

        if #squadMembers > 0 then
            sleepTime = 0
            local myPed = PlayerPedId()
            local myCoords = GetEntityCoords(myPed)
            local activeSrcs = {}

            for _, member in ipairs(squadMembers) do
                local playerIndex = GetPlayerFromServerId(member.src)
                if playerIndex and playerIndex ~= myPlayerId then
                    local ped = GetPlayerPed(playerIndex)
                    if ped and DoesEntityExist(ped) then
                        local pedCoords = GetEntityCoords(ped)
                        local dist = #(myCoords - pedCoords)

                        if dist <= 50.0 then
                            activeSrcs[member.src] = true
                            if not gamerTags[member.src] then
                                local tagName = member.name
                                gamerTags[member.src] = CreateFakeMpGamerTag(ped, tagName, false, false, '', 0)
                                SetMpGamerTagVisibility(gamerTags[member.src], 0, true)
                                SetMpGamerTagAlpha(gamerTags[member.src], 0, 255)
                                SetMpGamerTagVisibility(gamerTags[member.src], 2, true)
                                SetMpGamerTagAlpha(gamerTags[member.src], 2, 255)
                                SetMpGamerTagColour(gamerTags[member.src], 0, 6)
                            end
                        else
                            CleanupGamerTag(member.src)
                        end
                    else
                        CleanupGamerTag(member.src)
                    end
                end
            end

            for src, _ in pairs(gamerTags) do
                if not activeSrcs[src] then
                    CleanupGamerTag(src)
                end
            end
        else
            if next(gamerTags) then
                CleanupAllGamerTags()
            end
        end

        Citizen.Wait(sleepTime)
    end
end)

RegisterNetEvent('slang_core:recv_squadLeft')
AddEventHandler('slang_core:recv_squadLeft', function()
    squadMembers = {}
    CleanupAllGamerTags()
    SendNUIMessage({ action = 'squadLeft' })
end)
