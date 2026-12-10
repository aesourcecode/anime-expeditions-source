local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ResearchTree = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree
local UpgradeInfo = ResearchTree.UpgradeInfo
local Components = {
    RequirementProcessor = require(Package.Components.Processors.Requirements),
    ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
}

export type Properties = {
    UpgradeKey: Fusion.UsedAs<string>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local upgradeKey = props.UpgradeKey
    local unlockedUpgrades = scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Upgrades")

    local baseUpgradeKey = scope:Switch(upgradeKey)(ResearchTree.BaseNameMap, upgradeKey)
    local nextUpgradeKey = scope:Computed(function(use, scope: typeof(scope))
        local unlockedUpgrades = use(unlockedUpgrades)
        local baseUpgradeKey = use(baseUpgradeKey)
        return ResearchTree:GetNextUpgradeKey(unlockedUpgrades, baseUpgradeKey)
    end)
    local upgradeLevel = scope:Computed(function(use, scope: typeof(scope))
        local unlockedUpgrades = use(unlockedUpgrades)
        local baseUpgradeKey = use(baseUpgradeKey)
        return ResearchTree:GetCurrentLevel(unlockedUpgrades, upgradeKey)
    end)
    local displayInfo = scope:Computed(function(use, scope: typeof(scope))
        local unlockedUpgrades = use(unlockedUpgrades)
        local upgradeKey = use(upgradeKey)
        return ResearchTree:GetDisplayInfo(unlockedUpgrades, upgradeKey)
    end)

    local upgradeInfo = scope:KeyOf(UpgradeInfo, upgradeKey)
    local currentUpgradeKey = scope:Computed(function(use)
        local unlockedUpgrades = use(unlockedUpgrades)
        local baseUpgradeKey = use(baseUpgradeKey)
        return ResearchTree:GetUpgradeKey(unlockedUpgrades, baseUpgradeKey, 0)
    end)

    local currentInfo = scope:TKeyOf(UpgradeInfo, { currentUpgradeKey }, upgradeInfo)

    local nextInfo = scope:TKeyOf(UpgradeInfo, { nextUpgradeKey }, currentInfo)
    local isUnlocked = scope:Or(scope:KeyOf(unlockedUpgrades, upgradeKey), scope:KeyOf(upgradeInfo, "Root"))

    local requiredBuildingUpgrade = scope:KeyOf(nextInfo, "RequiredBuildingUpgrade")
    local buildingStates = scope:ExpeditionBuildingProcessor({
        Building = "ResearchLab"
    })
    local requirementStates = scope:RequirementProcessor({
        Requirements = scope:KeyOf(nextInfo, "Requirements")
    })
    local lockedReason = scope:Computed(function(use, scope: typeof(scope))
        local unlockedUpgrades = use(unlockedUpgrades)
        local upgradeKey = use(nextUpgradeKey)
        local buildingUpgrade = use(buildingStates.Upgrade) or 0
        local isUnlockable, reason = ResearchTree:CanUnlock(unlockedUpgrades, upgradeKey, buildingUpgrade)

        if not isUnlockable then
            return reason
        end
    end)
    local isUnlockable = scope:IsInvalid(lockedReason)

    local gradient = scope:KeyOf(upgradeInfo, "Gradient")
    local statusGradient = scope:Computed(function(use, scope: typeof(scope))
        local gradient = use(gradient)

        if use(isUnlocked) then
            return gradient or Colors.Gradients.Gold
        end
        if not use(isUnlockable) then
            return Colors.Gradients.DarkGrey
        end

        if not gradient then
            return Colors.Gradients.Grey
        end

        local keypoints = gradient.Keypoints
        local newKeypoints = {}
        for i, kp in keypoints do
            local h, s, v = kp.Value:ToHSV()
            newKeypoints[i] = ColorSequenceKeypoint.new(kp.Time, Color3.fromHSV(h, s, v * 0.4))
        end
        return ColorSequence.new(newKeypoints)
    end)

    return Utils.merge(props, {
        Name = scope:KeyOf(nextInfo, "Name"),
        CurrentLevel = scope:KeyOf(displayInfo, "CurrentLevel"),
        MaxLevel = scope:KeyOf(displayInfo, "MaxLevel"),
        IsMaxed = scope:KeyOf(displayInfo, "IsMaxed"),
        IsUnlockable = isUnlockable,
        IsUnlocked = isUnlocked,
        LockedReason = lockedReason,

        UpgradeKey = upgradeKey,
        NextUpgradeKey = nextUpgradeKey,
        UpgradeInfo = upgradeInfo,

        CurrentInfo = currentInfo,
        NextInfo = nextInfo,
        RequiredBuildingUpgrade = requiredBuildingUpgrade,
        Requires = scope:KeyOf(nextInfo, "Requires"),

        Icon = scope:KeyOf(nextInfo, "Icon"),
        Gradient = gradient,
        StatusGradient = statusGradient,
        RequirementStates = requirementStates,
        ResearchLabStates = buildingStates
    })
end

export type State = typeof(processor())
return processor
