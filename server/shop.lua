---@diagnostic disable: undefined-global

---@param src number
---@param msg string
---@param notifyType? string
local function Notify(src, msg, notifyType)
    TriggerClientEvent('hud:showNotification', src, msg, notifyType or 'info', 5000)
end

RegisterNetEvent('slang_core:purchaseItem')
AddEventHandler('slang_core:purchaseItem', function(itemId)
    local src = source
    if not itemId or type(itemId) ~= 'string' then return end

    local item = nil
    if SlangConfig and SlangConfig.ShopItems then
        for _, shopItem in ipairs(SlangConfig.ShopItems) do
            if shopItem.id == itemId then
                item = shopItem
                break
            end
        end
    end

    if not item then
        TriggerClientEvent('slang_core:recv_purchaseResult', src, false, 'Unbekanntes Item.')
        return
    end

    local player = exports['slx-core']:GetPlayer(src)
    if not player then
        TriggerClientEvent('slang_core:recv_purchaseResult', src, false, 'Spielerdaten nicht gefunden.')
        return
    end

    local playerWeapons = player:GetWeapons() or {}
    for _, w in ipairs(playerWeapons) do
        if w.weapon and w.weapon:upper() == item.id:upper() then
            TriggerClientEvent('slang_core:recv_purchaseResult', src, false, 'Du hast diese Waffe bereits.')
            Notify(src, 'Du besitzt diese Waffe bereits!', 'error')
            return
        end
    end

    local currentMoney = exports['slx-core']:GetMoney(src)
    if currentMoney < item.price then
        TriggerClientEvent('slang_core:recv_purchaseResult', src, false, 'Nicht genug Geld.')
        Notify(src, 'Nicht genug Geld! ($' .. currentMoney .. ' / $' .. item.price .. ')', 'error')
        return
    end

    local removed = exports['slx-core']:RemoveMoney(src, item.price)
    if not removed then
        TriggerClientEvent('slang_core:recv_purchaseResult', src, false, 'Geld konnte nicht abgezogen werden.')
        return
    end

    exports['slx-core']:GiveWeapon(src, item.id, 9999)

    local newMoney = exports['slx-core']:GetMoney(src)

    TriggerClientEvent('slang_core:recv_purchaseResult', src, true, {
        id    = item.id,
        name  = item.name,
        price = item.price,
        money = newMoney,
    })

    Notify(src, (item.name .. ' gekauft! -$' .. item.price), 'success')
end)
