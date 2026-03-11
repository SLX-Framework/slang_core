---@diagnostic disable: undefined-global

local spawnLocks = {}

---@param src number
---@param command string
---@return boolean
local function HasCommandPerm(src, command)
    if src == 0 then return true end
    local requiredGroup = SlangConfig.CommandPermissions[command] or 'admin'
    return exports['slx-core']:HasPermission(src, requiredGroup)
end

---@param src number
---@param msg string
---@param notifyType? string
local function Notify(src, msg, notifyType)
    if src == 0 then print(msg)
    else TriggerClientEvent('hud:showNotification', src, msg, notifyType or 'info', 5000) end
end

CreateThread(function()
    if not SlangConfig or not SlangConfig.SpawnPoints then return end

    for _, sp in ipairs(SlangConfig.SpawnPoints) do
        spawnLocks[sp.id] = sp.locked or false
    end
end)

---@param spawnId string
---@return table|nil
local function FindSpawnPoint(spawnId)
    if not SlangConfig or not SlangConfig.SpawnPoints then return nil end
    for _, sp in ipairs(SlangConfig.SpawnPoints) do
        if sp.id == spawnId then return sp end
    end
    return nil
end

exports('GetSpawnCoordsById', function(spawnId)
    if not spawnId or type(spawnId) ~= 'string' then return nil end
    local sp = FindSpawnPoint(spawnId)
    if not sp then return nil end
    if spawnLocks[spawnId] then return nil end
    return sp.coords
end)

RegisterNetEvent('slang_core:requestSpawnTeleport')
AddEventHandler('slang_core:requestSpawnTeleport', function(spawnId)
    local src = source
    if not spawnId or type(spawnId) ~= 'string' then return end

    if spawnId == 'event_arena' then
        TriggerClientEvent('slang_core:recv_joinArenaFromSpawn', src)
        return
    end

    local sp = FindSpawnPoint(spawnId)
    if not sp then
        Notify(src, 'Spawn-Punkt nicht gefunden.', 'error')
        return
    end

    if spawnLocks[spawnId] then
        Notify(src, 'Dieser Spawn-Punkt ist gesperrt.', 'error')
        return
    end

    TriggerClientEvent('slang_core:recv_spawnTeleport', src, sp.coords)
end)

CreateThread(function()
    while true do
        Citizen.Wait(10000)

        if not SlangConfig or not SlangConfig.SpawnPoints then goto continue end

        local slxCore = exports['slx-core']:getCoreObject()
        if not slxCore or not slxCore.Players then goto continue end

        local counts = {}
        for _, sp in ipairs(SlangConfig.SpawnPoints) do
            counts[sp.id] = 0
        end

        for _, player in pairs(slxCore.Players) do
            if player and player.position then
                for _, sp in ipairs(SlangConfig.SpawnPoints) do
                    local dx = player.position.x - sp.coords.x
                    local dy = player.position.y - sp.coords.y
                    local dist = math.sqrt(dx * dx + dy * dy)
                    if dist <= 200.0 then
                        counts[sp.id] = counts[sp.id] + 1
                    end
                end
            end
        end

        TriggerClientEvent('slang_core:recv_spawnCounts', -1, counts)

        ::continue::
    end
end)

RegisterCommand('lockspawn', function(source, args)
    local src = source
    if not HasCommandPerm(src, 'lockspawn') then
        Notify(src, 'Keine Berechtigung.', 'error')
        return
    end

    local spawnId = args[1]
    if not spawnId then
        Notify(src, 'Verwendung: /lockspawn [spawnId]', 'warning')
        return
    end

    local sp = FindSpawnPoint(spawnId)
    if not sp then
        Notify(src, 'Spawn-Punkt "' .. spawnId .. '" nicht gefunden.', 'error')
        return
    end

    spawnLocks[spawnId] = true
    sp.locked = true

    local locks = {}
    locks[spawnId] = true
    TriggerClientEvent('slang_core:recv_spawnLocks', -1, locks)

    Notify(src, 'Spawn-Punkt "' .. sp.name .. '" wurde gesperrt.', 'success')
end, false)

RegisterCommand('unlockspawn', function(source, args)
    local src = source
    if not HasCommandPerm(src, 'unlockspawn') then
        Notify(src, 'Keine Berechtigung.', 'error')
        return
    end

    local spawnId = args[1]
    if not spawnId then
        Notify(src, 'Verwendung: /unlockspawn [spawnId]', 'warning')
        return
    end

    local sp = FindSpawnPoint(spawnId)
    if not sp then
        Notify(src, 'Spawn-Punkt "' .. spawnId .. '" nicht gefunden.', 'error')
        return
    end

    spawnLocks[spawnId] = false
    sp.locked = false

    local locks = {}
    locks[spawnId] = false
    TriggerClientEvent('slang_core:recv_spawnLocks', -1, locks)

    Notify(src, 'Spawn-Punkt "' .. sp.name .. '" wurde entsperrt.', 'success')
end, false)
