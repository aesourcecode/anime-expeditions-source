local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(level: number)
    return Information.PlayerLevelInfo:GetTotalLevelEXP(level)
end
