local BucketConfig = lib.load('config.buckets')
local Constants = require 'shared.constants'

DexWeatherSync = DexWeatherSync or {}

local Time = {
    globalState = GlobalState[Constants.state.time],
    bucketStates = GlobalState[Constants.state.bucketWeather] or {},
    bucket = LocalPlayer.state[Constants.state.playerBucket] or 0,
    lastSignature = nil,
}

local function signature(state)
    if not state then return nil end

    return table.concat({
        tostring(state.hour),
        tostring(state.minute),
        tostring(state.scale),
        tostring(state.frozen),
        tostring(state.lastUpdate),
    }, ':')
end

function Time:GetEffectiveState()
    if BucketConfig.enabled then
        local bucketState = self.bucketStates and (self.bucketStates[self.bucket] or self.bucketStates[tostring(self.bucket)])

        if bucketState and bucketState.inheritGlobal == false and bucketState.time then
            return bucketState.time
        end
    end

    return self.globalState
end

function Time:Apply(state, force)
    if type(state) ~= 'table' then return false end

    local currentSignature = signature(state)
    if not force and currentSignature == self.lastSignature then return true end

    NetworkOverrideClockTime(state.hour or 12, state.minute or 0, state.second or 0)
    NetworkOverrideClockMillisecondsPerGameMinute(
        state.frozen and 99999999 or state.scale or 4000
    )

    self.lastSignature = currentSignature
    return true
end

AddStateBagChangeHandler(Constants.state.time, 'global', function(_, _, value)
    Time.globalState = value
    if DexWeatherSync.Refresh then DexWeatherSync.Refresh(false) end
end)

AddStateBagChangeHandler(Constants.state.bucketWeather, 'global', function(_, _, value)
    Time.bucketStates = value or {}
    if DexWeatherSync.Refresh then DexWeatherSync.Refresh(true) end
end)

AddStateBagChangeHandler(Constants.state.playerBucket, ('player:%s'):format(cache.serverId), function(_, _, value)
    Time.bucket = tonumber(value) or 0
    if DexWeatherSync.Refresh then DexWeatherSync.Refresh(true) end
end)

DexWeatherSync.Time = Time
