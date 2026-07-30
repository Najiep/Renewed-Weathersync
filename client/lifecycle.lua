local SharedConfig = lib.load('config.shared')
local Constants = require 'shared.constants'

DexWeatherSync = DexWeatherSync or {}

local function resolveOwner(owner)
    if type(owner) == 'string' and owner ~= '' then return owner end
    return GetInvokingResource() or cache.resource
end

local function countEntries(value)
    local count = 0
    for _ in pairs(value) do count = count + 1 end
    return count
end

local function highestOverride()
    local selectedOwner
    local selected

    for owner, override in pairs(DexWeatherSync.overrides) do
        if type(override) == 'table'
            and (not selected or (override.priority or 0) > (selected.priority or 0))
        then
            selectedOwner = owner
            selected = override
        end
    end

    return selectedOwner, selected
end

local function fallbackWeather()
    return {
        id = 'local_fallback',
        weather = SharedConfig.sync.localFallbackWeather,
        transition = 0,
        windSpeed = 0.0,
        windDirection = 0.0,
        rainLevel = 0.0,
        hasSnow = false,
    }
end

local function fallbackTime()
    return {
        hour = SharedConfig.sync.localFallbackTime.hour,
        minute = SharedConfig.sync.localFallbackTime.minute,
        second = 0,
        scale = 99999999,
        frozen = true,
        lastUpdate = 0,
    }
end

local function normalizeOverrideWeather(owner, override)
    if type(override.weather) == 'table' then
        local state = override.weather
        state.id = state.id or ('override:%s'):format(owner)
        return state
    end

    if type(override.weather) == 'string' then
        return {
            id = ('override:%s'):format(owner),
            weather = override.weather,
            transition = override.transition or 0,
            windSpeed = override.windSpeed or 0.0,
            windDirection = override.windDirection or 0.0,
            rainLevel = override.rainLevel,
            hasSnow = override.hasSnow == true,
        }
    end

    return nil
end

local function normalizeOverrideTime(override)
    if type(override.time) == 'table' then return override.time end
    if override.hour == nil then return nil end

    return {
        hour = override.hour,
        minute = override.minute or 0,
        second = 0,
        scale = override.scale or 99999999,
        frozen = override.frozen ~= false,
        lastUpdate = 0,
    }
end

function DexWeatherSync.Refresh(force)
    local owner, override = highestOverride()

    if override then
        local weather = normalizeOverrideWeather(owner, override)
        local time = normalizeOverrideTime(override)

        DexWeatherSync.Weather:Apply(
            weather or (DexWeatherSync.syncEnabled and DexWeatherSync.Weather:GetEffectiveState() or fallbackWeather()),
            force
        )

        DexWeatherSync.Time:Apply(
            time or (DexWeatherSync.syncEnabled and DexWeatherSync.Time:GetEffectiveState() or fallbackTime()),
            force
        )

        if override.blackout ~= nil then
            DexWeatherSync.Blackout:Apply({
                enabled = override.blackout == true,
                affectVehicles = override.affectVehicles == true,
            }, force)
        else
            DexWeatherSync.Blackout:Apply(DexWeatherSync.Blackout:GetEffectiveState(), force)
        end

        return
    end

    if DexWeatherSync.syncEnabled then
        DexWeatherSync.Weather:Apply(DexWeatherSync.Weather:GetEffectiveState(), force)
        DexWeatherSync.Time:Apply(DexWeatherSync.Time:GetEffectiveState(), force)
        DexWeatherSync.Blackout:Apply(DexWeatherSync.Blackout:GetEffectiveState(), force)
    else
        DexWeatherSync.Weather:Apply(fallbackWeather(), true)
        DexWeatherSync.Time:Apply(fallbackTime(), true)
        DexWeatherSync.Blackout:Apply({ enabled = false, affectVehicles = false }, true)
    end
end

function DexWeatherSync.Disable(owner, override)
    owner = resolveOwner(owner)
    DexWeatherSync.disabledOwners[owner] = true

    if type(override) == 'table' then
        override.priority = override.priority or 50
        DexWeatherSync.overrides[owner] = override
    end

    DexWeatherSync.syncEnabled = next(DexWeatherSync.disabledOwners) == nil

    LocalPlayer.state:set(Constants.state.playerSync, {
        enabled = DexWeatherSync.syncEnabled,
        reason = owner,
        framework = DexWeatherSync.framework,
        blockers = countEntries(DexWeatherSync.disabledOwners),
    }, true)

    DexWeatherSync.Refresh(true)
    return true
end

function DexWeatherSync.Enable(owner)
    owner = resolveOwner(owner)

    DexWeatherSync.disabledOwners[owner] = nil
    DexWeatherSync.overrides[owner] = nil
    DexWeatherSync.syncEnabled = next(DexWeatherSync.disabledOwners) == nil

    LocalPlayer.state:set(Constants.state.playerSync, {
        enabled = DexWeatherSync.syncEnabled,
        reason = DexWeatherSync.syncEnabled and nil or 'another_resource',
        framework = DexWeatherSync.framework,
        blockers = countEntries(DexWeatherSync.disabledOwners),
    }, true)

    DexWeatherSync.Refresh(true)
    return DexWeatherSync.syncEnabled
end

function DexWeatherSync.PushOverride(owner, override)
    owner = resolveOwner(owner)
    override = type(override) == 'table' and override or {}
    override.priority = override.priority or 50

    DexWeatherSync.overrides[owner] = override
    DexWeatherSync.Refresh(true)
    return true
end

function DexWeatherSync.RemoveOverride(owner)
    owner = resolveOwner(owner)
    DexWeatherSync.overrides[owner] = nil
    DexWeatherSync.Refresh(true)
    return true
end

exports('DisableSync', function(owner, override)
    return DexWeatherSync.Disable(owner, override)
end)

exports('EnableSync', function(owner)
    return DexWeatherSync.Enable(owner)
end)

exports('PushOverride', function(owner, override)
    return DexWeatherSync.PushOverride(owner, override)
end)

exports('RemoveOverride', function(owner)
    return DexWeatherSync.RemoveOverride(owner)
end)

exports('GetCurrentWeather', function()
    return DexWeatherSync.Weather:GetEffectiveState()
end)

exports('GetCurrentTime', function()
    return DexWeatherSync.Time:GetEffectiveState()
end)

RegisterNetEvent('Renewed-Weathersync:client:disableSync', function(owner, override)
    DexWeatherSync.Disable(owner or 'server_event', override)
end)

RegisterNetEvent('Renewed-Weathersync:client:enableSync', function(owner)
    DexWeatherSync.Enable(owner or 'server_event')
end)

AddEventHandler('esx:onPlayerLogout', function()
    DexWeatherSync.Disable('framework_character')
end)

RegisterNetEvent('esx:playerLoaded', function()
    DexWeatherSync.Enable('framework_character')
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    DexWeatherSync.Disable('framework_character')
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    DexWeatherSync.Enable('framework_character')
end)

RegisterNetEvent('qbx_core:client:playerLoggedOut', function()
    DexWeatherSync.Disable('framework_character')
end)

RegisterNetEvent('qbx_core:client:playerLoggedIn', function()
    DexWeatherSync.Enable('framework_character')
end)

CreateThread(function()
    while not NetworkIsSessionStarted() do
        Wait(100)
    end

    Wait(math.max(0, SharedConfig.sync.playerReadyDelay or 1500))

    LocalPlayer.state:set(Constants.state.playerSync, {
        enabled = true,
        reason = nil,
        framework = DexWeatherSync.framework,
        blockers = 0,
    }, true)

    DexWeatherSync.Refresh(true)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= cache.resource then return end

    DexWeatherSync.Snow:SetEnabled(false)
    SetArtificialLightsState(false)
    SetArtificialLightsStateAffectsVehicles(false)
end)
