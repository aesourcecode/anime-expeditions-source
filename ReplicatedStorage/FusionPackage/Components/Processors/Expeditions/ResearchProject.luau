local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
export type Properties = {
    Project: Fusion.UsedAs<string>?,
    BuildingStates: ExpeditionBuildingProcessor.State,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local buildingStates = props.BuildingStates

    local playerProjects = scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Projects")
    local projectData = scope:KeyOf(playerProjects, props.Project)
    local projectInfo = scope:KeyOf(Dependencies.Information.Expeditions.Buildings.ResearchLab.Projects, props.Project)

    -- Progress
    local requiredPoints = scope:KeyOf(projectInfo, "RequiredPoints")
    local currentPoints = scope:KeyOf(projectData, "Progress")
    local progress = scope:Computed(function(use, scope: typeof(scope))
        local requiredPoints = use(requiredPoints) or 1
        local currentPoints = use(currentPoints) or 0
        return math.clamp(currentPoints / requiredPoints, 0, 1)
    end)

    -- Rewards
    local rewards = scope:KeyOf(projectInfo, "Rewards")
    local primaryReward = scope:KeyOf(rewards, 1)

    -- Required Upgrade
    local requiredUpgrade = scope:KeyOf(projectInfo, "RequiredBuildingUpgrade")
    local isLocked = scope:IsLessThan(buildingStates.Upgrade, requiredUpgrade)

    return {
        Project = props.Project,
        HasProject = scope:IsValid(projectInfo),
        Name = scope:KeyOf(projectInfo, "Name"),
        Description = scope:KeyOf(projectInfo, "Description"),
        RequiredPoints = requiredPoints,
        RequiredUpgrade = requiredUpgrade,
        IsLocked = isLocked,
        Rewards = rewards,
        PrimaryReward = primaryReward,

        IsActive = scope:KeyOf(projectData, "Active"),
        CurrentPoints = currentPoints,
        Progress = progress,
        ProgressText = scope:Computed(function(use, scope: typeof(scope))
            local requiredPoints = use(requiredPoints) or 1
            local currentPoints = use(currentPoints) or 0
            return `{Utils.formatNumber(currentPoints)} / {Utils.formatNumber(requiredPoints)}`
        end)
    }
end

export type State = typeof(processor())
return processor
