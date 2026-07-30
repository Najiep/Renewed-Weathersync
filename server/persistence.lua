local PersistenceConfig = lib.load('config.persistence')

DexWeatherServer = DexWeatherServer or {}

local Persistence = {
    started = false,
}

local resourceName = GetCurrentResourceName()

function Persistence:Load()
    if not PersistenceConfig.enabled or not PersistenceConfig.restoreOnStart then
        return nil
    end

    local content = LoadResourceFile(resourceName, PersistenceConfig.file)
    if not content or content == '' then return nil end

    local success, data = pcall(json.decode, content)
    if not success or type(data) ~= 'table' then
        print(('[Renewed-Weathersync] Ignoring invalid persistence file: %s'):format(PersistenceConfig.file))
        return nil
    end

    return data
end

function Persistence:Save()
    if not PersistenceConfig.enabled then return false end
    if not DexWeatherServer.Weather or not DexWeatherServer.Time then return false end

    local payload = {
        version = 2,
        savedAt = os.time(),
        weather = DexWeatherServer.Weather:GetCurrent(),
        forecast = DexWeatherServer.Queue:GetSnapshot(),
        time = DexWeatherServer.Time:Get(),
        blackout = DexWeatherServer.Blackout:Get(),
    }

    local success, encoded = pcall(json.encode, payload)
    if not success then
        print('[Renewed-Weathersync] Failed to encode persistence state.')
        return false
    end

    SaveResourceFile(resourceName, PersistenceConfig.file, encoded, -1)
    return true
end

function Persistence:Start()
    if self.started or not PersistenceConfig.enabled then return end
    self.started = true

    CreateThread(function()
        while true do
            Wait(math.max(10000, tonumber(PersistenceConfig.saveInterval) or 60000))
            Persistence:Save()
        end
    end)
end

AddEventHandler('onResourceStop', function(stoppedResource)
    if stoppedResource ~= resourceName then return end
    Persistence:Save()
end)

DexWeatherServer.Persistence = Persistence
