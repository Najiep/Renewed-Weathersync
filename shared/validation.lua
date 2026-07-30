local Constants = require 'shared.constants'

local Validation = {}

local function clamp(value, minimum, maximum)
    value = tonumber(value)
    if not value then return minimum end
    if value < minimum then return minimum end
    if value > maximum then return maximum end
    return value
end

function Validation.weather(value)
    if type(value) ~= 'string' then return nil end
    value = value:upper()
    return Constants.weatherTypes[value] and value or nil
end

function Validation.hour(value)
    return math.floor(clamp(value, 0, 23))
end

function Validation.minute(value)
    return math.floor(clamp(value, 0, 59))
end

function Validation.duration(value, minimum, maximum)
    return math.floor(clamp(value, minimum or 1, maximum or 1440))
end

function Validation.scale(value, minimum, maximum)
    return math.floor(clamp(value, minimum or 2000, maximum or 60000))
end

function Validation.windSpeed(value)
    return clamp(value or 0.0, 0.0, 20.0)
end

function Validation.windDirection(value)
    value = tonumber(value) or 0.0
    value = value % 360.0
    return value
end

function Validation.rainLevel(value)
    if value == nil then return nil end
    return clamp(value, 0.0, 1.0)
end

function Validation.transition(value)
    return clamp(value or 60.0, 0.0, 300.0)
end

function Validation.boolean(value, fallback)
    if type(value) == 'boolean' then return value end
    return fallback == true
end

function Validation.playerId(value)
    value = tonumber(value)
    if not value or value < 1 then return nil end
    return math.floor(value)
end

function Validation.bucket(value)
    value = tonumber(value)
    if not value or value < 0 then return nil end
    return math.floor(value)
end

return Validation
