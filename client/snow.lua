DexWeatherSync = DexWeatherSync or {}

local Snow = {
    enabled = false,
}

function Snow:SetEnabled(enabled)
    enabled = enabled == true
    if self.enabled == enabled then return end

    if enabled then
        lib.requestNamedPtfxAsset('core_snow', 5000)
        UseParticleFxAsset('core_snow')

        ForceSnowPass(true)
        SetForceVehicleTrails(true)
        SetForcePedFootstepsTracks(true)
        RequestScriptAudioBank('ICE_FOOTSTEPS', false)
        RequestScriptAudioBank('SNOW_FOOTSTEPS', false)
        WaterOverrideSetStrength(0.9)

        if GetResourceState('nve_iced_alamo') ~= 'missing' then
            RequestIpl('alamo_ice')
        end
    else
        ForceSnowPass(false)
        SetForceVehicleTrails(false)
        SetForcePedFootstepsTracks(false)
        ReleaseNamedScriptAudioBank('ICE_FOOTSTEPS')
        ReleaseNamedScriptAudioBank('SNOW_FOOTSTEPS')
        WaterOverrideSetStrength(0.5)
        RemoveNamedPtfxAsset('core_snow')

        if IsIplActive('alamo_ice') then
            RemoveIpl('alamo_ice')
        end
    end

    self.enabled = enabled
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= cache.resource then return end
    Snow:SetEnabled(false)
end)

DexWeatherSync.Snow = Snow
