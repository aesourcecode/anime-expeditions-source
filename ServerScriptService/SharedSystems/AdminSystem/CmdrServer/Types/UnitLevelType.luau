local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

local invalidMessage = `Level must be from 1 to {Information.UnitLevelInfo.MaxLevel}.`

local unitLevel = {
    Transform = function(text)
        return tonumber(text)
    end,

    Validate = function(value)
        return value ~= nil and value == math.clamp(value, 1, Information.UnitLevelInfo.MaxLevel), invalidMessage
    end,

    Parse = function(value)
        return value
    end
}

return function(registry)
    registry:RegisterType("unitLevel", unitLevel)
end
