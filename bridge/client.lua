local SharedConfig = lib.load('config.shared')

DexWeatherSync = DexWeatherSync or {}

local function resourceStarted(name)
    return GetResourceState(name) == 'started'
end

local framework = SharedConfig.framework

if framework == 'auto' then
    if resourceStarted('qbx_core') then
        framework = 'qbox'
    elseif resourceStarted('qb-core') then
        framework = 'qbcore'
    elseif resourceStarted('es_extended') then
        framework = 'esx'
    else
        framework = 'standalone'
    end
end

DexWeatherSync.framework = framework
DexWeatherSync.resource = cache.resource
DexWeatherSync.syncEnabled = true
DexWeatherSync.overrides = DexWeatherSync.overrides or {}
DexWeatherSync.disabledOwners = DexWeatherSync.disabledOwners or {}
