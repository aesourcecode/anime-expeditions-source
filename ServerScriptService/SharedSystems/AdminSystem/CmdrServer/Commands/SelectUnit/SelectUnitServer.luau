local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

const STARTER_UNIT_LIST = { "Luffy", "Goku", "Sasuke" }

return function(context)
    Nodes.PROMPT_CHOOSE_STARTER_UNIT:FireClient(context.Executor, STARTER_UNIT_LIST)
    return "Success"
end
