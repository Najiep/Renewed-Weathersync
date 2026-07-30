local BucketConfig = lib.load('config.buckets')
local Constants = require 'shared.constants'
local Validation = require 'shared.validation'

DexWeatherServer = DexWeatherServer or {}

local Buckets = {
    states = {},
}

local function clone(value)
    if type(value) ~= 'table' then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = clone(item) end
    return result
end

local function normalizeBucketState(bucketId, config)
    config = config or {}

    local state = {
        bucket = bucketId,
        inheritGlobal = config.inheritGlobal ~= false,
    }

    if not state.inheritGlobal and config.weather then
        local weather = Validation.weather(config.weather.weather)

        if weather then
            state.weather = {
                id = ('bucket_%s_%s'):format(bucketId, os.time()),
                weather = weather,
                startedAt = os.time(),
                duration = 31536000,
                endsAt = os.time() + 31536000,
                transition = Validation.transition(config.weather.transition),
                windSpeed = Validation.windSpeed(config.weather.windSpeed),
                windDirection = Validation.windDirection(config.weather.windDirection),
                rainLevel = Validation.rainLevel(config.weather.rainLevel),
                hasSnow = config.weather.hasSnow == true,
                persistent = true,
                source = 'bucket_config',
            }
        end
    end

    if not state.inheritGlobal and config.time then
        state.time = {
            hour = Validation.hour(config.time.hour),
            minute = Validation.minute(config.time.minute),
            second = 0,
            scale = math.max(2000, tonumber(config.time.scale) or 4000),
            frozen = config.time.frozen == true,
            realTime = false,
            isNight = Validation.hour(config.time.hour) >= 22 or Validation.hour(config.time.hour) < 6,
            lastUpdate = os.time(),
            source = 'bucket_config',
        }
    end

    return state
end

function Buckets:Publish()
    GlobalState[Constants.state.bucketWeather] = clone(self.states)
end

function Buckets:LoadConfig()
    self.states = {}

    if BucketConfig.enabled then
        for bucketId, config in pairs(BucketConfig.buckets or {}) do
            bucketId = Validation.bucket(bucketId)
            if bucketId then
                self.states[bucketId] = normalizeBucketState(bucketId, config)
            end
        end
    end

    self:Publish()
end

function Buckets:SetPlayerBucket(playerId, bucketId, changeRoutingBucket)
    playerId = tonumber(playerId)
    bucketId = Validation.bucket(bucketId)

    if not playerId or not bucketId or GetPlayerPing(playerId) <= 0 then
        return nil, 'invalid_player_or_bucket'
    end

    if changeRoutingBucket ~= false then
        SetPlayerRoutingBucket(playerId, bucketId)
    end

    Player(playerId).state:set(Constants.state.playerBucket, bucketId, true)
    return bucketId
end

function Buckets:RefreshPlayer(playerId)
    playerId = tonumber(playerId)
    if not playerId or GetPlayerPing(playerId) <= 0 then return nil end

    return self:SetPlayerBucket(playerId, GetPlayerRoutingBucket(playerId), false)
end

function Buckets:SetBucketState(bucketId, payload)
    bucketId = Validation.bucket(bucketId)
    if not bucketId then return nil, 'invalid_bucket' end

    self.states[bucketId] = normalizeBucketState(bucketId, payload)
    self:Publish()
    return clone(self.states[bucketId])
end

function Buckets:GetBucketState(bucketId)
    return clone(self.states[Validation.bucket(bucketId)])
end

AddEventHandler('playerJoining', function()
    local playerId = source
    SetTimeout(1500, function()
        if GetPlayerPing(playerId) > 0 then
            Buckets:RefreshPlayer(playerId)
        end
    end)
end)

if BucketConfig.autoDetectInterval and BucketConfig.autoDetectInterval >= 1000 then
    CreateThread(function()
        while true do
            Wait(BucketConfig.autoDetectInterval)

            for _, playerId in ipairs(GetPlayers()) do
                playerId = tonumber(playerId)
                local actual = GetPlayerRoutingBucket(playerId)
                local known = Player(playerId).state[Constants.state.playerBucket]

                if actual ~= known then
                    Buckets:SetPlayerBucket(playerId, actual, false)
                end
            end
        end
    end)
end

DexWeatherServer.Buckets = Buckets
