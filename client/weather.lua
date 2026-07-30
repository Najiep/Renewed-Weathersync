local SharedConfig = lib.load('config.shared')
local BucketConfig = lib.load('config.buckets')
local Constants = require 'shared.constants'

DexWeatherSync = DexWeatherSync or {}

local Weather = {
    globalState = GlobalState[Constants.state.weather],
    bucketStates = GlobalState[Constants.state.bucketWeather] or {},
    bucket = LocalPlayer.state[Constants.state.playerBucket] or 0,
    lastSignature = nil,
}

local function signature(state)
    if not state then return nil end

    return table.concat({
        tostring(state.id),
        tostring(state.weather),
        tostring(state.windSpeed),
        tostring(state.windDirection),
        tostring(state.rainLevel),
        tostring(state.hasSnow),
    }, ':')
end

function Weather:GetEffectiveState()
    if BucketConfig.enabled then
        local bucketState = self.bucketStates and (self.bucketStates[self.bucket] or self.bucketStates[tostring(self.bucket)])

        if bucketState and bucketState.inheritGlobal == false and bucketState.weather then
            return bucketState.weather
        end
    end

    return self.globalState
end

function Weather:Apply(state, force)
    if type(state) ~= 'table' or type(state.weather) ~= 'string' then return false end

    local currentSignature = signature(state)
    if not force and currentSignature == self.lastSignature then return true end

    SetRainLevel(state.rainLevel == nil and -1.0 or state.rainLevel)

    if force or (state.transition or 0) <= 0 then
        SetWeatherTypeNowPersist(state.weather)
    else
        SetWeatherTypeOvertimePersist(state.weather, state.transition)
    end

    SetWind(state.windSpeed or 0.0)
    SetWindDirection(math.rad(state.windDirection or 0.0))
    DexWeatherSync.Snow:SetEnabled(state.hasSnow == true)

    self.lastSignature = currentSignature
    return true
end

function Weather:Verify()
    local state = self:GetEffectiveState()
    if not state or not DexWeatherSync.syncEnabled or next(DexWeatherSync.overrides) then return end

    local desiredHash = GetHashKey(state.weather)
    local previousHash = GetPrevWeatherTypeHashName()
    local nextHash = GetNextWeatherTypeHashName()

    if desiredHash ~= previousHash and desiredHash ~= nextHash then
        self:Apply(state, true)
    end
end

AddStateBagChangeHandler(Constants.state.weather, 'global', function(_, _, value)
    Weather.globalState = value
    if DexWeatherSync.Refresh then DexWeatherSync.Refresh(false) end
end)

AddStateBagChangeHandler(Constants.state.bucketWeather, 'global', function(_, _, value)
    Weather.bucketStates = value or {}
    if DexWeatherSync.Refresh then DexWeatherSync.Refresh(true) end
end)

AddStateBagChangeHandler(Constants.state.playerBucket, ('player:%s'):format(cache.serverId), function(_, _, value)
    Weather.bucket = tonumber(value) or 0
    if DexWeatherSync.Refresh then DexWeatherSync.Refresh(true) end
end)

CreateThread(function()
    while true do
        Wait(math.max(5000, SharedConfig.sync.watchdogInterval or 30000))
        Weather:Verify()
    end
end)

DexWeatherSync.Weather = Weather
