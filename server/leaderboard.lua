---@diagnostic disable: undefined-global

local cachedLeaderboard = {}

local function LoadLeaderboard()
    local rows = MySQL.query.await('SELECT id, identifier, last_name, kills, deaths, playtime FROM players ORDER BY (kills * 100 - deaths * 25) DESC LIMIT 100')
    if not rows then
        cachedLeaderboard = {}
        return
    end

    local onlineLookup = {}
    local slxCore = exports['slx-core']:getCoreObject()
    if slxCore and slxCore.Players then
        for _, p in pairs(slxCore.Players) do
            if p and p.identifier then
                onlineLookup[p.identifier] = p
            end
        end
    end

    local result = {}
    for i = 1, #rows do
        local r = rows[i]
        local kills = r.kills or 0
        local deaths = r.deaths or 0
        local name = r.last_name or ('Spieler #%d'):format(r.id or 0)

        local online = onlineLookup[r.identifier]
        if online then
            name = GetPlayerName(online.source) or name
            kills = online.kills or kills
            deaths = online.deaths or deaths
        end

        local kd = deaths > 0 and math.floor((kills / deaths) * 100) / 100 or kills

        result[#result + 1] = {
            name     = name,
            kills    = kills,
            deaths   = deaths,
            kd       = kd,
            xp       = math.max(0, (kills * 100) - (deaths * 25)),
            playtime = r.playtime or 0,
        }
    end

    table.sort(result, function(a, b) return a.xp > b.xp end)
    cachedLeaderboard = result
end

CreateThread(function()
    while not MySQL do Wait(100) end
    while true do
        LoadLeaderboard()
        Wait(30000)
    end
end)

RegisterNetEvent('slang_core:requestLeaderboard')
AddEventHandler('slang_core:requestLeaderboard', function()
    local src = source
    TriggerClientEvent('slang_core:recv_leaderboard', src, cachedLeaderboard)
end)
