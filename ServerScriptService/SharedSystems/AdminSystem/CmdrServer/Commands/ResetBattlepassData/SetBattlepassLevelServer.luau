local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player)
    Nodes.RESET_BATTLEPASS_DATA:InvokeSelf(player, Information.Battlepass.CurrentSeason)
    return "success"
end
