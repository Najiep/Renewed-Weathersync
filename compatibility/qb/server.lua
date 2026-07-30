local Compatibility = lib.load('config.compatibility')
if not Compatibility.qbWeathersync then return end

DexWeatherServer = DexWeatherServer or {}

local Queue = DexWeatherServer.Queue
local Weather = DexWeatherServer.Weather
local Time = DexWeatherServer.Time
local Blackout = DexWeatherServer.Blackout

local function exportHandler(name, callback)
    AddEventHandler(('__cfx_export_qb-weathersync_%s'):format(name), function(setCallback)
        setCallback(callback)
    end)
end

local function allowed(source, permission)
    return source == 0 or IsPlayerAceAllowed(source, permission)
end

exportHandler('nextWeatherStage', function()
    return Weather:Skip()
end)

exportHandler('setDynamicWeather', function(enabled)
    return Weather:SetDynamic(enabled == true)
end)

exportHandler('setWeather', function(weather)
    return Weather:Set(weather, {
        persistent = true,
        source = 'qb-weathersync_export',
    })
end)

exportHandler('setTime', function(hour, minute)
    return Time:Set(hour, minute, 'qb-weathersync_export')
end)

exportHandler('setBlackout', function(enabled)
    return Blackout:SetGlobal(enabled == true, false, 'qb-weathersync_export')
end)

exportHandler('setTimeFreeze', function(enabled)
    return Time:SetFrozen(enabled == true, 'qb-weathersync_export')
end)

exportHandler('getBlackoutState', function()
    return Blackout:Get().enabled
end)

exportHandler('getTimeFreezeState', function()
    return Time:Get().frozen
end)

exportHandler('getWeatherState', function()
    local state = Weather:GetCurrent()
    return state and state.weather
end)

exportHandler('getDynamicWeather', function()
    return Queue.dynamic
end)

exportHandler('getTime', function()
    local state = Time:Get()
    return state.hour, state.minute
end)

RegisterNetEvent('qb-weathersync:server:setWeather', function(weather)
    if not allowed(source, 'dexweather.weather') then return end

    Weather:Set(weather, {
        persistent = true,
        source = ('qb_event:%s'):format(source),
    })
end)

RegisterNetEvent('qb-weathersync:server:setTime', function(hour, minute)
    if not allowed(source, 'dexweather.time') then return end
    Time:Set(hour, minute, ('qb_event:%s'):format(source))
end)

RegisterNetEvent('qb-weathersync:server:setBlackout', function(enabled)
    if not allowed(source, 'dexweather.blackout') then return end
    Blackout:SetGlobal(enabled == true, false, ('qb_event:%s'):format(source))
end)

RegisterNetEvent('qb-weathersync:server:setTimeFreeze', function(enabled)
    if not allowed(source, 'dexweather.time') then return end
    Time:SetFrozen(enabled == true, ('qb_event:%s'):format(source))
end)

RegisterNetEvent('qb-weathersync:server:nextWeatherStage', function()
    if not allowed(source, 'dexweather.weather') then return end
    Weather:Skip()
end)

RegisterNetEvent('qb-weathersync:server:toggleDynamicWeather', function(enabled)
    if not allowed(source, 'dexweather.weather') then return end
    Weather:SetDynamic(enabled == true)
end)
