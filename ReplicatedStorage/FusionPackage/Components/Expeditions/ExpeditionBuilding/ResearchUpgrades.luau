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
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStroke = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    PreviewNext: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Title = "Unlocked Upgrades",
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates = props.BuildingStates

    local upgrades = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeInfo
    local displayedUpgrades = scope:Switch(props.PreviewNext)({
        Default = scope:Fallback(scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Upgrades"), {}),
        [true] = scope:Computed(function(use, scope: typeof(scope))
            local nextUpgrade = use(buildingStates.NextUpgrade)
            local upgrades = use(upgrades) or {}
            local output = {}

            for upgradeId, upgradeInfo in upgrades do
                if upgradeInfo.Root then
                    continue
                end

                local requiredBuildingUpgrade = upgradeInfo.RequiredBuildingUpgrade or 0
                if requiredBuildingUpgrade == nextUpgrade then
                    output[upgradeId] = upgradeInfo
                end
            end
            return output
        end)
    })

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
            scope:DarkGrayScrollingFrame({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundTransparency = 1,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:ForPairs(displayedUpgrades, function(use, scope: typeof(scope), upgradeId: string)
                        local upgradeInfo = scope:KeyOf(buildingStates.Info, "Tree", "UpgradeInfo", upgradeId)
                        local upgradeStates = {
                            Name = scope:KeyOf(upgradeInfo, "Name"),
                            Description = scope:KeyOf(upgradeInfo, "Description"),
                            Icon = scope:KeyOf(upgradeInfo, "Icon"),
                            Price = scope:KeyOf(upgradeInfo, "Price")
                        }

                        return upgradeId,
                            scope:DarkGrayBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),
                                StrokeTransparency = 1,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    Name = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = upgradeStates.Name,
                                        TextSize = 20,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextWrapped = true,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    scope:Icon_26px({
                                        Icon = scope:Switch(props.PreviewNext)({
                                            Default = Images.Icons_26px.Check,
                                            [true] = Images.Icons_26px.Add
                                        }),
                                        LayoutOrder = 10,

                                        [Children] = scope:New "UIGradient" {
                                            Color = scope:Switch(props.PreviewNext)({
                                                Default = Colors.Gradients.Green,
                                                [true] = gradient
                                            }),
                                            Rotation = 90
                                        }
                                    })
                                }
                            })
                    end)
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
