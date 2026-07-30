local Compatibility = lib.load('config.compatibility')
if not Compatibility.vSync then return end

RegisterNetEvent('vSync:toggle', function(enabled)
    if enabled then
        DexWeatherSync.Enable('vsync')
    else
        DexWeatherSync.Disable('vsync')
    end
end)
