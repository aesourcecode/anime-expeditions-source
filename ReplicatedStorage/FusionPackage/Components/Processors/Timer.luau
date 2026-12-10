local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    StartTime: number?,
    Duration: number?,
    PauseTime: number?,
    Reverse: boolean?,
    -- The time StartTime was stamped on, when that isn't match time (see GameUnitTime)
    Now: number?
}
local function processor(scope: Fusion.Scope, data: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State)

    local startTime = scope:KeyOf(data, "StartTime")
    local pauseTime = scope:KeyOf(data, "PauseTime")
    local duration = scope:KeyOf(data, "Duration")
    local isReverse = scope:KeyOf(data, "Reverse")
    local now = scope:KeyOf(data, "Now")
    local sessionTime = scope:KeyOf(Dependencies.GameState, "SessionTime")

    local timeLeft = scope:Computed(function(use, scope: typeof(scope))
        local startTime = use(startTime) or 0
        local sessionTime = use(pauseTime) or use(now) or use(sessionTime) or 1
        local duration = use(duration) or 1
        local timeElapsed = sessionTime - startTime
        return math.clamp(duration - timeElapsed, 0, duration)
    end)
    local progress = scope:Computed(function(use, scope: typeof(scope))
        local timeLeft = use(timeLeft) or 0
        local duration = use(duration) or 1
        local progress = math.clamp((duration - timeLeft) / duration, 0, 1)

        if use(isReverse) then
            return 1 - progress
        end
        return progress
    end)

    return {
        SessionTime = sessionTime,
        StartTime = startTime,
        Duration = duration,
        TimeLeft = timeLeft,
        Progress = progress,
        IsPaused = scope:IsValid(pauseTime)
    }
end

export type State = typeof(processor())
return processor
