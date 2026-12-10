local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, lightingConfigName)
    Nodes.CHANGE_LIGHTING:FireClient(player, lightingConfigName)
end
