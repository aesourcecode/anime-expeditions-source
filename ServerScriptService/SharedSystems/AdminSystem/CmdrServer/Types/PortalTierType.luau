local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

local invalidMessage = `Tier must be from 1 to {Information.Portals.MaxTier}.`

local portalTier = {
    Transform = function(text)
        return tonumber(text)
    end,

    Validate = function(value)
        return value ~= nil and value == math.clamp(value, 1, Information.Portals.MaxTier), invalidMessage
    end,

    Parse = function(value)
        return value
    end
}

return function(registry)
    registry:RegisterType("portaltier", portalTier)
end
