fx_version 'cerulean'
game 'gta5'

lua54 'yes'
use_fxv2_oal 'yes'

name 'Renewed WeatherSync'
author 'Renewed Scripts, rebuilt by Dex Development'
description 'Server-authoritative, event-driven weather and time synchronization'
version '2.0.1'

dependency 'ox_lib'

shared_scripts {
    '@ox_lib/init.lua',
}

-- lib.load/require use LoadResourceFile on the client. These modules must be
-- explicitly included in the resource pack or FiveM will report them missing.
files {
    'config/*.lua',
    'shared/*.lua',
}

client_scripts {
    'client/bootstrap.lua',
    'bridge/client.lua',
    'client/snow.lua',
    'client/weather.lua',
    'client/time.lua',
    'client/blackout.lua',
    'client/lifecycle.lua',
    'client/admin.lua',
    'compatibility/qb/client.lua',
    'compatibility/cd/client.lua',
    'compatibility/vsync/client.lua',
}

server_scripts {
    'server/queue.lua',
    'server/weather.lua',
    'server/time.lua',
    'server/blackout.lua',
    'server/buckets.lua',
    'server/persistence.lua',
    'server/commands.lua',
    'server/main.lua',
    'compatibility/qb/server.lua',
    'compatibility/cd/server.lua',
}

provide 'qb-weathersync'
provide 'cd_easytime'
