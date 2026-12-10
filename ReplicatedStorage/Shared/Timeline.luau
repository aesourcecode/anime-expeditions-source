local RunService = game:GetService("RunService")

local Shared = script.Parent
local TimeManager = require(Shared:WaitForChild("TimeManager"))

-- Runs a skill's VFX events at set times, on its TimeManager clock (game and attack
-- speed)
local Timeline = {}

export type Event = {
    Time: number,
    action: () -> ()
}

-- Returns the Heartbeat connection; give it to the skill's VFXMaid so a cut skill stops
-- firing events
function Timeline.Play(timeManager: TimeManager.Class, events: { Event }): RBXScriptConnection
    local queue = table.clone(events)
    table.sort(queue, function(a, b)
        return a.Time < b.Time
    end)

    local startTime = timeManager.Time
    local nextEvent = 1

    local connection
    connection = RunService.Heartbeat:Connect(function()
        local elapsed = timeManager.Time - startTime

        while nextEvent <= #queue and elapsed >= queue[nextEvent].Time do
            task.spawn(queue[nextEvent].action)
            nextEvent += 1
        end

        if nextEvent > #queue then
            connection:Disconnect()
        end
    end)

    return connection
end

-- When the last event fires. A skill's VFX are cleaned up shortly after its Start
-- returns, so Start should wait this long after Play
function Timeline.GetLength(events: { Event }): number
    local length = 0
    for _, event in events do
        length = math.max(length, event.Time)
    end
    return length
end

return Timeline
