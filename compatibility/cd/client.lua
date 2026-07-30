local Compatibility = lib.load('config.compatibility')
if not Compatibility.cdEasytime then return end

RegisterNetEvent('cd_easytime:PauseSync', function(toggle)
    if toggle then
        DexWeatherSync.Disable('cd_easytime')
    else
        DexWeatherSync.Enable('cd_easytime')
    end
end)
