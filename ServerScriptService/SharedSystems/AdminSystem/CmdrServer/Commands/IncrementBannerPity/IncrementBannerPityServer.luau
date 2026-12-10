local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, bannerId, amount)
    Nodes.SET_BANNER_PITY:FireSelf(player, bannerId, amount)
    return "success"
end
