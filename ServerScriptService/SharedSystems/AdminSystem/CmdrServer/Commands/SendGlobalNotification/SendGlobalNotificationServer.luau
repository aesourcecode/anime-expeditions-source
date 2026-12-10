local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, message)
    local player = context.Executor

    if not Information:IsTrusted(player) then
        return "no access"
    end

    Nodes.SEND_GLOBAL_ANNOUNCEMENT_PROMPT:FireSelf(player, message)
    return "sent"
end
