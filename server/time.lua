local TimeConfig = lib.load('config.time')
local Compatibility = lib.load('config.compatibility')
local Constants = require 'shared.constants'
local Validation = require 'shared.validation'

DexWeatherServer = DexWeatherServer or {}

local function toMinute(hour, minute)
    return (Validation.hour(hour) * 60) + Validation.minute(minute)
end

local function fromMinute(value)
    value = math.floor(value) % 1440
    return math.floor(value / 60), value % 60
end

local function isNight(hour)
    local beginning = TimeConfig.nightTime.beginning
    local ending = TimeConfig.nightTime.ending
    return hour >= beginning or hour < ending
end

local Time = {
    baseMinute = toMinute(TimeConfig.startUpTime.hour, TimeConfig.startUpTime.minute),
    baseTick = GetGameTimer(),
    baseScale = Validation.scale(TimeConfig.timeScale, TimeConfig.minimumScale, TimeConfig.maximumScale),
    activeScale = Validation.scale(TimeConfig.timeScale, TimeConfig.minimumScale, TimeConfig.maximumScale),
    frozen = false,
    realTime = TimeConfig.useRealTime == true,
    state = nil,
}

function Time:GetMinute()
    if self.realTime then
        return toMinute(tonumber(os.date('%H')), tonumber(os.date('%M')))
    end

    if self.frozen then
        return self.baseMinute
    end

    local elapsed = math.max(0, GetGameTimer() - self.baseTick)
    local minutesPassed = math.floor(elapsed / self.activeScale)
    return (self.baseMinute + minutesPassed) % 1440
end

function Time:Capture()
    self.baseMinute = self:GetMinute()
    self.baseTick = GetGameTimer()
    return self.baseMinute
end

function Time:GetDesiredScale(hour)
    if TimeConfig.useNightScale and isNight(hour) then
        return Validation.scale(TimeConfig.timeScaleNight, TimeConfig.minimumScale, TimeConfig.maximumScale)
    end

    return self.baseScale
end

function Time:Publish(source)
    local currentMinute = self:GetMinute()
    local hour, minute = fromMinute(currentMinute)
    local desiredScale = self:GetDesiredScale(hour)

    if not self.realTime and not self.frozen and desiredScale ~= self.activeScale then
        self.baseMinute = currentMinute
        self.baseTick = GetGameTimer()
        self.activeScale = desiredScale
    end

    local state = {
        hour = hour,
        minute = minute,
        second = 0,
        scale = self.realTime and 60000 or self.activeScale,
        frozen = self.frozen,
        realTime = self.realTime,
        isNight = isNight(hour),
        lastUpdate = os.time(),
        source = source or 'time_correction',
    }

    self.state = state
    GlobalState[Constants.state.time] = state
    GlobalState.isNight = state.isNight

    if Compatibility.exposeLegacyGlobalState then
        GlobalState.currentTime = {
            hour = state.hour,
            minute = state.minute,
        }
        GlobalState.timeScale = state.scale
        GlobalState.freezeTime = state.frozen
    end

    return state
end

function Time:Set(hour, minute, source)
    self.realTime = false
    self.baseMinute = toMinute(hour, minute)
    self.baseTick = GetGameTimer()

    local newHour = select(1, fromMinute(self.baseMinute))
    self.activeScale = self:GetDesiredScale(newHour)

    return self:Publish(source or 'manual_time')
end

function Time:SetScale(scale, source)
    self:Capture()
    self.baseScale = Validation.scale(scale, TimeConfig.minimumScale, TimeConfig.maximumScale)

    local hour = select(1, fromMinute(self.baseMinute))
    self.activeScale = self:GetDesiredScale(hour)

    return self:Publish(source or 'manual_scale')
end

function Time:SetFrozen(enabled, source)
    enabled = enabled == true

    if enabled and not self.frozen then
        self:Capture()
    elseif not enabled and self.frozen then
        self.baseTick = GetGameTimer()
    end

    self.frozen = enabled
    return self:Publish(source or 'manual_freeze')
end

function Time:SetRealTime(enabled, source)
    enabled = enabled == true

    if self.realTime and not enabled then
        self.baseMinute = self:GetMinute()
        self.baseTick = GetGameTimer()
    end

    self.realTime = enabled
    return self:Publish(source or 'real_time')
end

function Time:Restore(state, savedAt)
    if type(state) ~= 'table' then return nil, 'invalid_state' end

    local minuteValue = toMinute(state.hour, state.minute)
    local scale = Validation.scale(state.scale or self.baseScale, TimeConfig.minimumScale, TimeConfig.maximumScale)

    if state.realTime then
        self.realTime = true
        self.frozen = false
        return self:Publish('persistence_restore')
    end

    if state.frozen ~= true then
        local elapsedMilliseconds = math.max(0, os.time() - (tonumber(savedAt) or os.time())) * 1000
        minuteValue = (minuteValue + math.floor(elapsedMilliseconds / scale)) % 1440
    end

    self.realTime = false
    self.baseMinute = minuteValue
    self.baseTick = GetGameTimer()
    self.baseScale = scale
    self.activeScale = scale
    self.frozen = state.frozen == true

    return self:Publish('persistence_restore')
end

function Time:Get()
    return self.state or self:Publish('initial_read')
end

CreateThread(function()
    while true do
        Wait(math.max(5000, tonumber(TimeConfig.correctionInterval) or 60000))
        Time:Publish('time_correction')
    end
end)

DexWeatherServer.Time = Time
