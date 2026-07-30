-- Defensive bootstrap for client modules.
-- Real controllers replace these placeholders as their files finish loading.
DexWeatherSync = DexWeatherSync or {}

local function createController(defaults)
    local controller = defaults or {}

    function controller:GetEffectiveState()
        return nil
    end

    function controller:Apply()
        return false
    end

    function controller:Verify()
        return false
    end

    controller.placeholder = true
    return controller
end

DexWeatherSync.Weather = DexWeatherSync.Weather or createController({
    bucket = tonumber(LocalPlayer.state.dexRoutingBucket) or 0,
})

DexWeatherSync.Time = DexWeatherSync.Time or createController()

DexWeatherSync.Snow = DexWeatherSync.Snow or {
    placeholder = true,
    SetEnabled = function() return false end,
    Disable = function() return false end,
}

DexWeatherSync.Blackout = DexWeatherSync.Blackout or createController()
