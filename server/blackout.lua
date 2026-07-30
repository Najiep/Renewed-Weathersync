local Compatibility = lib.load('config.compatibility')
local Constants = require 'shared.constants'

DexWeatherServer = DexWeatherServer or {}

local Blackout = {
    state = {
        enabled = false,
        affectVehicles = false,
        source = 'startup',
        updatedAt = os.time(),
    },
}

local function publish()
    GlobalState[Constants.state.blackout] = Blackout.state

    if Compatibility.exposeLegacyGlobalState then
        GlobalState.blackOut = Blackout.state.enabled
    end

    return Blackout.state
end

function Blackout:SetGlobal(enabled, affectVehicles, source)
    self.state = {
        enabled = enabled == true,
        affectVehicles = affectVehicles == true,
        source = source or 'manual',
        updatedAt = os.time(),
    }

    return publish()
end

function Blackout:ToggleGlobal(source)
    return self:SetGlobal(not self.state.enabled, self.state.affectVehicles, source or 'toggle')
end

function Blackout:SetPlayer(playerId, enabled, source)
    playerId = tonumber(playerId)
    if not playerId or GetPlayerPing(playerId) <= 0 then
        return nil, 'invalid_player'
    end

    local player = Player(playerId)
    player.state:set(Constants.state.playerBlackout, {
        enabled = enabled == true,
        source = source or 'manual',
        updatedAt = os.time(),
    }, true)

    return player.state[Constants.state.playerBlackout]
end

function Blackout:Get()
    return self.state
end

DexWeatherServer.Blackout = Blackout
