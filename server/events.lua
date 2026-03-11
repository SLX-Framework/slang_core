---@diagnostic disable: undefined-global

local lootdropActive = false
local lootdropData = nil

local arenaActive = false
local arenaData = nil
local arenaBlacklist = {}
local arenaHistory = {}

---@param src number
---@return boolean
local function IsAdmin(src)
    return exports['slx-core']:HasPermission(src, 'admin')
end

---@param src number
---@return boolean
local function IsAdminOrSuper(src)
    local player = exports['slx-core']:GetPlayer(src)
    if not player then return false end
    local gName = player.group
    if type(gName) == 'table' then gName = gName.name end
    return gName == 'admin' or gName == 'superadmin'
end

exports('IsPlayerInArena', function(src)
    if not arenaActive or not arenaData then return false end
    if arenaData.spectators[src] then return true end
    for _, fSrc in ipairs(arenaData.fighters or {}) do
        if fSrc == src then return true end
    end
    return false
end)

RegisterNetEvent('slang_core:startLootdrop')
AddEventHandler('slang_core:startLootdrop', function(coords, duration, rewardType, rewardData)
    local src = source
    if not IsAdmin(src) then return end
    if lootdropActive then return end

    lootdropActive = true
    lootdropData = {
        coords = coords,
        duration = duration or 60,
        rewardType = rewardType or 'money',
        rewardData = rewardData or {},
        progress = {},
        startedBy = src,
    }

    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            TriggerClientEvent('slang_core:recv_lootdropStarted', pSrc, {
                coords = coords,
                duration = duration,
                rewardType = rewardType,
            })
        end
    end

    Citizen.CreateThread(function()
        while lootdropActive and lootdropData do
            Citizen.Wait(1000)
            if not lootdropActive or not lootdropData then break end

            local incrementPerTick = 100 / lootdropData.duration
            local playerList = {}

            for _, rawId in ipairs(GetPlayers()) do
                local pSrc = tonumber(rawId)
                if pSrc then
                    local ped = GetPlayerPed(pSrc)
                    if ped and DoesEntityExist(ped) then
                        local pCoords = GetEntityCoords(ped)
                        local dx = pCoords[1] - lootdropData.coords.x
                        local dy = pCoords[2] - lootdropData.coords.y
                        local dz = pCoords[3] - lootdropData.coords.z
                        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

                        if dist <= 10.0 then
                            local current = lootdropData.progress[pSrc] or 0
                            current = current + incrementPerTick
                            lootdropData.progress[pSrc] = current

                            local progressPct = math.floor(math.min(current, 100))
                            TriggerClientEvent('slang_core:recv_lootdropProgress', pSrc, progressPct)

                            local pName = GetPlayerName(pSrc) or 'Unknown'
                            playerList[#playerList + 1] = { name = pName, progress = progressPct, src = pSrc }

                            if current >= 100 then
                                local winnerName = pName
                                local player = exports['slx-core']:GetPlayer(pSrc)

                                if player and lootdropData.rewardType == 'money' then
                                    local amount = 5000
                                    if lootdropData.rewardData and lootdropData.rewardData.amount then
                                        amount = lootdropData.rewardData.amount
                                    end
                                    player:AddMoney(amount)
                                elseif player and lootdropData.rewardType == 'weapon' then
                                    if lootdropData.rewardData and lootdropData.rewardData.weapons then
                                        for _, wName in ipairs(lootdropData.rewardData.weapons) do
                                            player:GiveWeapon(wName, 9999)
                                        end
                                    end
                                end

                                for _, rId in ipairs(GetPlayers()) do
                                    local rSrc = tonumber(rId)
                                    if rSrc then
                                        TriggerClientEvent('slang_core:recv_lootdropWon', rSrc, winnerName)
                                    end
                                end

                                lootdropActive = false
                                lootdropData = nil
                                return
                            end
                        else
                            local existing = lootdropData.progress[pSrc]
                            if existing and existing > 0 then
                                local pName = GetPlayerName(pSrc) or 'Unknown'
                                playerList[#playerList + 1] = { name = pName, progress = math.floor(math.min(existing, 100)), src = pSrc }
                            end
                        end
                    end
                end
            end

            for _, rawId in ipairs(GetPlayers()) do
                local pSrc = tonumber(rawId)
                if pSrc and IsAdminOrSuper(pSrc) then
                    TriggerClientEvent('slang_core:recv_lootdropPlayers', pSrc, playerList)
                end
            end
        end
    end)
end)

RegisterNetEvent('slang_core:stopLootdrop')
AddEventHandler('slang_core:stopLootdrop', function()
    local src = source
    if not IsAdmin(src) then return end
    if not lootdropActive then return end

    lootdropActive = false
    lootdropData = nil

    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            TriggerClientEvent('slang_core:recv_lootdropStopped', pSrc)
        end
    end
end)

RegisterNetEvent('slang_core:startArena')
AddEventHandler('slang_core:startArena', function(coords, radius)
    local src = source
    if not IsAdmin(src) then return end
    if arenaActive then return end

    local r = tonumber(radius) or 30

    arenaActive = true
    arenaBlacklist = {}
    arenaData = {
        coords = coords,
        radius = r,
        fighters = {},
        spectators = {},
        fightActive = false,
        startedBy = src,
    }

    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            TriggerClientEvent('slang_core:recv_arenaStarted', pSrc, {
                coords = coords,
                radius = r,
            })
        end
    end
end)

RegisterNetEvent('slang_core:stopArena')
AddEventHandler('slang_core:stopArena', function()
    local src = source
    if not IsAdmin(src) then return end
    if not arenaActive then return end

    local spectatorsToKick = {}
    if arenaData and arenaData.spectators then
        for specSrc, _ in pairs(arenaData.spectators) do
            spectatorsToKick[#spectatorsToKick + 1] = specSrc
        end
    end

    arenaActive = false
    arenaData = nil
    arenaBlacklist = {}

    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            TriggerClientEvent('slang_core:recv_arenaStopped', pSrc)
        end
    end

    for _, specSrc in ipairs(spectatorsToKick) do
        TriggerClientEvent('slang_core:recv_arenaKicked', specSrc)
    end
end)

RegisterNetEvent('slang_core:selectFighters')
AddEventHandler('slang_core:selectFighters', function(src1, src2)
    local src = source
    if not IsAdmin(src) then return end
    if not arenaActive or not arenaData then return end

    arenaData.fighters = { src1, src2 }
    arenaData.fightActive = false

    local name1 = GetPlayerName(src1) or 'Fighter 1'
    local name2 = GetPlayerName(src2) or 'Fighter 2'

    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            TriggerClientEvent('slang_core:recv_arenaFightersSet', pSrc, name1, name2, src1, src2)
        end
    end
end)

RegisterNetEvent('slang_core:startFight')
AddEventHandler('slang_core:startFight', function()
    local src = source
    if not IsAdmin(src) then return end
    if not arenaActive or not arenaData then return end
    if #arenaData.fighters ~= 2 then return end
    if arenaData.fightActive then return end

    local name1 = GetPlayerName(arenaData.fighters[1]) or 'Fighter 1'
    local name2 = GetPlayerName(arenaData.fighters[2]) or 'Fighter 2'

    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            TriggerClientEvent('slang_core:recv_arenaCountdown', pSrc, name1, name2)
        end
    end

    Citizen.CreateThread(function()
        Citizen.Wait(4000)
        if arenaActive and arenaData then
            arenaData.fightActive = true
            for _, rawId in ipairs(GetPlayers()) do
                local pSrc = tonumber(rawId)
                if pSrc then
                    TriggerClientEvent('slang_core:recv_arenaFightStarted', pSrc)
                end
            end
        end
    end)
end)

RegisterNetEvent('slang_core:joinArena')
AddEventHandler('slang_core:joinArena', function()
    local src = source
    if not arenaActive or not arenaData then return end

    if arenaBlacklist[src] then
        TriggerClientEvent('hud:showNotification', src, 'Du kannst der Arena nicht mehr beitreten.', 'error', 4000)
        return
    end

    arenaData.spectators[src] = true
    TriggerClientEvent('slang_core:recv_arenaJoined', src, arenaData.coords)

    local playerList = {}
    for specSrc, _ in pairs(arenaData.spectators) do
        local name = GetPlayerName(specSrc)
        if name then
            playerList[#playerList + 1] = { src = specSrc, name = name }
        end
    end

    for _, rawId in ipairs(GetPlayers()) do
        local pSrc = tonumber(rawId)
        if pSrc then
            TriggerClientEvent('slang_core:recv_arenaPlayers', pSrc, playerList)
        end
    end
end)

RegisterNetEvent('slang_core:requestArenaPlayers')
AddEventHandler('slang_core:requestArenaPlayers', function()
    local src = source
    if not arenaActive or not arenaData then return end

    local playerList = {}
    for specSrc, _ in pairs(arenaData.spectators) do
        local name = GetPlayerName(specSrc)
        if name then
            playerList[#playerList + 1] = { src = specSrc, name = name }
        end
    end

    TriggerClientEvent('slang_core:recv_arenaPlayers', src, playerList)
end)

---@param src number
local function RemoveFromArena(src)
    if not arenaActive or not arenaData then return end
    local wasPresent = arenaData.spectators[src]
    arenaData.spectators[src] = nil
    for i, fSrc in ipairs(arenaData.fighters or {}) do
        if fSrc == src then
            table.remove(arenaData.fighters, i)
            wasPresent = true
            break
        end
    end
    if wasPresent then
        local playerList = {}
        for specSrc, _ in pairs(arenaData.spectators) do
            local name = GetPlayerName(specSrc)
            if name then
                playerList[#playerList + 1] = { src = specSrc, name = name }
            end
        end
        for _, rawId in ipairs(GetPlayers()) do
            local pSrc = tonumber(rawId)
            if pSrc then
                TriggerClientEvent('slang_core:recv_arenaPlayers', pSrc, playerList)
            end
        end
    end
end

AddEventHandler('playerDropped', function()
    RemoveFromArena(source)
end)

RegisterNetEvent('slang_core:arenaPlayerDied')
AddEventHandler('slang_core:arenaPlayerDied', function(killerServerId)
    local src = source
    if not arenaActive or not arenaData then return end

    local wasFighter = false
    local winnerSrc = nil
    for i, fSrc in ipairs(arenaData.fighters or {}) do
        if fSrc == src then
            wasFighter = true
        else
            winnerSrc = fSrc
        end
    end

    if not wasFighter then return end

    arenaBlacklist[src] = true

    RemoveFromArena(src)

    TriggerClientEvent('slang_core:recv_arenaKicked', src)

    if winnerSrc and arenaData then
        arenaData.fighters = {}
        arenaData.fightActive = false

        local winnerName = GetPlayerName(winnerSrc) or 'Unknown'
        local loserName = GetPlayerName(src) or 'Unknown'

        arenaHistory[#arenaHistory + 1] = {
            winner = winnerName,
            loser = loserName,
            time = os.date('%H:%M:%S'),
            date = os.date('%d.%m.%Y'),
        }

        for _, rawId in ipairs(GetPlayers()) do
            local pSrc = tonumber(rawId)
            if pSrc then
                TriggerClientEvent('slang_core:recv_arenaFightResult', pSrc, winnerName)
            end
        end
    end
end)

RegisterNetEvent('slang_core:requestArenaHistory')
AddEventHandler('slang_core:requestArenaHistory', function()
    local src = source
    if not IsAdminOrSuper(src) then return end
    TriggerClientEvent('slang_core:recv_arenaHistory', src, arenaHistory)
end)
