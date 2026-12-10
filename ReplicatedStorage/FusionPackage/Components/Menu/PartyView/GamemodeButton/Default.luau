local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode)
}

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local gamemodeStates = scope:GamemodeProcessor(props)
    local mapStates = scope:MapProcessor({
        MapName = gamemodeStates.CurrentMap,
        Gamemode = props.Gamemode
    })
    local hasActs = scope:IsGreaterThan(mapStates.ActCount, 1)

    return {
        Header = "Current Map",
        Title = mapStates.DisplayName,
        Subtitle = scope:Computed(function(use, scope: typeof(scope))
            if use(hasActs) then
                local clearedActs = use(mapStates.ClearedActs)
                local actCount = use(mapStates.ActCount)
                return `{clearedActs}/{actCount} Acts Cleared`
            end
            return "Available to Enter!"
        end),
        PreviewImage = mapStates.PreviewImage,

        Labels = {
            [1] = scope:Computed(function(use, scope: typeof(scope))
                if use(hasActs) then
                    local progress = use(gamemodeStates.Completion)
                    local roundedProgress = math.round(progress * 100)
                    return `Total Progress: {Utils.weight(`{roundedProgress}%`, "ExtraBold")}`
                end
            end)
        }
    }
end
