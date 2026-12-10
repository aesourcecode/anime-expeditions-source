local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(_context, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player Class not found"
    end

    local run = playerClass:Get({ "ItemActivations", Rules.Item })
    if type(run) ~= "table" then
        return `{player.Name} has no 4th Gate run`
    end

    local nextStage = Rules.GetNextStage(run)
    local lines = {
        `--- 4th Gate for {player.Name} ({player.UserId}) ---`,
        `Active: {Rules.IsActive(run)}`,
        `Completed: {run.Completed == true}`,
        `Clears: {Rules.GetClearCount(run)}/{Rules.StageCount}`,
        `Next stage: {if nextStage then Rules.StageNames[nextStage] else "none (reward pending or done)"}`,
        `Run Id: {run.Id}`,
        `Activated: {if run.ActivatedAt then os.date("!%Y-%m-%d %H:%M UTC", run.ActivatedAt) else "unknown"}`
    }
    return table.concat(lines, "\n")
end
