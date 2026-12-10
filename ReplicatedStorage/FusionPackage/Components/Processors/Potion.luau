local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

export type Properties = {
    Potion: Fusion.UsedAs<string>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local osTime = scope:ServerTime()
    local itemStates = scope:ItemProcessor({
        Asset = props.Potion
    })

    local potion = props.Potion or ""
    local data = scope:KeyOf(Dependencies.PlayerData, "PotionData", potion)
    local remainingTime = scope:KeyOf(data, "RemainingTime")
    local startTime = scope:KeyOf(Dependencies.SessionData, "PotionStartTime", potion)
    local timeLeft = scope:Computed(function(use, scope: typeof(scope))
        local remainingTime = use(remainingTime) or 0
        local startTime = use(startTime) or 0
        local osTime = use(osTime) or 0
        return math.max(remainingTime - (osTime - startTime), 0)
    end)

    local stacks = scope:KeyOf(data, "Stacks")
    local info = scope:KeyOf(Dependencies.Information.Potions.List, potion)
    local duration = scope:KeyOf(info, "Duration")
    local hasDuration = scope:And(scope:IsValid(duration, "number"), scope:Not(scope:Output(math.isinf, duration)))
    local isActive = scope:Switch(hasDuration)({
        [false] = scope:IsGreaterThan(stacks, 0),
        [true] = scope:IsGreaterThan(timeLeft, 0)
    })

    return Utils.merge(itemStates, {
        RemainingTime = timeLeft,
        Stacks = stacks,
        IsActive = isActive,

        Duration = scope:KeyOf(info, "Duration"),
        HasDuration = duration
    })
end

export type State = typeof(processor())
return processor
