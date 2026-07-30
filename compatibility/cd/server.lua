local Compatibility = lib.load('config.compatibility')

local function getWeather()
    local weather = DexWeatherServer.Weather:GetCurrent() or {}
    local time = DexWeatherServer.Time:Get() or {}
    local blackout = DexWeatherServer.Blackout:Get() or {}

    return {
        weather = weather.weather,
        hours = time.hour,
        mins = time.minute,
        blackout = blackout.enabled == true,
        freeze = time.frozen == true,
    }
end

AddEventHandler('__cfx_export_cd_easytime_GetWeather', function(setCallback)
    setCallback(getWeather)
end)

if not Compatibility.cdEasytime then
    print('[Renewed-Weathersync] cd_easytime inbound compatibility is disabled; GetWeather remains available because the resource provides cd_easytime.')
end
