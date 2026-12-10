local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local RequirementsProcessor = require(Package.Components.Processors.Requirements)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    Stroke = require(Package.Components.Base.Stroke),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    RequirementsProcessor = require(Package.Components.Processors.Requirements)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    RequirementStates: RequirementsProcessor.State?,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    DisplayedStats: Fusion.UsedAs<{ string }>?,
    HasRequiredBuildings: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Title = "Requirements",
    Padding = UDim.new(0, 8),
    DisplayedStats = {
        "SecondsPerFuel",
        "ExpRate"
    }
}
local AdditionDisplayText = {
    StatChange = "Improved Stats",
    RewardChange = "Improved Rewards",
    TreeUpgrades = "New Reserach Tree Upgrades",
    MaxUnits = "Max Units",
    MaxLegendary = "Max Legendaries",
    MaxSecrets = "Max Secrets",
    MaxUniqueSecrets = "Max Unique Secrets",
    MaxMythic = "Max Mythics"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates = props.BuildingStates
    local requirementsStates = props.RequirementStates
        or scope:RequirementsProcessor({
            Requirements = scope:Fallback(scope:KeyOf(buildingStates.NextUpgradeInfo, "Cost"), {})
        })

    local requiredBuildings = scope:KeyOf(buildingStates.NextUpgradeInfo, "RequiredBuildings")
    local hasBuildingRequirements = scope:IsValid(requiredBuildings)

    -- Styling
    local gradient = props.Gradient

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Title = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Title,
                TextSize = 20,
                TextGradient = gradient,
                GradientRotation = 90,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }),
            scope:StyledVirtualScroller({
                RequirementStates = requirementsStates,
                ScrollingDirection = Enum.ScrollingDirection.X,
                ScrollingFrameConstructor = Components.RequirementScroller,
                LayoutOrder = 10
            }),
            RequiredBuildings = scope:Computed(function(use, scope: typeof(scope))
                if use(hasBuildingRequirements) then
                    return scope:GrayStrokeBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:Icon_26px({
                                Icon = scope:Switch(props.HasRequiredBuildings)({
                                    Default = Images.Icons_26px.Check,
                                    [false] = Images.Icons_26px.Close
                                }),

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = scope:Switch(props.HasRequiredBuildings)({
                                            Default = Colors.Gradients.Green,
                                            [false] = Colors.Gradients.Red
                                        }),
                                        Rotation = 90
                                    }
                                }
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local requiredBuildings = use(requiredBuildings) or {}
                                    local toConcat = {}

                                    for buildingName, upgradeLevel in requiredBuildings do
                                        local buildingInfo =
                                            Dependencies.Information.Expeditions.Buildings[buildingName]
                                        if not buildingInfo then
                                            continue
                                        end

                                        local displayName = buildingInfo.Name or buildingName
                                        table.insert(toConcat, `{displayName} (Level {upgradeLevel})`)
                                    end
                                    return `Requires {Utils.transparency(
                                        Utils.weight(table.concat(toConcat, ", "), "ExtraBold"),
                                        0
                                    )}`
                                end),
                                TextSize = 20,
                                TextTransparency = 0.25,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextWrapped = true,
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    })
                end
            end)
        }
    }))
end
