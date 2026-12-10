local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

local invalidMessage = `Level must be from 0 to {Information.Ascensions.MaxLevel}.`

local ascensionLevel = {
    Transform = function(text)
        return tonumber(text)
    end,

    Validate = function(value)
        return value ~= nil and value == math.clamp(value, 0, Information.Ascensions.MaxLevel), invalidMessage
    end,

    Parse = function(value)
        return value
    end
}

return function(registry)
    registry:RegisterType("ascensionLevel", ascensionLevel)
end
