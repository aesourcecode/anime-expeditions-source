local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RewardGrid = require(Package.Components.Base.VirtualGrid.Rewards),
    BlackVirtualGrid = require(Package.Components.Base.VirtualGrid.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    Stroke = require(Package.Components.Base.Stroke),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    AddFuelPrompt = require(Package.Components.Expeditions.ExpeditionBuilding.BuildingResources.AddFuelPrompt)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local osTime = scope:ServerTime()
    local buildingStates = Utils.merge(props.BuildingStates, {
        SecondsPerFuel = scope:KeyOf(props.BuildingStates.UpgradeInfo, "SecondsPerFuel"),
        RewardsPerFuel = scope:KeyOf(props.BuildingStates.UpgradeInfo, "RewardsPerFuel"),
        FuelItem = scope:KeyOf(props.BuildingStates.Info, "FuelItem"),
        MaxFuel = scope:KeyOf(props.BuildingStates.Info, "MaxFuel"),
        Rewards = scope:KeyOf(props.BuildingStates.Data, "Rewards"),
        LastRewardTime = scope:KeyOf(props.BuildingStates.Data, "LastRewardTime"),
        Fuel = scope:Fallback(scope:KeyOf(props.BuildingStates.Data, "Fuel"), 0)
    })
    local fuelStates = scope:ItemProcessor({
        Asset = buildingStates.FuelItem
    })

    local rewardCount = scope:Length(buildingStates.Rewards)
    local hasRewards = scope:IsGreaterThan(rewardCount, 0)
    local hasFuel = scope:IsGreaterThan(buildingStates.Fuel, 0)
    local timeLeft = scope:Computed(function(use, scope: typeof(scope))
        local secondsPerFuel = use(buildingStates.SecondsPerFuel) or 1
        local fuel = use(buildingStates.Fuel) or 0
        return fuel * secondsPerFuel
    end)
    local maxTimeLeft = scope:Computed(function(use, scope: typeof(scope))
        local secondsPerFuel = use(buildingStates.SecondsPerFuel) or 1
        local maxFuel = use(buildingStates.MaxFuel) or 0
        return maxFuel * secondsPerFuel
    end)
    local timeUntilReward = scope:Computed(function(use, scope: typeof(scope))
        local osTime = use(osTime)
        local secondsPerFuel = use(buildingStates.SecondsPerFuel)
        local lastRewardTime = use(buildingStates.LastRewardTime) or osTime
        local elapsed = osTime - lastRewardTime
        return math.clamp(secondsPerFuel - elapsed, 0, secondsPerFuel)
    end)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function onAddFuel()
        scope:AddFuelPrompt({
            BuildingStates = buildingStates,
            OnConfirm = function(...)
                Actions.ExpeditionBuilding_AddFuel(peek(buildingStates.Building), ...)
            end
        })
    end
    local function onClaimRewards()
        Actions.ExpeditionBuilding_ClaimRewards(peek(buildingStates.Building))
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Fuel = scope:Block({
                Size = UDim2.fromScale(1, 1),
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Title = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Fuel",
                        TextSize = 20,
                        TextGradient = gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,

                                [Children] = {
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = fuelStates.Name,
                                        TextSize = 24,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                        TextWrapped = true
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Output(
                                            string.format,
                                            "Requires 1x every %s",
                                            scope:Output(Utils.formatTime, buildingStates.SecondsPerFuel, 2, "Short")
                                        ),
                                        TextSize = 18,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                        TextWrapped = true,
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            scope:BlackBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                CornerRadius = UDim.new(0, 6),
                                LayoutOrder = 10,

                                Content = scope:AssetIcon({
                                    Size = UDim2.fromScale(0.75, 0.75),
                                    Asset = fuelStates.Asset,
                                    Amount = buildingStates.Fuel,
                                    ImageTransparency = scope:Switch(hasFuel)({
                                        [false] = 0.5,
                                        [true] = 0
                                    }),
                                    HasTooltip = true
                                }),
                                Styling = {
                                    Fueled = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasFuel) then
                                            return scope:StyledBlock({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                                Styling = {
                                                    scope:Stroke({
                                                        Thickness = 2,
                                                        Inset = 4,
                                                        Transparency = 0.75,
                                                        Color = Colors.White,
                                                        CornerRadius = UDim.new(0, 6),

                                                        [Children] = scope:New "UIGradient" {
                                                            Color = gradient,
                                                            Rotation = 90
                                                        }
                                                    }),
                                                    scope:Stroke({
                                                        Thickness = 2,
                                                        Inset = 10,
                                                        Transparency = 0.5,
                                                        Color = Colors.White,
                                                        CornerRadius = UDim.new(0, 6),

                                                        [Children] = scope:GradientShine({
                                                            Color = gradient,
                                                            Transparency = NumberSequence.new(1, 0),
                                                            Speed = 0.25,
                                                            Interval = 0.5,
                                                            Rotation = -90
                                                        })
                                                    }),
                                                    scope:New "Frame" {
                                                        Size = UDim2.new(1, -16, 1, -16),
                                                        Position = UDim2.fromScale(0.5, 0.5),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        BackgroundTransparency = 0.75,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = UDim.new(0, 2)
                                                            },
                                                            scope:New "UIGradient" {
                                                                Color = gradient,
                                                                Transparency = NumberSequence.new(1, 0),
                                                                Rotation = 90
                                                            }
                                                        }
                                                    },
                                                    scope:New "Frame" {
                                                        Size = UDim2.new(1, -16, 1, -16),
                                                        Position = UDim2.fromScale(0.5, 0.5),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        BackgroundTransparency = 0.5,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = UDim.new(0, 2)
                                                            },
                                                            scope:GradientShine({
                                                                Color = gradient,
                                                                Transparency = NumberSequence.new(1, 0),
                                                                Speed = 0.5,
                                                                Rotation = -90
                                                            })
                                                        }
                                                    },
                                                    scope:DirectionalSpecks({
                                                        Size = UDim2.fromScale(0.8, 0.8),
                                                        Position = UDim2.fromScale(0.5, 0.5),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        Gradient = gradient,
                                                        Direction = -Vector2.yAxis,
                                                        Count = 8
                                                    })
                                                }
                                            })
                                        end
                                    end)
                                },
                                Overlay = {
                                    NoFuel = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasFuel) then
                                            return scope:StyledBlock({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Missing Fuel",
                                                        TextSize = 28,
                                                        TextGradient = Colors.Gradients.BrightRed,
                                                        GradientRotation = 90,
                                                        TextXAlignment = Enum.TextXAlignment.Center,
                                                        TextWrapped = true
                                                    }),
                                                    scope:StyledTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = "Add fuel to start earning rewards!",
                                                        TextSize = 18,
                                                        TextXAlignment = Enum.TextXAlignment.Center,
                                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                        TextWrapped = true,
                                                        LayoutOrder = 10
                                                    })
                                                },
                                                Styling = {
                                                    scope:Stroke({
                                                        Thickness = 2,
                                                        Inset = 4,
                                                        Color = Colors.DeepRed,
                                                        Transparency = 0.75,
                                                        CornerRadius = UDim.new(0, 6)
                                                    }),
                                                    scope:New "Frame" {
                                                        Size = UDim2.new(1, -16, 1, -16),
                                                        Position = UDim2.fromScale(0.5, 0.5),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        BackgroundColor3 = Colors.DeepRed,
                                                        BackgroundTransparency = 0.75,

                                                        [Children] = scope:New "UIGradient" {
                                                            Transparency = NumberSequence.new(1, 0),
                                                            Rotation = 90
                                                        }
                                                    }
                                                }
                                            })
                                        end
                                    end)
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:MultiLabeledBar({
                                Size = UDim2.new(1, 0, 0, 12),
                                Gradient = gradient,
                                Progress = scope:Computed(function(use, scope: typeof(scope))
                                    local fuel = use(buildingStates.Fuel) or 0
                                    local maxFuel = use(buildingStates.MaxFuel) or 1
                                    return fuel / maxFuel
                                end),
                                LayoutOrder = 20,

                                Labels = {
                                    [1] = {
                                        Text = "Fuel",
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    },
                                    [2] = {
                                        Text = scope:Output(
                                            string.format,
                                            "%i / %i",
                                            buildingStates.Fuel,
                                            buildingStates.MaxFuel
                                        ),
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    }
                                }
                            }),
                            Description = scope:SplitTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "This building will only generate resources while fueled!",
                                TextSize = 18,
                                TextTransparency = 0.25,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                LayoutOrder = 30
                            })
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 64),
                        Text = "Add Fuel",
                        TextSize = 24,
                        Color = Colors.Yellow,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = onAddFuel
                    })
                }
            }),
            Center = scope:Block({
                [Children] = {
                    Time = scope:StyledBlock({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            scope:Icon_26px({
                                Icon = Images.Icons_26px.Clock
                            }),
                            scope:SplitTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Output(
                                    string.format,
                                    "Every %s",
                                    scope:Output(Utils.formatTime, buildingStates.SecondsPerFuel, 2, "Short")
                                ),
                                TextSize = 18,
                                TextTransparency = 0.25,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextWrapped = true
                            })
                        },
                        Styling = scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = Colors.DarkGray,
                            CornerRadius = UDim.new(0, 8)
                        }),
                        [Children] = scope:New "UIFlexItem" {
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        }
                    }),
                    Arrow = scope:Block({
                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:New "ImageLabel" {
                                Size = UDim2.fromOffset(64, 64),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://85387188452863",
                                ImageColor3 = Colors.Gray,
                                LayoutOrder = 10,

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.5, 0),
                                        NumberSequenceKeypoint.new(1, 0)
                                    })
                                }
                            }
                        }
                    })
                }
            }),
            Rewards = scope:Block({
                Size = UDim2.fromScale(1, 1),
                Padding = UDim.new(0, 8),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Title = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Rewards",
                        TextSize = 20,
                        TextGradient = gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            scope:BlackBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                CornerRadius = UDim.new(0, 6),
                                LayoutOrder = 10,

                                Content = scope:BlackVirtualGrid({
                                    Size = UDim2.new(1, -8, 1, 0),
                                    Rewards = buildingStates.Rewards,
                                    ItemHeight = 76,
                                    ItemPadding = 8,
                                    ScrollBarImageColor3 = Colors.Gradients.BrightBlue.Keypoints[2].Value,
                                    ScrollBarThickness = 8,
                                    HorizontalPadding = UDim.new(0, 8),
                                    ClipsDescendants = true,
                                    Throttled = true,
                                    Unmerged = true,
                                    ScrollingFrameConstructor = Components.RewardGrid
                                }),
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Timers = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasFuel) then
                                    return {
                                        NextReward = scope:MultiLabeledBar({
                                            Size = UDim2.new(1, 0, 0, 12),
                                            Gradient = gradient,
                                            Progress = scope:Computed(function(use, scope: typeof(scope))
                                                local secondsPerFuel = use(buildingStates.SecondsPerFuel) or 1
                                                local timeUntilReward = use(timeUntilReward) or 0
                                                return 1 - timeUntilReward / secondsPerFuel
                                            end),
                                            LayoutOrder = 20,

                                            Labels = {
                                                [1] = {
                                                    Text = "Next Reward",
                                                    TextSize = 18,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                },
                                                [2] = {
                                                    Text = scope:Output(Utils.formatTime, timeUntilReward, 2, "Short"),
                                                    TextSize = 18,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                }
                                            }
                                        }),
                                        TimeLeft = scope:MultiLabeledBar({
                                            Size = UDim2.new(1, 0, 0, 12),
                                            Gradient = gradient,
                                            Progress = scope:Computed(function(use, scope: typeof(scope))
                                                local timeLeft = use(timeLeft) or 0
                                                local maxTimeLeft = use(maxTimeLeft) or 1
                                                return timeLeft / maxTimeLeft
                                            end),
                                            LayoutOrder = 30,

                                            Labels = {
                                                [1] = {
                                                    Text = "Fuel Time",
                                                    TextSize = 18,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                },
                                                [2] = {
                                                    Text = scope:Output(Utils.formatTime, timeLeft, 2, "Short"),
                                                    TextSize = 18,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                }
                                            }
                                        })
                                    }
                                end
                            end)
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 64),
                        Text = "Claim Rewards",
                        TextSize = 24,
                        Color = Colors.Green,
                        Disabled = scope:Not(hasRewards),
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = onClaimRewards
                    })
                }
            })
        }
    }))
end
