local WeatherConfig = lib.load('config.weather')
local Compatibility = lib.load('config.compatibility')
local Constants = require 'shared.constants'
local Validation = require 'shared.validation'

DexWeatherServer = DexWeatherServer or {}

local Queue = DexWeatherServer.Queue
local Weather = {
    active = nil,
    manualOverride = false,
}

local function clone(value)
    if type(value) ~= 'table' then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = clone(item) end
    return result
end

local function publish(state)
    Weather.active = state
    GlobalState[Constants.state.weather] = clone(state)

    if Compatibility.exposeLegacyGlobalState then
        GlobalState.weather = {
            weather = state.weather,
            time = math.max(1, math.ceil((state.endsAt - os.time()) / 60)),
            windSpeed = state.windSpeed,
            windDirection = state.windDirection,
            rainLevel = state.rainLevel,
            hasSnow = state.hasSnow,
            isRain = Constants.rainWeather[state.weather] == true,
        }
    end
end

function Weather:ApplyEvent(event, source)
    if not event then return nil, 'missing_event' end

    local weather = Validation.weather(event.weather)
    if not weather then return nil, 'invalid_weather' end

    local duration = Validation.duration(
        event.duration,
        WeatherConfig.builder.minimumDuration,
        WeatherConfig.builder.maximumDuration
    )

    local now = os.time()
    local state = {
        id = event.id or ('weather_manual_%s'):format(now),
        weather = weather,
        startedAt = now,
        duration = duration * 60,
        endsAt = now + (duration * 60),
        transition = Validation.transition(event.transition or WeatherConfig.transitionSeconds),
        windSpeed = Validation.windSpeed(event.windSpeed),
        windDirection = Validation.windDirection(event.windDirection),
        rainLevel = Validation.rainLevel(event.rainLevel),
        hasSnow = Validation.boolean(event.hasSnow, Constants.snowWeather[weather]),
        persistent = event.persistent == true,
        source = source or event.source or 'unknown',
    }

    publish(state)
    return clone(state)
end

function Weather:Set(weather, options)
    options = options or {}

    weather = Validation.weather(weather)
    if not weather then return nil, 'invalid_weather' end

    local event = Queue:Create({
        weather = weather,
        duration = options.duration or WeatherConfig.weatherCycleMinutes,
        transition = options.transition or WeatherConfig.transitionSeconds,
        windSpeed = options.windSpeed,
        windDirection = options.windDirection,
        rainLevel = options.rainLevel,
        hasSnow = options.hasSnow,
        source = options.source or 'manual',
    })

    event.persistent = options.persistent == true

    if options.persistent then
        self.manualOverride = true
        Queue:SetDynamic(false)
    end

    return self:ApplyEvent(event, options.source or 'manual')
end

function Weather:Reset()
    self.manualOverride = false
    Queue:SetDynamic(WeatherConfig.dynamic == true)

    local nextEvent = Queue:Advance('weather_reset')
    return self:ApplyEvent(nextEvent, 'weather_reset')
end

function Weather:Skip()
    self.manualOverride = false

    local nextEvent = Queue:Advance('weather_skip')
    return self:ApplyEvent(nextEvent, 'weather_skip')
end

function Weather:ApplyCurrentQueueEvent(source)
    local event = Queue.current or Queue:Build()
    return self:ApplyEvent(event, source or 'queue')
end

function Weather:Restore(state, savedAt)
    if type(state) ~= 'table' then return nil, 'invalid_state' end

    local savedRemaining = tonumber(state.remaining)
        or math.max(0, (tonumber(state.endsAt) or savedAt or os.time()) - (savedAt or os.time()))

    local elapsed = math.max(0, os.time() - (tonumber(savedAt) or os.time()))
    local remaining = math.max(0, savedRemaining - elapsed)

    if remaining <= 0 then
        return nil, 'expired'
    end

    self.manualOverride = state.persistent == true

    if self.manualOverride then
        Queue:SetDynamic(false)
    end

    return self:ApplyEvent({
        id = state.id,
        weather = state.weather,
        duration = math.max(1, math.ceil(remaining / 60)),
        transition = 0,
        windSpeed = state.windSpeed,
        windDirection = state.windDirection,
        rainLevel = state.rainLevel,
        hasSnow = state.hasSnow,
        persistent = state.persistent,
    }, 'persistence_restore')
end

function Weather:GetCurrent()
    if not self.active then return nil end

    local state = clone(self.active)
    state.remaining = math.max(0, state.endsAt - os.time())
    return state
end

function Weather:GetForecast()
    local snapshot = Queue:GetSnapshot()
    snapshot.current = self:GetCurrent()
    return snapshot
end

function Weather:SetDynamic(enabled)
    enabled = enabled == true
    self.manualOverride = not enabled
    Queue:SetDynamic(enabled)

    if enabled then
        return self:Skip()
    end

    return true
end

CreateThread(function()
    while true do
        Wait(1000)

        if Queue.dynamic
            and not Weather.manualOverride
            and Weather.active
            and os.time() >= Weather.active.endsAt
        then
            Weather:Skip()
        end
    end
end)

if WeatherConfig.useScheduledWeather then
    AddEventHandler('txAdmin:events:scheduledRestart', function(eventData)
        local secondsRemaining = tonumber(eventData and eventData.secondsRemaining)
        if not secondsRemaining then return end

        local weather = secondsRemaining == 900 and 'OVERCAST'
            or secondsRemaining == 600 and 'RAIN'
            or secondsRemaining == 300 and 'THUNDER'

        if weather then
            Weather:Set(weather, {
                duration = math.max(1, math.ceil(secondsRemaining / 60)),
                transition = 15,
                windSpeed = weather == 'THUNDER' and 6.0 or weather == 'RAIN' and 3.0 or 1.0,
                rainLevel = weather == 'THUNDER' and 1.0 or weather == 'RAIN' and 0.75 or nil,
                source = 'txadmin_restart',
            })
        end
    end)
end

DexWeatherServer.Weather = Weather
