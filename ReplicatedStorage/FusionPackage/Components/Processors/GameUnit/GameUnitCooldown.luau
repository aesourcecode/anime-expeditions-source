local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    GameUnitTimeProcessor = require(Package.Components.Processors.GameUnit.GameUnitTime)
}

type Properties = {
    Name: Fusion.UsedAs<string>,
    GameUnitID: Fusion.UsedAs<string>?,
    GamePlayerID: Fusion.UsedAs<string>?,
    GameID: Fusion.UsedAs<string>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local gamePlayerId = scope:Fallback(props.GamePlayerID, scope:KeyOf(Dependencies.GamePlayerState, "ID"))
    local cooldown = scope:Fallback(
        scope:KeyOf(Dependencies.Cooldowns, props.GameUnitID, props.Name),
        scope:KeyOf(Dependencies.Cooldowns, gamePlayerId, props.Name),
        scope:KeyOf(Dependencies.Cooldowns, props.GameID, props.Name)
    )

    local sessionTime = scope:KeyOf(Dependencies.GameState, "SessionTime")
    local startTime = scope:KeyOf(cooldown, "StartTime")
    local duration = scope:KeyOf(cooldown, "Duration")
    local cooldownType = scope:KeyOf(cooldown, "Type")

    -- A unit's own (Local) cooldown is on the unit's clock; shared ones are on match time
    local unitTime = scope:GameUnitTimeProcessor({ GameUnitID = props.GameUnitID })

    local timeLeft = scope:Computed(function(use, scope: typeof(scope))
        local startTime = use(startTime) or 0
        local sessionTime = (if use(cooldownType) == "Local" then use(unitTime) else use(sessionTime)) or 0
        local duration = use(duration) or 0
        return math.max(startTime + duration - sessionTime, 0)
    end)
    local progress = scope:Computed(function(use, scope: typeof(scope))
        local timeLeft = use(timeLeft) or 0
        local duration = use(duration) or 1
        return if duration > 0 then math.clamp(1 - (timeLeft / duration), 0, 1) else 1
    end)
    local completed = scope:IsEqual(timeLeft, 0)

    return {
        Name = props.Name,
        StartTime = startTime,
        Duration = duration,
        TimeLeft = timeLeft,
        Progress = progress,
        Completed = completed,
        Type = cooldownType,
        HasCooldown = scope:IsValid(cooldown, "table")
    }
end

export type State = typeof(processor())
return processor
