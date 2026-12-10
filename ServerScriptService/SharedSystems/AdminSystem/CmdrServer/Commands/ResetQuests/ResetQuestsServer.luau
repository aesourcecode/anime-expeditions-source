local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context)
    Nodes.QUEST_RESET_ALL:FireSelf(context.Executor)
    return "success"
end
