local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    TournamentId: Fusion.UsedAs<string>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local tournamentStates = scope:TournamentProcessor({
        TournamentId = "TowerOfGod"
    })
    local traitlessStates = scope:TournamentProcessor({
        TournamentId = "TowerOfGod_Traitless"
    })
    local clearedFloor = tournamentStates.HighestScore
    local currentFloor = scope:Computed(function(use)
        local clearedFloor = use(clearedFloor) or 0
        return clearedFloor + 1
    end)

    local clearedTraitlessFloor = traitlessStates.HighestScore
    local currentTraitlessFloor = scope:Computed(function(use)
        local clearedTraitlessFloor = use(clearedTraitlessFloor) or 0
        return clearedTraitlessFloor + 1
    end)

    local mapStates = scope:QueueDataProcessor({
        Gamemode = props.Gamemode,
        Floor = currentFloor
    })

    return {
        Header = scope:Output(string.format, "Floor %i • Traitless Floor %i", currentFloor, currentTraitlessFloor),
        Title = scope:Output(string.format, "Season %s", tournamentStates.DisplaySeason),
        Subtitle = "Resets every few major updates!",
        PreviewImage = mapStates.PreviewImage
    }
end
