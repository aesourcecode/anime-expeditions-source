local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(context, player: Player?)
    local executor = context.Executor
    local playerToReset = player or executor

    if executor ~= playerToReset and not Information:IsTrusted(context.Executor) then
        return "No access. You can't reset someone else data."
    end

    Nodes.WIPE_PLAYER:FireSelf(playerToReset)
    return "success"
end
