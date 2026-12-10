local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local ResearchProjectProcessor = require(Package.Components.Processors.Expeditions.ResearchProject)
local Components = {
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ResearchProjectProcessor = require(Package.Components.Processors.Expeditions.ResearchProject)
}

type Properties = DarkGrayBlock.Properties & ResearchProjectProcessor.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    ProjectStates: ResearchProjectProcessor.State,
    Selected: Fusion.UsedAs<boolean>?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 104),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 16),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates: ExpeditionBuildingProcessor.State = props.BuildingStates
    local projectStates: ResearchProjectProcessor.State = props.ProjectStates or scope:ResearchProjectProcessor(props)

    -- Functions
    local function onActivateProject()
        Actions.ExpeditionBuilding_ActivateProject(peek(projectStates.Project))
    end

    return scope:DarkGrayBlock(Utils.merge(
        props,
        {
            Content = {
                props.Content,

                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 8),
                    PaddingRight = UDim.new(0, 12)
                },
                scope:RewardSlot({
                    Size = UDim2.fromOffset(88, 88),
                    RewardEntry = projectStates.PrimaryReward,
                    Interactable = projectStates.HasProject,
                    Shining = projectStates.IsActive
                }),
                scope:Block({
                    AutomaticSize = Enum.AutomaticSize.Y,
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Switch(projectStates.HasProject)({
                                [true] = projectStates.Name,
                                [false] = "No Project"
                            }),
                            TextSize = 26,
                            TextGradient = scope:ScrollingGradient({
                                ColorSequence = scope:Switch(projectStates.IsActive)({
                                    Default = Colors.Gradients.SolidWhite,
                                    [true] = buildingStates.Gradient
                                }),
                                Keypoints = 4,
                                Disabled = scope:Not(projectStates.IsActive)
                            }),
                            GradientRotation = 0,
                            TextXAlignment = Enum.TextXAlignment.Left
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Switch(projectStates.HasProject)({
                                [true] = projectStates.Description,
                                [false] = "Select a Research Project to begin!"
                            }),
                            TextSize = 18,
                            TextTransparency = 0.25,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            TextWrapped = true,
                            LayoutOrder = 10
                        }),
                        RequiredPoints = scope:Computed(function(use, scope: typeof(scope))
                            if use(projectStates.HasProject) then
                                return {
                                    scope:New "Frame" {
                                        Size = UDim2.fromOffset(0, 12),
                                        BackgroundTransparency = 1,
                                        LayoutOrder = 15
                                    },
                                    scope:DarkTag({
                                        Text = scope:Output(
                                            string.format,
                                            "%sx Project Points",
                                            scope:Output(Utils.formatNumber, projectStates.RequiredPoints)
                                        ),
                                        Gradient = buildingStates.Gradient,
                                        VerticalPadding = UDim.new(0, 4),
                                        LayoutOrder = 20
                                    })
                                }
                            end
                        end)
                    }
                }),
                Activate = scope:Computed(function(use, scope: typeof(scope))
                    if use(projectStates.HasProject) then
                        return scope:PrimaryButton({
                            Size = UDim2.fromOffset(200, 56),
                            Text = scope:Switch(projectStates.IsActive)({
                                Default = "Activate",
                                [true] = projectStates.ProgressText
                            }),
                            TextSize = 22,
                            Gradient = scope:Switch(projectStates.IsActive)({
                                Default = Colors.Gradients.Green,
                                [true] = Colors.Gradients.DarkGrey
                            }),
                            Disabled = projectStates.IsLocked,
                            Interactable = scope:Not(projectStates.IsActive, projectStates.IsLocked),
                            LayoutOrder = 100,

                            [OnEvent("Activated")] = onActivateProject
                        })
                    end
                end)
            },
            Overlay = {
                Selected = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Selected) then
                        return scope:Stroke({
                            Thickness = 2,
                            Color = Colors.White,
                            CornerRadius = props.CornerRadius,

                            [Children] = scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = buildingStates.Gradient,
                                    Keypoints = 4
                                })
                            }
                        })
                    end
                end),
                Locked = scope:Computed(function(use, scope: typeof(scope))
                    if use(projectStates.IsLocked) then
                        return scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,

                            Content = {
                                -- scope:Icon_26px { Icon = Images.Icons_26px.Locked,
                                -- ImageTransparency = 0.25, },
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Project Locked",
                                    TextSize = 24,
                                    LayoutOrder = 10
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Output(
                                        string.format,
                                        "Reach %s Level %i to unlock this project!",
                                        buildingStates.Name,
                                        projectStates.RequiredUpgrade
                                    ),
                                    TextSize = 20,
                                    TextTransparency = 0.25,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    TextWrapped = true,
                                    LayoutOrder = 20
                                })
                            },
                            Styling = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.DarkerGray,
                                BackgroundTransparency = 0.25,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                }
                            }
                        })
                    end
                end)
            }
        } :: Properties
    ))
end
