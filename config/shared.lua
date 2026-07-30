return {
    framework = 'auto', -- auto, standalone, esx, qbcore, qbox

    debug = false,

    permissions = {
        admin = 'dexweather.admin',
        weather = 'dexweather.weather',
        time = 'dexweather.time',
        blackout = 'dexweather.blackout',
        forecast = 'dexweather.forecast',
        override = 'dexweather.override',
    },

    sync = {
        playerReadyDelay = 1500,
        watchdogInterval = 30000,
        localFallbackWeather = 'EXTRASUNNY',
        localFallbackTime = { hour = 21, minute = 0 },
    },
}
