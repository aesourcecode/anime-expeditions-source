local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, isPremium)
    Nodes.SET_BATTLEPASS_PREMIUM:InvokeSelf(player, Information.Battlepass.CurrentSeason, isPremium)
    return "success"
end
