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
local Observer = Fusion.Observer
local RenderContext = require(FusionPackage.Utils.RenderContext)

local State = require(FusionPackage.Shared.TooltipState) :: any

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
    kind = "Tooltip",
    stage = "observer",
    apply = function(
        self: Fusion.SpecialKey,
        scope: Fusion.Scope,
        tooltip: string | GuiObject | (scope: Fusion.Scope) -> GuiObject,
        applyTo: Instance
    )
        local state = peek(State)
        local context = RenderContext.get(scope)
        if context then
            local function update()
                state[applyTo] = if not peek(context.Active) then nil else tooltip
                queueFlush()
            end
            Observer(scope, context.Active):onBind(update)
            Observer(scope, context.Generation):onChange(update)
        else
            state[applyTo] = tooltip
            queueFlush()
        end

        table.insert(scope, function()
            state[applyTo] = nil
            queueFlush()
        end)
    end
}
