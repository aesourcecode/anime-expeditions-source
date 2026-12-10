local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, eventName)
    if not Information:IsTrusted(context.Executor) then
        return "no access"
    end

    Nodes.DUMP_INFORMATION:InvokeSelf(eventName)
    return "success"
end
