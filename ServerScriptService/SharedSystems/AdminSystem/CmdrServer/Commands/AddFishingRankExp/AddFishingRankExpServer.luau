local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, exp)
    local fishingEvent = Nodes.EVENT_GET:InvokeSelf("SummerFishingEvent")
    fishingEvent:AddFishingExp(player, exp)
    return "success"
end
