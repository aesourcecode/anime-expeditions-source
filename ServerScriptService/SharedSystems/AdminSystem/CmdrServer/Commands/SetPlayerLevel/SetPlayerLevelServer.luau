local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, level)
    local totalExp = Information.PlayerLevelInfo:GetTotalLevelEXP(level)
    Nodes.PLAYER_SET_EXP:InvokeSelf(player, totalExp)
    return "success"
end
