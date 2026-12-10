local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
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
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    RewardProcessor = require(Package.Components.Processors.Reward)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    DisplayedStats: Fusion.UsedAs<{ string }>?,
    PreviewNext: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Title = "Building Stats",
    Padding = UDim.new(0, 8),
    DisplayedStats = {
        "SecondsPerFuel",
        "ExpRate",
        "WorthinessRate",
        "MaxUnits"
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates = props.BuildingStates
    local upgradeInfo = scope:Switch(props.PreviewNext)({
        Default = buildingStates.UpgradeInfo,
        [true] = buildingStates.NextUpgradeInfo
    })
    local buildingStats = scope:Merge(buildingStates.Info, upgradeInfo)
    local rewardsPerFuel = scope:Fallback(scope:KeyOf(buildingStats, "RewardsPerFuel"), {})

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
            scope:DarkGrayBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:ForPairs(
                        props.DisplayedStats,
                        function(use, scope: typeof(scope), index: number, stat: string)
                            local currentValue = scope:KeyOf(buildingStats, stat)
                            local hasValue = scope:IsGreaterThan(currentValue, 0)

                            return index,
                                scope:Computed(function(use, scope: typeof(scope))
                                    if use(hasValue) then
                                        local maxValue = scope:KeyOf(buildingStates.MaxUpgradeInfo, stat)
                                        local formattedValue = scope:FormattedStat({
                                            Stat = stat,
                                            Value = currentValue
                                        })

                                        return scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = index,

                                            [Children] = {
                                                scope:BlackBlock({
                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingLeft = UDim.new(0, 4),
                                                            PaddingRight = UDim.new(0, 4),
                                                            PaddingTop = UDim.new(0, 4),
                                                            PaddingBottom = UDim.new(0, 4)
                                                        },
                                                        scope:Icon_26px({
                                                            Icon = Images.Icons_26px.Stats
                                                        })
                                                    }
                                                }),
                                                scope:MultiLabeledBar({
                                                    Size = UDim2.new(1, 0, 0, 12),
                                                    Gradient = gradient,
                                                    Progress = scope:Computed(function(use, scope: typeof(scope))
                                                        local currentValue = use(currentValue) or 0
                                                        local maxValue = use(maxValue) or 1
                                                        return currentValue / maxValue
                                                    end),
                                                    HorizontalPadding = UDim.new(0, 12),
                                                    LayoutOrder = 10,

                                                    Labels = {
                                                        [1] = {
                                                            Text = scope:Switch(stat)(Constants.StatDisplayNames, stat),
                                                            TextSize = 18,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.ExtraBold
                                                            )
                                                        },
                                                        [2] = {
                                                            Text = formattedValue,
                                                            TextSize = 18,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.ExtraBold
                                                            )
                                                        }
                                                    },

                                                    [Children] = scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    }
                                                })
                                            }
                                        })
                                    end
                                end)
                        end
                    ),
                    scope:ForPairs(
                        rewardsPerFuel,
                        function(use, scope: typeof(scope), index: number, rewardEntry: Types.RewardEntry)
                            local maxRewardEntry = scope:TKeyOf(buildingStates.MaxUpgradeInfo, {
                                "RewardsPerFuel",
                                index
                            }, {})
                            local toCompare = scope:Computed(function(use)
                                local maxRewardEntry = use(maxRewardEntry)
                                if maxRewardEntry.Amount == rewardEntry.Amount then
                                    return "Chance"
                                end
                                return "Amount"
                            end)

                            local rewardStates = scope:RewardProcessor(rewardEntry)
                            local currentValue = scope:KeyOf(rewardStates, toCompare)
                            local maxValue = scope:KeyOf(maxRewardEntry, toCompare)

                            local amountText = scope:Computed(function(use, scope: typeof(scope))
                                local amount = use(rewardStates.Amount)
                                local output = amount

                                if type(amount) == "table" then
                                    output = `{amount[1]} to {amount[2]}`
                                end
                                output ..= " per Fuel"

                                local chance = use(rewardStates.Chance)
                                if chance then
                                    output ..= Utils.transparency(` ({chance}% Chance)`, 0.25)
                                end
                                return output
                            end)

                            return index,
                                scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 8),
                                    LayoutOrder = index,

                                    [Children] = {
                                        scope:BlackBlock({
                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 4),
                                                    PaddingRight = UDim.new(0, 4),
                                                    PaddingTop = UDim.new(0, 4),
                                                    PaddingBottom = UDim.new(0, 4)
                                                },
                                                scope:Icon_26px({
                                                    Icon = Images.Icons_26px.Stats
                                                })
                                            }
                                        }),
                                        scope:MultiLabeledBar({
                                            Size = UDim2.new(1, 0, 0, 12),
                                            Gradient = gradient,
                                            Progress = scope:Computed(function(use, scope: typeof(scope))
                                                local currentValue = use(currentValue) or 0
                                                local maxValue = use(maxValue) or 1

                                                if type(currentValue) == "table" then
                                                    currentValue = currentValue[1]
                                                end
                                                if type(maxValue) == "table" then
                                                    maxValue = maxValue[1]
                                                end
                                                return currentValue / maxValue
                                            end),
                                            HorizontalPadding = UDim.new(0, 12),
                                            LayoutOrder = 10,

                                            Labels = {
                                                [1] = {
                                                    Text = scope:Output(string.format, "%s Rate", rewardStates.Name),
                                                    TextSize = 18,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                },
                                                [2] = {
                                                    Text = amountText,
                                                    TextSize = 18,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                }
                                            },

                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        })
                                    }
                                })
                        end
                    )
                }
            })
        }
    }))
end
