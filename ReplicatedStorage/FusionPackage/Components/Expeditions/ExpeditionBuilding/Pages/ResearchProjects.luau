local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    ResearchProjectProcessor = require(Package.Components.Processors.Expeditions.ResearchProject),
    ResearchProjectLabel = require(Package.Components.Expeditions.ExpeditionBuilding.ResearchProjectLabel)
}

type Properties = {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local buildingStates = props.BuildingStates
    local researchProjects = Dependencies.Information.Expeditions.Buildings.ResearchLab.Projects
    local playerProjects = scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Projects")

    local orderedProjects = scope:Computed(function(use, scope: typeof(scope))
        local researchProjects = use(researchProjects) or {}
        local unlockedUpgrade = use(buildingStates.Upgrade) or 0
        local output = {}

        for projectName, projectInfo in researchProjects do
            table.insert(output, projectName)
        end
        table.sort(output, function(a, b)
            local infoA, infoB = researchProjects[a], researchProjects[b]

            local requiredUpgradeA = infoA.RequiredBuildingUpgrade or 0
            local requiredUpgradeB = infoB.RequiredBuildingUpgrade or 0
            local isUnlockedA = unlockedUpgrade >= requiredUpgradeA
            local isUnlockedB = unlockedUpgrade >= requiredUpgradeB

            if isUnlockedA ~= isUnlockedB then
                return isUnlockedA
            end
            if requiredUpgradeA ~= requiredUpgradeB then
                return requiredUpgradeA < requiredUpgradeB
            end
            return a < b
        end)
        return output
    end)
    local activeProject = scope:Computed(function(use, scope: typeof(scope))
        local playerProjects = use(playerProjects) or {}

        for projectName, projectData in playerProjects do
            if projectData.Active then
                return projectName
            end
        end
    end)
    local activeProjectStates = scope:ResearchProjectProcessor({
        Project = activeProject,
        BuildingStates = buildingStates
    })

    -- Styling
    local gradient = props.Gradient

    return {
        Title = scope:GlowTextLabel({
            AutomaticSize = Enum.AutomaticSize.XY,
            Text = "Research Projects",
            TextSize = 20,
            TextGradient = gradient,
            GradientRotation = 90,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
            LayoutOrder = 20
        }),
        Description = scope:StyledTextLabel({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = `Activate a {Utils.weight(Utils.transparency("Research Project", 0), "ExtraBold")} to begin collecting {Utils.weight(
                Utils.transparency("Project Points", 0),
                "ExtraBold"
            )} from Expedition enemies!\n`
                .. `Collect enough {Utils.weight(Utils.transparency("Project Points", 0), "ExtraBold")} to receive the project's rewards!`,
            TextSize = 18,
            TextTransparency = 0.25,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
            LayoutOrder = 25,

            [Children] = scope:New "UIPadding" {
                PaddingTop = UDim.new(0, -6)
            }
        }),
        Projects = scope:DarkGrayVirtualScroller({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            BackgroundTransparency = 1,
            ItemCount = scope:Length(orderedProjects),
            ItemHeight = 104,
            ItemPadding = 8,
            LayoutOrder = 30,

            RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                local scope = innerScope(scope, Fusion, State, Components)
                local project = scope:KeyOf(orderedProjects, index)
                local projectStates = scope:ResearchProjectProcessor({
                    Project = project,
                    BuildingStates = buildingStates
                })

                return scope:ResearchProjectLabel({
                    ProjectStates = projectStates,
                    BuildingStates = buildingStates,
                    Selected = projectStates.IsActive
                })
            end,

            [Children] = scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        }),
        Title2 = scope:GlowTextLabel({
            AutomaticSize = Enum.AutomaticSize.XY,
            Text = "Active Project",
            TextSize = 20,
            TextGradient = gradient,
            GradientRotation = 90,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
            LayoutOrder = 40
        }),
        ActiveProject = scope:ResearchProjectLabel({
            Project = activeProject,
            BuildingStates = buildingStates,
            LayoutOrder = 50
        })
    }
end
