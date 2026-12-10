local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, health: number)
    Nodes.SET_SHOWCASE_ZONE_HEALTH:InvokeSelf(context.Executor, health)
    return "success"
end
