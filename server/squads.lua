---@diagnostic disable: undefined-global

local squads = {}
local playerSquad = {}
local nextSquadId = 1
local MAX_SQUAD_SIZE = 4

---@param squadId number
local function BroadcastSquadUpdate(squadId)
    local squad = squads[squadId]
    if not squad then return end

    local memberList = {}
    for _, src in ipairs(squad.members) do
        memberList[#memberList + 1] = {
            src     = src,
            name    = GetPlayerName(src) or 'Unknown',
            isOwner = (src == squad.owner),
        }
    end

    for _, src in ipairs(squad.members) do
        TriggerClientEvent('slang_core:recv_squadUpdate', src, {
            members = memberList,
            isOwner = (src == squad.owner),
        })
    end
end

---@param squadId number
local function DissolveSquad(squadId)
    local squad = squads[squadId]
    if not squad then return end

    for _, src in ipairs(squad.members) do
        playerSquad[src] = nil
        TriggerClientEvent('slang_core:recv_squadLeft', src)
    end

    squads[squadId] = nil
end

---@return table
local function GetSquadList()
    local list = {}
    for id, squad in pairs(squads) do
        list[#list + 1] = {
            id          = id,
            name        = squad.name,
            memberCount = #squad.members,
            hasPassword = (squad.password ~= nil and squad.password ~= ''),
            ownerName   = GetPlayerName(squad.owner) or 'Unknown',
        }
    end
    return list
end

RegisterNetEvent('slang_core:createSquad')
AddEventHandler('slang_core:createSquad', function(name, password)
    local src = source
    if playerSquad[src] then
        TriggerClientEvent('hud:showNotification', src, 'Du bist bereits in einem Squad.', 'error', 3000)
        return
    end

    if not name or type(name) ~= 'string' or #name < 1 or #name > 20 then
        TriggerClientEvent('hud:showNotification', src, 'Ungültiger Squad-Name.', 'error', 3000)
        return
    end

    local id = nextSquadId
    nextSquadId = nextSquadId + 1

    local pw = nil
    if password and type(password) == 'string' and #password > 0 then
        pw = password
    end

    squads[id] = {
        id       = id,
        name     = name,
        password = pw,
        owner    = src,
        members  = { src },
    }
    playerSquad[src] = id

    TriggerClientEvent('hud:showNotification', src, 'Squad "' .. name .. '" erstellt!', 'success', 3000)
    BroadcastSquadUpdate(id)
end)

RegisterNetEvent('slang_core:joinSquad')
AddEventHandler('slang_core:joinSquad', function(squadId, password)
    local src = source
    if playerSquad[src] then
        TriggerClientEvent('hud:showNotification', src, 'Du bist bereits in einem Squad.', 'error', 3000)
        return
    end

    squadId = tonumber(squadId)
    if not squadId then return end

    local squad = squads[squadId]
    if not squad then
        TriggerClientEvent('hud:showNotification', src, 'Squad nicht gefunden.', 'error', 3000)
        return
    end

    if #squad.members >= MAX_SQUAD_SIZE then
        TriggerClientEvent('hud:showNotification', src, 'Squad ist voll.', 'error', 3000)
        return
    end

    if squad.password and squad.password ~= '' then
        if not password or password ~= squad.password then
            TriggerClientEvent('hud:showNotification', src, 'Falsches Passwort.', 'error', 3000)
            return
        end
    end

    squad.members[#squad.members + 1] = src
    playerSquad[src] = squadId

    TriggerClientEvent('hud:showNotification', src, 'Squad "' .. squad.name .. '" beigetreten!', 'success', 3000)
    BroadcastSquadUpdate(squadId)
end)

RegisterNetEvent('slang_core:leaveSquad')
AddEventHandler('slang_core:leaveSquad', function()
    local src = source
    local squadId = playerSquad[src]
    if not squadId then return end

    local squad = squads[squadId]
    if not squad then
        playerSquad[src] = nil
        return
    end

    if squad.owner == src then
        DissolveSquad(squadId)
        TriggerClientEvent('hud:showNotification', src, 'Squad aufgelöst.', 'info', 3000)
    else
        for i, member in ipairs(squad.members) do
            if member == src then
                table.remove(squad.members, i)
                break
            end
        end
        playerSquad[src] = nil
        TriggerClientEvent('slang_core:recv_squadLeft', src)
        TriggerClientEvent('hud:showNotification', src, 'Squad verlassen.', 'info', 3000)
        BroadcastSquadUpdate(squadId)
    end
end)

RegisterNetEvent('slang_core:kickFromSquad')
AddEventHandler('slang_core:kickFromSquad', function(targetSrc)
    local src = source
    local squadId = playerSquad[src]
    if not squadId then return end

    local squad = squads[squadId]
    if not squad or squad.owner ~= src then return end

    targetSrc = tonumber(targetSrc)
    if not targetSrc or targetSrc == src then return end

    local found = false
    for i, member in ipairs(squad.members) do
        if member == targetSrc then
            table.remove(squad.members, i)
            found = true
            break
        end
    end

    if found then
        playerSquad[targetSrc] = nil
        TriggerClientEvent('slang_core:recv_squadLeft', targetSrc)
        TriggerClientEvent('hud:showNotification', targetSrc, 'Du wurdest aus dem Squad gekickt.', 'error', 4000)
        BroadcastSquadUpdate(squadId)
    end
end)

RegisterNetEvent('slang_core:requestSquadList')
AddEventHandler('slang_core:requestSquadList', function()
    local src = source

    local squadId = playerSquad[src]
    if squadId and squads[squadId] then
        BroadcastSquadUpdate(squadId)
    end

    TriggerClientEvent('slang_core:recv_squadList', src, GetSquadList())
end)

AddEventHandler('playerDropped', function()
    local src = source
    local squadId = playerSquad[src]
    if not squadId then return end

    local squad = squads[squadId]
    if not squad then
        playerSquad[src] = nil
        return
    end

    if squad.owner == src then
        DissolveSquad(squadId)
    else
        for i, member in ipairs(squad.members) do
            if member == src then
                table.remove(squad.members, i)
                break
            end
        end
        playerSquad[src] = nil
        BroadcastSquadUpdate(squadId)
    end
end)
