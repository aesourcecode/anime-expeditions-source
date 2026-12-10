local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local RenderContext = require(Package.Utils.RenderContext)

local DEFAULT_STEP_TIME = 1 / 25

local clocks = {} :: {
    [number | false]: {
        Scope: Fusion.Scope,
        State: Fusion.Value<number>,
        DepedentCount: number
    }
}

local function getOsClock(externalScope: Fusion.Scope, stepTime: number | false)
    if not clocks[stepTime] then
        local scope = Fusion.scoped(Fusion)
        local value = scope:Value(os.clock())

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
                value:set(now)
            end)
        )

        clocks[stepTime] = {
            Scope = scope,
            State = value,
            DepedentCount = 0
        }
    end

    clocks[stepTime].DepedentCount += 1

    table.insert(externalScope, function()
        clocks[stepTime].DepedentCount -= 1

        if clocks[stepTime].DepedentCount <= 0 then
            clocks[stepTime].Scope:doCleanup()
            clocks[stepTime] = nil
        end
    end)
    return clocks[stepTime].State
end

return function(scope: Fusion.Scope, stepTime: (number | false)?): Fusion.Value<number> | Fusion.Computed<number>
    local stepTime = if stepTime == nil then DEFAULT_STEP_TIME else stepTime
    local context = RenderContext.get(scope)
    if context == nil then
        return getOsClock(scope, stepTime)
    end

    local heldTime = os.clock()
    -- This scope only changes with activity, not with clock ticks. Releasing it drops
    -- this view's provider reference when the view is parked.
    local activeClock = scope:Computed(function(use, activeScope)
        if use(context.Active) then
            return getOsClock(activeScope, stepTime)
        end
        return nil
    end)
    return scope:Computed(function(use)
        local clock = use(activeClock)
        if clock ~= nil then
            heldTime = use(clock)
        end
        return heldTime
    end)
end
