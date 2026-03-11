---@diagnostic disable: undefined-global

local ffaPlayers = {}
local ffaPlayerCounts = {}
local ffaPlayerWeapons = {}

---@param mapId string
---@return table|nil
local function GetFFAMap(mapId)
    if not SlangConfig or not SlangConfig.FFAMaps then return nil end
    for _, map in ipairs(SlangConfig.FFAMaps) do
        if map.id == mapId then return map end
    end
    return nil
end

---@return table
local function GetFFACounts()
    local counts = {}
    if SlangConfig and SlangConfig.FFAMaps then
        for _, map in ipairs(SlangConfig.FFAMaps) do
            counts[map.id] = ffaPlayerCounts[map.id] or 0
        end
    end
    return counts
end

local function BroadcastFFACounts()
    local counts = GetFFACounts()
    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            TriggerClientEvent('slang_core:recv_ffaCounts', pSrc, counts)
        end
    end
end

---@param map table
---@return table
local function GetRandomSpawn(map)
    if not map.spawnPoints or #map.spawnPoints == 0 then
        return map.centerPoint
    end
    return map.spawnPoints[math.random(#map.spawnPoints)]
end

---@return table|nil
local function GetRandomSpawnPoint()
    if not SlangConfig or not SlangConfig.SpawnPoints then return nil end
    local unlocked = {}
    for _, sp in ipairs(SlangConfig.SpawnPoints) do
        if not sp.locked then
            unlocked[#unlocked + 1] = sp
        end
    end
    if #unlocked == 0 then return nil end
    return unlocked[math.random(#unlocked)]
end

RegisterNetEvent('slang_core:joinFFA')
AddEventHandler('slang_core:joinFFA', function(mapId)
    local src = source
    if ffaPlayers[src] then return end

    local map = GetFFAMap(mapId)
    if not map then return end

    local player = exports['slx-core']:GetPlayer(src)
    if player then
        ffaPlayerWeapons[src] = player:GetWeapons() or {}
    end

    ffaPlayers[src] = mapId
    ffaPlayerCounts[mapId] = (ffaPlayerCounts[mapId] or 0) + 1

    local spawn = GetRandomSpawn(map)

    TriggerClientEvent('slang_core:recv_ffaJoined', src, spawn, mapId, map.name, map.weapons or {}, map.centerPoint, map.radius)
    BroadcastFFACounts()
end)

RegisterNetEvent('slang_core:leaveFFA')
AddEventHandler('slang_core:leaveFFA', function()
    local src = source
    local mapId = ffaPlayers[src]
    if not mapId then return end

    ffaPlayers[src] = nil
    ffaPlayerCounts[mapId] = math.max((ffaPlayerCounts[mapId] or 1) - 1, 0)

    local savedWeapons = ffaPlayerWeapons[src] or {}
    ffaPlayerWeapons[src] = nil

    local player = exports['slx-core']:GetPlayer(src)
    if player and player.status and player.status.is_dead then
        player:SetStatus('is_dead', false)
    end

    local sp = GetRandomSpawnPoint()
    local teleportCoords = nil
    if sp then
        teleportCoords = sp.coords
    end

    TriggerClientEvent('slang_core:recv_ffaLeft', src, teleportCoords, savedWeapons)
    BroadcastFFACounts()
end)

RegisterNetEvent('slang_core:requestFFACounts')
AddEventHandler('slang_core:requestFFACounts', function()
    local src = source
    TriggerClientEvent('slang_core:recv_ffaCounts', src, GetFFACounts())
end)

RegisterNetEvent('slang_core:requestFFArespawn')
AddEventHandler('slang_core:requestFFArespawn', function()
    local src = source
    local mapId = ffaPlayers[src]
    if not mapId then return end

    local map = GetFFAMap(mapId)
    if not map then return end

    local player = exports['slx-core']:GetPlayer(src)
    if player then
        player:SetStatus('is_dead', false)
    end

    local spawn = GetRandomSpawn(map)
    TriggerClientEvent('slang_core:recv_ffaRespawn', src, spawn, map.weapons or {})
end)

exports('IsPlayerInFFA', function(src)
    return ffaPlayers[src] ~= nil
end)

AddEventHandler('playerDropped', function()
    local src = source
    local mapId = ffaPlayers[src]
    if mapId then
        ffaPlayers[src] = nil
        ffaPlayerWeapons[src] = nil
        ffaPlayerCounts[mapId] = math.max((ffaPlayerCounts[mapId] or 1) - 1, 0)
        BroadcastFFACounts()
    end
end)
