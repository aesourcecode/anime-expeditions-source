local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

local function Intro(
    scope: Fusion.Scope,
    tweenInfo: Fusion.UsedAs<TweenInfo>?,
    startDelay: number?,
    enabled: Fusion.UsedAs<boolean>?
): Fusion.Spring<number>
    local scope = Fusion.innerScope(scope, Fusion)
    local goal = scope:Value(0)
    local output = scope:Tween(goal, tweenInfo)

    scope:Observer(enabled):onBind(function()
        if peek(enabled) ~= false then
            table.insert(
                scope,
                task.delay(startDelay or 0, function()
                    goal:set(1)
                end)
            )
        else
            goal:set(0)
        end
    end)

    return output
end

return Intro
