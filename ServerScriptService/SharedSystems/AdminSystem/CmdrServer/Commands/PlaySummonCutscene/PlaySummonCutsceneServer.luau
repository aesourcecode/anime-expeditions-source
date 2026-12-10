local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, unitName: string)
    Nodes.QUEUE_CUTSCENE:FireSelf(context.Executor, "SummonCutscene", { Asset = unitName })
    return "success"
end
