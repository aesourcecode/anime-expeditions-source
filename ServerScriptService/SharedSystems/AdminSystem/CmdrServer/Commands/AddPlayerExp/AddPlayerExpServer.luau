local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, exp)
    Nodes.PLAYER_ADD_EXP:InvokeSelf(player, exp)
    return "success"
end
