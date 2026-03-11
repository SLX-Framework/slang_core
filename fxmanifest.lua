fx_version 'cerulean'
game 'gta5'

name 'slang_core'
author 'CrimeLife'
description 'CrimeLife Unified UI — HUD + Spawn Menu'
version '1.0.0'

ui_page 'html/index.html'

shared_scripts {
    'shared/config.lua',
}

client_scripts {
    'client/hud.lua',
    'client/menu.lua',
    'client/squads.lua',
    'client/ffa.lua',
    'client/events.lua',
    'client/safezone.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'shared/sv_config.lua',
    'server/hud.lua',
    'server/menu.lua',
    'server/discord.lua',
    'server/killfeed.lua',
    'server/shop.lua',
    'server/leaderboard.lua',
    'server/squads.lua',
    'server/ffa.lua',
    'server/events.lua',
}

files {
    'html/index.html',
    'html/css/shared.css',
    'html/css/hud.css',
    'html/css/menu.css',
    'html/js/app.js',
    'html/js/hud.js',
    'html/js/menu.js',
    'html/img/*.jpg',
    'html/img/*.png',
}

dependencies {
    'slx-core',
}

server_exports {
    'IsPlayerInFFA',
    'IsPlayerInArena',
    'GetSpawnCoordsById',
}

client_exports {
    'SendNotification',
    'ShowAnnounce',
    'Progressbar',
    'CancelProgressbar',
    'IsInFFA',
    'GetFFAMap',
    'IsInSafeZone',
    'GetSafeZoneName',
    'IsInArena',
    'GetPreferredSpawnId',
}
