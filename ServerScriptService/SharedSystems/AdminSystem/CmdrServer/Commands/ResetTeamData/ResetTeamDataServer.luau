local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, player: Player?)
    local executor = context.Executor
    local playerToReset = player or executor

    if executor ~= playerToReset and not Information:IsTrusted(context.Executor) then
        return "No access. You can't reset someone else data."
    end

    local playerClass = PlayerClasses[player]
    playerClass:Set({ "TeamData" }, {})

    return "success"
end
