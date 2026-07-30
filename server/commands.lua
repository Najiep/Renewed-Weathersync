local SharedConfig = lib.load('config.shared')
local Validation = require 'shared.validation'

DexWeatherServer = DexWeatherServer or {}

local Queue = DexWeatherServer.Queue
local Weather = DexWeatherServer.Weather
local Time = DexWeatherServer.Time
local Blackout = DexWeatherServer.Blackout
local Buckets = DexWeatherServer.Buckets

local function can(source, permission)
    return source == 0 or IsPlayerAceAllowed(source, permission)
end

local function deny(source)
    if source > 0 then
        TriggerClientEvent('ox_lib:notify', source, {
            type = 'error',
            description = 'You do not have permission to use this weather action.',
        })
    end
end

local function getSnapshot()
    return {
        weather = Weather:GetCurrent(),
        forecast = Weather:GetForecast(),
        time = Time:Get(),
        blackout = Blackout:Get(),
        buckets = GlobalState.dexBucketWeather or {},
    }
end

lib.callback.register('Renewed-Weathersync:server:getSnapshot', function(source)
    if not can(source, SharedConfig.permissions.forecast)
        and not can(source, SharedConfig.permissions.weather)
        and not can(source, SharedConfig.permissions.admin)
    then
        return false
    end
    return getSnapshot()
end)

lib.callback.register('Renewed-Weathersync:server:setWeather', function(source, weather, options)
    if not can(source, SharedConfig.permissions.weather) then return false end

    options = type(options) == 'table' and options or {}
    options.persistent = options.persistent ~= false
    options.source = ('admin:%s'):format(source)

    return Weather:Set(weather, options)
end)

lib.callback.register('Renewed-Weathersync:server:updateQueue', function(source, index, patch)
    if not can(source, SharedConfig.permissions.weather) then return false end

    local event, errorMessage = Queue:Update(index, patch)
    if not event then return false, errorMessage end

    if tonumber(index) == 1 then
        Weather:ApplyEvent(event, ('admin_queue_edit:%s'):format(source))
    end

    return event
end)

lib.callback.register('Renewed-Weathersync:server:removeQueueEvent', function(source, index)
    if not can(source, SharedConfig.permissions.weather) then return false end

    local event, errorMessage = Queue:Remove(index)
    if not event then return false, errorMessage end

    if tonumber(index) == 1 then
        Weather:ApplyEvent(event, ('admin_queue_remove:%s'):format(source))
    end

    return true
end)

lib.callback.register('Renewed-Weathersync:server:skipWeather', function(source)
    if not can(source, SharedConfig.permissions.weather) then return false end
    return Weather:Skip()
end)

lib.callback.register('Renewed-Weathersync:server:setDynamic', function(source, enabled)
    if not can(source, SharedConfig.permissions.weather) then return false end
    return Weather:SetDynamic(enabled == true)
end)

lib.callback.register('Renewed-Weathersync:server:setTime', function(source, hour, minute)
    if not can(source, SharedConfig.permissions.time) then return false end
    return Time:Set(hour, minute, ('admin:%s'):format(source))
end)

lib.callback.register('Renewed-Weathersync:server:setTimeScale', function(source, scale)
    if not can(source, SharedConfig.permissions.time) then return false end
    return Time:SetScale(scale, ('admin:%s'):format(source))
end)

lib.callback.register('Renewed-Weathersync:server:setTimeFrozen', function(source, enabled)
    if not can(source, SharedConfig.permissions.time) then return false end
    return Time:SetFrozen(enabled == true, ('admin:%s'):format(source))
end)

lib.callback.register('Renewed-Weathersync:server:setBlackout', function(source, enabled, target)
    if not can(source, SharedConfig.permissions.blackout) then return false end

    target = Validation.playerId(target)

    if target then
        return Blackout:SetPlayer(target, enabled == true, ('admin:%s'):format(source))
    end

    return Blackout:SetGlobal(enabled == true, false, ('admin:%s'):format(source))
end)

lib.addCommand('weather', {
    help = 'Open weather management or set a persistent weather type.',
    restricted = SharedConfig.permissions.weather,
    params = {
        { name = 'weather', type = 'string', optional = true },
        { name = 'duration', type = 'number', optional = true },
    },
}, function(source, args)
    if args.weather then
        local result, errorMessage = Weather:Set(args.weather, {
            duration = args.duration,
            persistent = true,
            source = ('command:%s'):format(source),
        })

        if not result and source > 0 then
            TriggerClientEvent('ox_lib:notify', source, {
                type = 'error',
                description = errorMessage or 'Unable to set weather.',
            })
        end
        return
    end

    if source == 0 then
        print(json.encode(getSnapshot()))
        return
    end

    TriggerClientEvent('Renewed-Weathersync:client:openAdmin', source, getSnapshot())
end)

lib.addCommand('forecast', {
    help = 'View the current weather forecast.',
    restricted = SharedConfig.permissions.forecast,
}, function(source)
    if source == 0 then
        print(json.encode(Weather:GetForecast()))
        return
    end

    TriggerClientEvent('Renewed-Weathersync:client:viewForecast', source, Weather:GetForecast())
end)

lib.addCommand('time', {
    help = 'Set the synchronized server time.',
    restricted = SharedConfig.permissions.time,
    params = {
        { name = 'hour', type = 'number' },
        { name = 'minute', type = 'number', optional = true },
    },
}, function(source, args)
    Time:Set(args.hour, args.minute or 0, ('command:%s'):format(source))
end)

lib.addCommand('freezetime', {
    help = 'Freeze or unfreeze synchronized time.',
    restricted = SharedConfig.permissions.time,
    params = {
        { name = 'enabled', type = 'number', optional = true },
    },
}, function(source, args)
    local enabled = args.enabled == nil and not Time:Get().frozen or args.enabled == 1
    Time:SetFrozen(enabled, ('command:%s'):format(source))
end)

lib.addCommand('timescale', {
    help = 'Set milliseconds per in-game minute.',
    restricted = SharedConfig.permissions.time,
    params = {
        { name = 'scale', type = 'number' },
    },
}, function(source, args)
    Time:SetScale(args.scale, ('command:%s'):format(source))
end)

lib.addCommand('blackout', {
    help = 'Toggle global or player-specific blackout.',
    restricted = SharedConfig.permissions.blackout,
    params = {
        { name = 'enabled', type = 'number', optional = true },
        { name = 'target', type = 'playerId', optional = true },
    },
}, function(source, args)
    local enabled = args.enabled == nil and not Blackout:Get().enabled or args.enabled == 1

    if args.target then
        Blackout:SetPlayer(args.target, enabled, ('command:%s'):format(source))
    else
        Blackout:SetGlobal(enabled, false, ('command:%s'):format(source))
    end
end)

lib.addCommand('weatherdynamic', {
    help = 'Enable or disable the dynamic forecast queue.',
    restricted = SharedConfig.permissions.weather,
    params = {
        { name = 'enabled', type = 'number' },
    },
}, function(_, args)
    Weather:SetDynamic(args.enabled == 1)
end)

lib.addCommand('weatherdebug', {
    help = 'Show synchronized weather diagnostic data.',
    restricted = SharedConfig.permissions.admin,
}, function(source)
    local snapshot = getSnapshot()

    if source == 0 then
        print(json.encode(snapshot))
    else
        TriggerClientEvent('Renewed-Weathersync:client:showDebug', source, snapshot)
    end
end)

DexWeatherServer.GetSnapshot = getSnapshot
DexWeatherServer.Can = can
DexWeatherServer.Deny = deny
