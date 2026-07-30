local SharedConfig = lib.load('config.shared')

DexWeatherServer = DexWeatherServer or {}

local Queue = DexWeatherServer.Queue
local Weather = DexWeatherServer.Weather
local Time = DexWeatherServer.Time
local Blackout = DexWeatherServer.Blackout
local Buckets = DexWeatherServer.Buckets
local Persistence = DexWeatherServer.Persistence

math.randomseed(os.time() + GetGameTimer())

local function debugPrint(message, ...)
    if not SharedConfig.debug then return end
    print(('[Renewed-Weathersync] ' .. message):format(...))
end

CreateThread(function()
    local saved = Persistence:Load()
    local initialEvent

    if saved and saved.forecast then
        initialEvent = Queue:Restore(saved.forecast)
    end

    if not initialEvent then
        initialEvent = Queue:Build()
    end

    local restoredWeather = saved
        and saved.weather
        and Weather:Restore(saved.weather, saved.savedAt)

    if not restoredWeather then
        if saved and saved.weather then
            initialEvent = Queue:Advance('expired_persisted_weather')
        end

        Weather:ApplyEvent(initialEvent, 'resource_start')
    end

    if saved and saved.time then
        Time:Restore(saved.time, saved.savedAt)
    else
        Time:Publish('resource_start')
    end

    if saved and saved.blackout then
        Blackout:SetGlobal(
            saved.blackout.enabled == true,
            saved.blackout.affectVehicles == true,
            'persistence_restore'
        )
    else
        Blackout:SetGlobal(false, false, 'resource_start')
    end

    Buckets:LoadConfig()
    Persistence:Start()

    for _, playerId in ipairs(GetPlayers()) do
        Buckets:RefreshPlayer(tonumber(playerId))
    end

    debugPrint('Initialized with %s and %02d:%02d.',
        Weather:GetCurrent().weather,
        Time:Get().hour,
        Time:Get().minute
    )
end)

exports('GetWeather', function()
    return Weather:GetCurrent()
end)

exports('SetWeather', function(weather, options)
    return Weather:Set(weather, options)
end)

exports('ResetWeather', function()
    return Weather:Reset()
end)

exports('SkipWeather', function()
    return Weather:Skip()
end)

exports('GetForecast', function()
    return Weather:GetForecast()
end)

exports('SetDynamicWeather', function(enabled)
    return Weather:SetDynamic(enabled)
end)

exports('GetTime', function()
    return Time:Get()
end)

exports('SetTime', function(hour, minute, source)
    return Time:Set(hour, minute, source or 'export')
end)

exports('SetTimeScale', function(scale, source)
    return Time:SetScale(scale, source or 'export')
end)

exports('FreezeTime', function(enabled, source)
    return Time:SetFrozen(enabled, source or 'export')
end)

exports('SetBlackout', function(enabled, affectVehicles, source)
    return Blackout:SetGlobal(enabled, affectVehicles, source or 'export')
end)

exports('SetPlayerBlackout', function(playerId, enabled, source)
    return Blackout:SetPlayer(playerId, enabled, source or 'export')
end)

exports('SetPlayerBucket', function(playerId, bucketId, changeRoutingBucket)
    return Buckets:SetPlayerBucket(playerId, bucketId, changeRoutingBucket)
end)

exports('RefreshPlayerBucket', function(playerId)
    return Buckets:RefreshPlayer(playerId)
end)

exports('SetBucketState', function(bucketId, payload)
    return Buckets:SetBucketState(bucketId, payload)
end)

exports('GetBucketState', function(bucketId)
    return Buckets:GetBucketState(bucketId)
end)
