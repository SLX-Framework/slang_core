---@diagnostic disable: undefined-global

---@param src number
---@return string|nil
local function GetDiscordId(src)
    for i = 0, GetNumPlayerIdentifiers(src) - 1 do
        local id = GetPlayerIdentifier(src, i)
        if id and id:sub(1, 8) == 'discord:' then
            return id:sub(9)
        end
    end
    return nil
end

RegisterNetEvent('slang_core:requestDiscordAvatar')
AddEventHandler('slang_core:requestDiscordAvatar', function()
    local src = source

    if not SlangConfig.Discord or SlangConfig.Discord.BotToken == '' then
        TriggerClientEvent('slang_core:recv_discordAvatar', src, '')
        return
    end

    local discordId = GetDiscordId(src)
    if not discordId then
        TriggerClientEvent('slang_core:recv_discordAvatar', src, '')
        return
    end

    PerformHttpRequest(
        'https://discord.com/api/v10/users/' .. discordId,
        function(statusCode, text)
            if statusCode ~= 200 or not text then
                TriggerClientEvent('slang_core:recv_discordAvatar', src, '')
                return
            end

            local ok, data = pcall(json.decode, text)
            if not ok or not data then
                TriggerClientEvent('slang_core:recv_discordAvatar', src, '')
                return
            end

            local avatarUrl = ''
            if data.avatar then
                avatarUrl = ('https://cdn.discordapp.com/avatars/%s/%s.png?size=128'):format(
                    discordId, data.avatar
                )
            else
                local lastDigit = tonumber(discordId:sub(-1)) or 0
                avatarUrl = ('https://cdn.discordapp.com/embed/avatars/%d.png'):format(
                    lastDigit % 5
                )
            end

            TriggerClientEvent('slang_core:recv_discordAvatar', src, avatarUrl)
        end,
        'GET',
        '',
        {
            ['Authorization'] = 'Bot ' .. SlangConfig.Discord.BotToken,
            ['Content-Type']  = 'application/json',
        }
    )
end)
