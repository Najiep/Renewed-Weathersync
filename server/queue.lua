local WeatherConfig = lib.load('config.weather')
local Constants = require 'shared.constants'
local Validation = require 'shared.validation'

DexWeatherServer = DexWeatherServer or {}

local Queue = {
    current = nil,
    upcoming = {},
    dynamic = WeatherConfig.dynamic == true,
    sequence = 0,
    generatedAt = 0,
}

local function clone(value)
    if type(value) ~= 'table' then return value end

    local result = {}
    for key, item in pairs(value) do
        result[key] = clone(item)
    end
    return result
end

local function weightedPick(entries)
    local total = 0.0

    for i = 1, #entries do
        local weight = tonumber(entries[i].weight) or 0.0
        if weight > 0 then
            total = total + weight
        end
    end

    if total <= 0 then return nil end

    local roll = math.random() * total
    local cursor = 0.0

    for i = 1, #entries do
        local weight = math.max(tonumber(entries[i].weight) or 0.0, 0.0)
        cursor = cursor + weight

        if roll <= cursor then
            return entries[i].value
        end
    end

    return entries[#entries].value
end

local function randomDuration(value)
    if type(value) == 'table' then
        local minimum = Validation.duration(value[1], WeatherConfig.builder.minimumDuration, WeatherConfig.builder.maximumDuration)
        local maximum = Validation.duration(value[2], minimum, WeatherConfig.builder.maximumDuration)
        return math.random(minimum, maximum)
    end

    return Validation.duration(value or WeatherConfig.weatherCycleMinutes,
        WeatherConfig.builder.minimumDuration,
        WeatherConfig.builder.maximumDuration)
end

local function normalizeEvent(payload, inherited)
    payload = payload or {}
    inherited = inherited or {}

    local weather = Validation.weather(payload.weather or inherited.weather)
        or WeatherConfig.builder.fallbackWeather

    Queue.sequence = Queue.sequence + 1

    local snowValue = payload.hasSnow
    if snowValue == nil then snowValue = inherited.hasSnow end

    return {
        id = ('weather_%s_%s'):format(os.time(), Queue.sequence),
        weather = weather,
        duration = randomDuration(payload.duration or inherited.duration),
        transition = Validation.transition(payload.transition or inherited.transition or WeatherConfig.transitionSeconds),
        windSpeed = Validation.windSpeed(payload.windSpeed or inherited.windSpeed),
        windDirection = Validation.windDirection(payload.windDirection or inherited.windDirection),
        rainLevel = Validation.rainLevel(payload.rainLevel ~= nil and payload.rainLevel or inherited.rainLevel),
        hasSnow = Validation.boolean(snowValue, Constants.snowWeather[weather]),
        source = payload.source or inherited.source or 'dynamic_queue',
    }
end

local function sequenceContainsRain(sequence)
    if sequence.containsRain ~= nil then
        return sequence.containsRain == true
    end

    for i = 1, #(sequence.events or {}) do
        local weather = Validation.weather(sequence.events[i].weather)
        if weather and Constants.rainWeather[weather] then
            return true
        end
    end

    return false
end

local function selectSequence(currentMonth, rainAllowed)
    local candidates = {}

    for i = 1, #(WeatherConfig.sequences or {}) do
        local sequence = WeatherConfig.sequences[i]
        local monthAllowed = not sequence.month or tonumber(sequence.month) == currentMonth
        local rainAllowedForSequence = rainAllowed or not sequenceContainsRain(sequence)

        if monthAllowed and rainAllowedForSequence and #(sequence.events or {}) > 0 then
            candidates[#candidates + 1] = {
                value = sequence,
                weight = sequence.weight or 1,
            }
        end
    end

    return weightedPick(candidates)
end

local function selectStaticWeather(rainAllowed)
    local candidates = {}

    for weather, weight in pairs(WeatherConfig.staticWeather or {}) do
        local validWeather = Validation.weather(weather)

        if validWeather and (rainAllowed or not Constants.rainWeather[validWeather]) then
            candidates[#candidates + 1] = {
                value = validWeather,
                weight = weight,
            }
        end
    end

    return weightedPick(candidates)
end

function Queue:Clear()
    self.current = nil
    self.upcoming = {}
end

function Queue:Add(payload, index)
    local event = normalizeEvent(payload)

    if index then
        index = math.floor(tonumber(index) or (#self.upcoming + 1))
        index = math.max(1, math.min(index, #self.upcoming + 1))
        table.insert(self.upcoming, index, event)
    else
        self.upcoming[#self.upcoming + 1] = event
    end

    return clone(event)
end

function Queue:Build()
    self:Clear()
    self.generatedAt = os.time()

    local targetMinutes = math.max(WeatherConfig.serverDuration * 60, WeatherConfig.weatherCycleMinutes)
    local generatedMinutes = 0
    local attempts = 0
    local currentMonth = tonumber(os.date('%m'))
    local minutesSinceRain = WeatherConfig.rain.minimumMinutesBetween + 1
    local minutesUntilRain = WeatherConfig.rain.delayAfterRestart

    if WeatherConfig.seasonal.decemberSnow and currentMonth == 12 then
        while generatedMinutes < targetMinutes do
            local event = normalizeEvent({
                weather = 'XMAS',
                duration = math.min(WeatherConfig.weatherCycleMinutes, targetMinutes - generatedMinutes),
                hasSnow = true,
                windSpeed = 0.0,
                windDirection = 0.0,
            })

            self.upcoming[#self.upcoming + 1] = event
            generatedMinutes = generatedMinutes + event.duration
        end
    else
        while generatedMinutes < targetMinutes and attempts < WeatherConfig.builder.maximumAttempts do
            attempts = attempts + 1

            local rainAllowed = minutesUntilRain <= 0
                and minutesSinceRain >= WeatherConfig.rain.minimumMinutesBetween

            local useSequence = WeatherConfig.builder.useSequences
                and math.random() <= WeatherConfig.builder.sequenceChance

            local inserted = false

            if useSequence then
                local sequence = selectSequence(currentMonth, rainAllowed)

                if sequence then
                    for i = 1, #sequence.events do
                        local event = normalizeEvent(sequence.events[i], sequence)
                        self.upcoming[#self.upcoming + 1] = event
                        generatedMinutes = generatedMinutes + event.duration
                        inserted = true

                        if Constants.rainWeather[event.weather] then
                            minutesSinceRain = 0
                        else
                            minutesSinceRain = minutesSinceRain + event.duration
                        end

                        minutesUntilRain = math.max(0, minutesUntilRain - event.duration)

                        if generatedMinutes >= targetMinutes then break end
                    end
                end
            end

            if not inserted and WeatherConfig.builder.useStaticWeather then
                local weather = selectStaticWeather(rainAllowed)

                if weather then
                    local event = normalizeEvent({
                        weather = weather,
                        duration = WeatherConfig.weatherCycleMinutes,
                    })

                    self.upcoming[#self.upcoming + 1] = event
                    generatedMinutes = generatedMinutes + event.duration
                    inserted = true

                    if Constants.rainWeather[event.weather] then
                        minutesSinceRain = 0
                    else
                        minutesSinceRain = minutesSinceRain + event.duration
                    end

                    minutesUntilRain = math.max(0, minutesUntilRain - event.duration)
                end
            end

            if not inserted then
                local fallback = normalizeEvent({
                    weather = WeatherConfig.builder.fallbackWeather,
                    duration = WeatherConfig.weatherCycleMinutes,
                })

                self.upcoming[#self.upcoming + 1] = fallback
                generatedMinutes = generatedMinutes + fallback.duration
                minutesSinceRain = minutesSinceRain + fallback.duration
                minutesUntilRain = math.max(0, minutesUntilRain - fallback.duration)
            end
        end
    end

    if #self.upcoming == 0 then
        self:Add({
            weather = WeatherConfig.builder.fallbackWeather,
            duration = WeatherConfig.weatherCycleMinutes,
        })
    end

    return self:Advance('queue_build')
end

function Queue:Advance(source)
    self.current = table.remove(self.upcoming, 1)

    if not self.current then
        self:Build()
        return clone(self.current)
    end

    self.current.source = source or self.current.source
    return clone(self.current)
end

function Queue:Remove(index)
    index = math.floor(tonumber(index) or 0)

    if index == 1 then
        return self:Advance('queue_remove')
    end

    local upcomingIndex = index - 1
    if upcomingIndex < 1 or not self.upcoming[upcomingIndex] then
        return nil, 'invalid_index'
    end

    return clone(table.remove(self.upcoming, upcomingIndex))
end

function Queue:Update(index, patch)
    index = math.floor(tonumber(index) or 0)
    patch = patch or {}

    local event = index == 1 and self.current or self.upcoming[index - 1]
    if not event then return nil, 'invalid_index' end

    if patch.weather ~= nil then
        local weather = Validation.weather(patch.weather)
        if not weather then return nil, 'invalid_weather' end
        event.weather = weather
        event.hasSnow = patch.hasSnow ~= nil
            and Validation.boolean(patch.hasSnow)
            or Constants.snowWeather[weather] == true
    end

    if patch.duration ~= nil then
        event.duration = Validation.duration(
            patch.duration,
            WeatherConfig.builder.minimumDuration,
            WeatherConfig.builder.maximumDuration
        )
    end

    if patch.transition ~= nil then event.transition = Validation.transition(patch.transition) end
    if patch.windSpeed ~= nil then event.windSpeed = Validation.windSpeed(patch.windSpeed) end
    if patch.windDirection ~= nil then event.windDirection = Validation.windDirection(patch.windDirection) end
    if patch.rainLevel ~= nil then event.rainLevel = Validation.rainLevel(patch.rainLevel) end
    if patch.hasSnow ~= nil then event.hasSnow = Validation.boolean(patch.hasSnow) end

    return clone(event)
end

function Queue:Restore(snapshot)
    if type(snapshot) ~= 'table' or type(snapshot.events) ~= 'table' or #snapshot.events == 0 then
        return nil, 'invalid_snapshot'
    end

    self:Clear()
    self.dynamic = snapshot.dynamic ~= false
    self.generatedAt = tonumber(snapshot.generatedAt) or os.time()

    self.current = normalizeEvent(snapshot.events[1])

    for i = 2, #snapshot.events do
        self.upcoming[#self.upcoming + 1] = normalizeEvent(snapshot.events[i])
    end

    return clone(self.current)
end

function Queue:Create(payload)
    return clone(normalizeEvent(payload))
end

function Queue:SetDynamic(enabled)
    self.dynamic = enabled == true
    return self.dynamic
end

function Queue:Get(index)
    if index == 1 then return clone(self.current) end
    return clone(self.upcoming[index - 1])
end

function Queue:GetSnapshot()
    local result = {}

    if self.current then
        result[1] = clone(self.current)
    end

    for i = 1, #self.upcoming do
        result[#result + 1] = clone(self.upcoming[i])
    end

    return {
        dynamic = self.dynamic,
        generatedAt = self.generatedAt,
        events = result,
    }
end

DexWeatherServer.Queue = Queue
