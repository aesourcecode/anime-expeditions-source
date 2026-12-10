local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    UnitsProcessor = require(script.Parent.Units),
    ItemsProcessor = require(script.Parent.Items),
    MapsTextProcessor = require(script.Parent.Maps),
    AreasTextProcessor = require(script.Parent.Areas),
    EventsTextProcessor = require(script.Parent.Events),
    QuestsTextProcessor = require(script.Parent.Quests),
    PortalsTextProcessor = require(script.Parent.Portals),
    RiftsTextProcessor = require(script.Parent.Rifts),
    BannersTextProcessor = require(script.Parent.Banners),
    EnemiesTextProcessor = require(script.Parent.Enemies),
    GamemodesTextProcessor = require(script.Parent.Gamemodes),
    QuestCategoriesTextProcessor = require(script.Parent.QuestCategories),
    ExpeditionBuildingsTextProcessor = require(script.Parent.ExpeditionBuildings)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return {
        scope:UnitsProcessor(props),
        scope:ItemsProcessor(props),
        scope:MapsTextProcessor(props),
        scope:AreasTextProcessor(props),
        scope:EventsTextProcessor(props),
        scope:QuestsTextProcessor(props),
        scope:PortalsTextProcessor(props),
        scope:RiftsTextProcessor(props),
        scope:BannersTextProcessor(props),
        scope:EnemiesTextProcessor(props),
        scope:GamemodesTextProcessor(props),
        scope:QuestCategoriesTextProcessor(props),
        scope:ExpeditionBuildingsTextProcessor(props)
    }
end
