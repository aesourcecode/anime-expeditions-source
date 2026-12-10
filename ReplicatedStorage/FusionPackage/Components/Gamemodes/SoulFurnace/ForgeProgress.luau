-- Forge bar progress that fills smoothly between the server's whole-second countdown
-- ticks.

local Fusion = require("@packages/Fusion")
local peek = Fusion.peek
local innerScope = Fusion.innerScope

const TWEEN_INFO = TweenInfo.new(1, Enum.EasingStyle.Linear)

local function getProgress(secondsLeft: number, duration: number?): number
    return math.clamp(1 - secondsLeft / math.max(duration or 0, 1), 0, 1)
end

return function(scope: Fusion.Scope, secondsLeft: Fusion.StateObject<number?>, duration: Fusion.UsedAs<number?>)
    local scope = innerScope(scope, Fusion)

    -- Start where the current second began, then head for where the next tick lands. The
    -- last tick lands full as the forge completes.
    local goal = scope:Value(getProgress(peek(secondsLeft) or 0, peek(duration)))
    local progress = scope:Tween(goal, TWEEN_INFO)

    local function update()
        local seconds = peek(secondsLeft)
        if seconds then
            goal:set(getProgress(seconds - 1, peek(duration)))
        end
    end
    update()
    table.insert(scope, scope:Observer(secondsLeft):onChange(update))

    return progress
end
