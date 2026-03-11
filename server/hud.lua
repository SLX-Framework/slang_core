---@diagnostic disable: undefined-global

RegisterCommand('testhud', function(source, args)
    local src = source
    if src == 0 then
        print('[HUD] Console cannot use this command')
        return
    end

    if not exports['slx-core']:HasPermission(src, 'mod') then
        TriggerClientEvent('hud:showNotification', src, 'Keine Berechtigung.', 'error', 3000)
        return
    end

    TriggerClientEvent('hud:showNotification', src, 'Info Notification Test', 'info', 5000)

    SetTimeout(500, function()
        TriggerClientEvent('hud:showNotification', src, 'Erfolg! Alles funktioniert.', 'success', 5000)
    end)

    SetTimeout(1000, function()
        TriggerClientEvent('hud:showNotification', src, 'Warnung: Nur ein Test!', 'warning', 5000)
    end)

    SetTimeout(1500, function()
        TriggerClientEvent('hud:showNotification', src, 'Fehler! Nicht wirklich.', 'error', 5000)
    end)

    SetTimeout(2500, function()
        TriggerClientEvent('slang_core:announce', src, 'Server Announce Test - CrimeLife', 8000)
    end)

    SetTimeout(4000, function()
        TriggerClientEvent('hud:startProgressbar', src, 'Lade Testdaten...', 5000)
    end)
end, false)
