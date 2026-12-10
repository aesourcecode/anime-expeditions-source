local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
}

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local gamemodeStates = scope:GamemodeProcessor({
        Gamemode = "Story"
    })
    local mapStates = scope:MapProcessor({
        MapName = gamemodeStates.CurrentMap,
        Gamemode = "Story"
    })

    return {
        Header = "",
        Title = "",
        Subtitle = "",
        PreviewImage = mapStates.PreviewImage
    }
end
