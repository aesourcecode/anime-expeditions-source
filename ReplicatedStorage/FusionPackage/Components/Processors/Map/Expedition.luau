local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map)
}
export type Properties = {
    DifficultyLevel: Fusion.UsedAs<string>?
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties?>)
    local scope = innerScope(scope, Fusion, State, Components)

    local mapStates = scope:MapProcessor(props)
    local difficultyLevel = scope:KeyOf(props, "DifficultyLevel")
    local gameModifiers = scope:Fallback(scope:KeyOf(props, "GameModifiers"), mapStates.GameModifiers)
    local isMASTRR = scope:KeyOf(props, "MASTRR")
    local event = scope:KeyOf(props, "Event")

    local rewards = scope:Computed(function(use)
        local mapName = use(mapStates.MapName)
        local difficultyLevel = use(difficultyLevel)
        local nodeTypes = if use(event) == "TrunksEVO" then { Checkpoint = true, Elite = true } else nil
        return Dependencies.Information.Expeditions:GetRewardPreview(mapName, difficultyLevel, nodeTypes)
    end)

    return Utils.merge(mapStates, {
        Rewards = rewards,
        GameModifiers = gameModifiers,
        MASTRR = isMASTRR,

        DifficultyLabel = scope:Computed(function(use, scope: typeof(scope))
            local difficultyLevel = use(difficultyLevel) or 1
            return `Difficulty {difficultyLevel}`
        end),
        DifficultyGradient = scope:Switch(difficultyLevel)({
            Default = Colors.Gradients.Normal,
            [2] = Colors.Gradients.Hard,
            [3] = Colors.Gradients.Nightmare
        })
    })
end

export type State = typeof(processor())
return processor
