--[[

EnemyInterval

Runs callbacks against enemy time while keeping Heartbeat ownership with the enemy's Maid.
This dependency-light helper lets modifiers schedule intervals without importing unit
selection utilities or the enemy implementation.

--]]

const Maid = require("@packages/Maid")
const RunService = game:GetService("RunService")

export type Enemy = {
    Maid: Maid.Class,
    TimeManager: { Time: number }
}

return function(enemy: Enemy, interval: number, callback: (TotalExecutions: number) -> number?): RBXScriptConnection
    local lastTime = enemy.TimeManager.Time
    local totalExecutions = 0

    const connection = RunService.Heartbeat:Connect(function()
        if enemy.TimeManager.Time - lastTime >= interval then
            const success, newInterval = pcall(callback, totalExecutions)
            if not success then
                warn(newInterval, debug.traceback())
            elseif newInterval and tonumber(newInterval) then
                interval = newInterval
            end

            lastTime = enemy.TimeManager.Time
            totalExecutions += 1
        end
    end)
    enemy.Maid:Add(connection)
    return connection
end
