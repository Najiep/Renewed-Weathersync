local Compatibility = lib.load('config.compatibility')
if not Compatibility.qbWeathersync then return end

RegisterNetEvent('qb-weathersync:client:DisableSync', function()
    DexWeatherSync.Disable('qb-weathersync')
end)

RegisterNetEvent('qb-weathersync:client:EnableSync', function()
    DexWeatherSync.Enable('qb-weathersync')
end)
