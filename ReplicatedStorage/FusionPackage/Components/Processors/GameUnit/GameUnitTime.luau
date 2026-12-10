local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

--[[
The time on a unit's own clock, for anything stamped on it: its local cooldowns, its
timers, its stun and the buffs it holds. A unit's clock is match time until the unit is
slowed or stopped (server Unit.AddTimeScale), from when it publishes `Clock`, how to get
its time from the match's SessionTime.

Shared cooldowns and status effects are stamped on match time: use SessionTime for those.
]]

export type Clock = {
    Scale: number, -- the unit's speed against match time
    Offset: number
}

type Properties = {
    -- Either the unit's id or its replicated data
    GameUnitID: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{ Clock: Clock? }>?
}

local function processor(scope: Fusion.Scope, props: Properties): Fusion.Computed<number?>
    local scope = innerScope(scope, Fusion, State)

    local unitModel = scope:KeyOf(Dependencies.GameUnitModels, props.GameUnitID)
    local gameUnitData = scope:Fallback(props.Data, scope:KeyOf(Dependencies.GameUnits, unitModel))
    local clock = scope:KeyOf(gameUnitData, "Clock")
    local sessionTime = scope:KeyOf(Dependencies.GameState, "SessionTime")

    return scope:Computed(function(use)
        local sessionTime = use(sessionTime)
        local clock: Clock? = use(clock)
        if not sessionTime or not clock then
            return sessionTime
        end
        return sessionTime * clock.Scale + clock.Offset
    end)
end

return processor
