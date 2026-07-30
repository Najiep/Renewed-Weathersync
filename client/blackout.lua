local Constants = require 'shared.constants'

DexWeatherSync = DexWeatherSync or {}

local Blackout = {
    globalState = GlobalState[Constants.state.blackout] or {
        enabled = false,
        affectVehicles = false,
    },
    playerState = LocalPlayer.state[Constants.state.playerBlackout] or {
        enabled = false,
    },
    lastEnabled = nil,
    lastAffectVehicles = nil,
}

function Blackout:GetEffectiveState()
    return {
        enabled = self.globalState.enabled == true or self.playerState.enabled == true,
        affectVehicles = self.globalState.affectVehicles == true,
    }
end

function Blackout:Apply(state, force)
    state = state or self:GetEffectiveState()

    local enabled = state.enabled == true
    local affectVehicles = state.affectVehicles == true

    if not force
        and self.lastEnabled == enabled
        and self.lastAffectVehicles == affectVehicles
    then
        return
    end

    SetArtificialLightsState(enabled)
    SetArtificialLightsStateAffectsVehicles(affectVehicles)

    self.lastEnabled = enabled
    self.lastAffectVehicles = affectVehicles
end

AddStateBagChangeHandler(Constants.state.blackout, 'global', function(_, _, value)
    Blackout.globalState = value or {
        enabled = false,
        affectVehicles = false,
    }

    if DexWeatherSync.Refresh then DexWeatherSync.Refresh(false) end
end)

AddStateBagChangeHandler(Constants.state.playerBlackout, ('player:%s'):format(cache.serverId), function(_, _, value)
    Blackout.playerState = value or {
        enabled = false,
    }

    if DexWeatherSync.Refresh then DexWeatherSync.Refresh(false) end
end)

DexWeatherSync.Blackout = Blackout
