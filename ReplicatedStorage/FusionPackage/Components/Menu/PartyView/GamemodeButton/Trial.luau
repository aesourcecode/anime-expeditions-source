local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local gamemodeStates = scope:GamemodeProcessor(props)
    local trialMapInfo = scope:Computed(function(use, scope: typeof(scope))
        local trialUnit = use(gamemodeStates.CurrentMap)
        if not trialUnit then
            return {}
        end
        return Dependencies.Information.UnitTrials:GetTrialMapData(trialUnit) or {}
    end)
    local mapStates = scope:MapProcessor({
        Gamemode = scope:KeyOf(trialMapInfo, "MapType"),
        MapName = scope:KeyOf(trialMapInfo, "MapName")
    })

    return {
        DisplayName = "Trials",
        Label = "Solo Challenges",
        Header = "Trial Rewards",
        Title = "Units & Equipment",
        Subtitle = "View requirements and rewards.",
        PreviewImage = mapStates.PreviewImage
    }
end
