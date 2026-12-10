local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, level)
    Nodes.SET_BATTLEPASS_LEVEL:InvokeSelf(player, Information.Battlepass.CurrentSeason, level)
    return "success"
end
