--!nolint LocalUnused
--!nolint LocalShadow
local taskDefer = task.defer
local task = nil -- Disable usage of Roblox's task scheduler

--[[
    Constructs special keys for property tables which connect event listeners to
    an instance.
]]

local FusionPackage = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local xtypeof = Fusion.xtypeof
local innerScope = Fusion.innerScope
local doCleanup = Fusion.doCleanup
local peek = Fusion.peek

local State = require(FusionPackage.Shared.TooltipPositionState) :: any

local flushQueued = false
local function queueFlush()
    if flushQueued then
        return
    end
    flushQueued = true
    taskDefer(function()
        flushQueued = false
        State:set(peek(State))
    end)
end

return {
    type = "SpecialKey",
    kind = "TooltipPosition",
    stage = "observer",
    apply = function(self: Fusion.SpecialKey, scope: Fusion.Scope, position: Fusion.UsedAs<Vector2>, applyTo: Instance)
        local state = peek(State)
        state[applyTo] = position
        queueFlush()

        table.insert(scope, function()
            state[applyTo] = nil
            queueFlush()
        end)
    end
}
