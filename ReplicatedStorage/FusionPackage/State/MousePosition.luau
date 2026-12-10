local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Fusion = require("@packages/Fusion")

local DEFAULT_STEP_TIME = 1 / 15

local states = {} :: {
    [number | false]: {
        Scope: Fusion.Scope,
        State: Fusion.Value<number>,
        DepedentCount: number
    }
}

local function getMousePosition(externalScope: Fusion.Scope, stepTime: number | false)
    if not states[stepTime] then
        local scope = Fusion.scoped(Fusion)

        local value = scope:Value(UserInputService:GetMouseLocation())

        local lastStep = os.clock()
        local disableStepTime = not stepTime

        table.insert(
            scope,
            RunService.Heartbeat:Connect(function()
                local now = os.clock()
                if not disableStepTime and now - lastStep < stepTime then
                    return
                end

                lastStep = now
                value:set(UserInputService:GetMouseLocation())
            end)
        )

        states[stepTime] = {
            Scope = scope,
            State = value,
            DepedentCount = 0
        }
    end

    states[stepTime].DepedentCount += 1

    table.insert(externalScope, function()
        states[stepTime].DepedentCount -= 1

        if states[stepTime].DepedentCount <= 0 then
            states[stepTime].Scope:doCleanup()
            states[stepTime] = nil
        end
    end)
    return states[stepTime].State
end

return function(scope: Fusion.Scope, stepTime: number?): Fusion.Value<number>
    return getMousePosition(scope, if stepTime == nil then DEFAULT_STEP_TIME else stepTime)
end
