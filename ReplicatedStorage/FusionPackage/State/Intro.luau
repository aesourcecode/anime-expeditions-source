local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local RenderContext = require(Package.Utils.RenderContext)
local peek = Fusion.peek

local function Intro(
    scope: Fusion.Scope,
    speed: Fusion.UsedAs<number>?,
    damping: Fusion.UsedAs<number>?,
    startDelay: number?,
    enabled: Fusion.UsedAs<boolean>?,
    disableOutro: boolean?
): Fusion.Spring<number>
    local scope = Fusion.innerScope(scope, Fusion)
    if RenderContext.get(scope) ~= nil then
        -- Reusable views show settled content instead of inheriting or replaying a
        -- previous row's entrance. Keep a real Spring for existing consumers.
        local output = scope:Spring(1)
        local function staySettled() end
        output.setPosition = staySettled
        output.setVelocity = staySettled
        output.addVelocity = staySettled
        return output
    end
    local goal = scope:Value(0)
    local output = scope:Spring(goal, speed, damping)
    local thread

    scope:Observer(enabled):onBind(function()
        if thread then
            task.cancel(thread)
            thread = nil
        end
        if peek(enabled) ~= false then
            thread = task.delay(peek(startDelay) or 0, function()
                goal:set(1)
            end)
        elseif not disableOutro then
            goal:set(0)
        end
    end)

    table.insert(scope, function()
        if thread then
            task.cancel(thread)
            thread = nil
        end
    end)

    return output
end

return Intro
