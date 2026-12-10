local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

type Properties = {
    Building: Fusion.UsedAs<string>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local buildingInfo = scope:KeyOf(Dependencies.Information.Expeditions.Buildings, props.Building)
    local upgrades = scope:KeyOf(Dependencies.Information.Expeditions.BuildingUpgrades, props.Building)

    local expeditionData = scope:KeyOf(Dependencies.PlayerData, "ExpeditionData")
    local buildingData = scope:KeyOf(expeditionData, "Buildings", props.Building)
    local hasBuilding = scope:IsValid(buildingData)

    local buildingType = scope:KeyOf(buildingInfo, "Type")
    local displayName = scope:Fallback(scope:KeyOf(buildingInfo, "Name"), props.Building)
    local description = scope:KeyOf(buildingInfo, "Description")
    local gradient = scope:Switch(props.Building)(Colors.Gradients, Colors.Gradients.BrightBlue)
    local icon = scope:KeyOf(buildingInfo, "Icon")

    -- Upgrades
    local currentUpgrade = scope:Fallback(scope:KeyOf(buildingData, "Upgrade"), 0)
    local upgradeInfo = scope:KeyOf(upgrades, currentUpgrade)
    local maxUpgrade = scope:Length(upgrades)
    local maxUpgradeInfo = scope:KeyOf(upgrades, maxUpgrade)

    local nextUpgrade = scope:Computed(function(use, scope: typeof(scope))
        local currentUpgrade = use(currentUpgrade) or 0
        return currentUpgrade + 1
    end)
    local nextUpgradeInfo = scope:KeyOf(upgrades, nextUpgrade)
    local upgradeCost = scope:KeyOf(nextUpgradeInfo, "Cost")
    local isMaxed = scope:IsInvalid(nextUpgradeInfo)

    return {
        Building = props.Building,
        HasBuilding = hasBuilding,
        Info = buildingInfo,
        Data = buildingData,

        Type = buildingType,
        Name = displayName,
        Description = description,
        Gradient = gradient,
        Icon = icon,

        -- Upgrades
        Upgrades = upgrades,
        Upgrade = currentUpgrade,
        UpgradeInfo = upgradeInfo,
        NextUpgrade = nextUpgrade,
        MaxUpgrade = maxUpgrade,
        MaxUpgradeInfo = maxUpgradeInfo,
        IsMaxed = isMaxed,

        NextUpgradeInfo = nextUpgradeInfo,
        UpgradeCost = upgradeCost
    }
end

export type State = typeof(processor())
return processor
