local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}
export type Properties = {
    TrialUnit: Fusion.UsedAs<string>?
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties?>)
    local scope = innerScope(scope, Fusion, State, Components)

    local trialUnit = scope:KeyOf(props, "TrialUnit")
    local unitStates = scope:UnitProcessor({
        Asset = trialUnit
    })
    local trialInfo = scope:Computed(function(use, scope: typeof(scope))
        local trialUnit = use(trialUnit)
        return Dependencies.Information.UnitTrials:GetTrialInfo(trialUnit)
    end)
    local trialMapInfo = scope:Computed(function(use, scope: typeof(scope))
        local trialUnit = use(trialUnit)
        return Dependencies.Information.UnitTrials:GetTrialMapData(trialUnit)
    end)

    local featuredEquipment =
        scope:Fallback(scope:KeyOf(trialInfo, "FeaturedEquipment"), scope:KeyOf(trialMapInfo, "FeaturedEquipment"))
    local baseGamemode = scope:KeyOf(trialMapInfo, "MapType")
    local baseMapName = scope:KeyOf(trialMapInfo, "MapName")
    local baseMapInfo = scope:Computed(function(use, scope: typeof(scope))
        local baseGamemode = use(baseGamemode)
        local baseMapName = use(baseMapName)
        return Dependencies.Information.Maps:GetMapData(baseGamemode, baseMapName)
    end)

    local label = scope:Computed(function(use)
        local trialUnit = use(trialUnit)
        if not trialUnit then
            return
        end
        use(trialInfo)
        use(trialMapInfo)
        return Dependencies.Information.UnitTrials:GetDisplayName(trialUnit, use(unitStates.Name))
    end)

    return {
        MapInfo = scope:Merge(baseMapInfo, trialMapInfo),
        ActInfo = trialMapInfo,
        MapName = baseMapName,
        Gamemode = "Trial",
        Difficulty = scope:KeyOf(trialMapInfo, "Difficulties", 1),

        GameModifiers = scope:KeyOf(trialInfo, "GameModifiers"),
        EnemyResistances = scope:KeyOf(trialInfo, "EnemyResistances"),
        TeamPreset = scope:KeyOf(trialInfo, "TeamPreset"),
        FeaturedEquipment = featuredEquipment,
        GamemodeDisplayName = scope:Computed(function(use)
            return if use(featuredEquipment) then "Equipment Trial" else "Unit Trials"
        end),
        Waves = scope:KeyOf(trialMapInfo, "Waves"),

        Label = label
    }
end

export type State = typeof(processor())
return processor
