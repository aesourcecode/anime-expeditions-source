local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Menu = require(Package.Components.Base.Menu),
    Image = require(Package.Components.Base.Image),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    UnitViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    MilestoneRewards = require(Package.Components.Base.ScrollingFrame.MilestoneRewards),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Shine = require(Package.Components.Effects.Shine),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    LimitedIconLabel = require(Package.Components.Labels.StyledIconLabel.Limited),
    SkyBackground = require(Package.Components.Menu.MapSelection.Background),
    MapButton = require(Package.Components.Menu.MapSelection.MapButton),
    RewardPreview = require(Package.Components.Menu.MapSelection.RewardPreview),
    EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu),
    Milestones = require(Package.Components.Menu.TowerOfGod.Milestones),
    LeaderboardRewards = require(Package.Components.Menu.TowerOfGod.LeaderboardRewards),
    TournamentLeaderboard = require(Package.Components.Menu.Tournament.Leaderboard),
    Header = require(Package.Components.Prompts.Dialogue.Header),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

type Properties = StyledBlock.Properties & {
    MenuStates: {
        SelectedPage: Fusion.Value<string>,
        SelectedFloor: Fusion.Value<string>,
        SelectedMode: Fusion.Value<string>
    },
    TournamentStates: TournamentProcessor.State,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Gamemode = "TowerOfGod",
    Theme = "Outlined",
    Active = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local mapStates = props.MapStates
    local tournamentStates = props.TournamentStates
    local clearedFloor = tournamentStates.HighestScore

    -- Milestone Rewards
    local milestoneRewards = scope:TKeyOf(tournamentStates.Data, { "Milestones" }, {})
    local processedRewards = scope:Computed(function(use)
        local milestoneRewards = use(milestoneRewards)
        local output = {}

        for index, milestoneInfo in milestoneRewards do
            output[milestoneInfo.Floor] = milestoneInfo.Rewards
        end
        return output
    end)
    local _orderedMilestones = scope:OrderedKeys(processedRewards)

    -- Featured Reward
    local featuredStageDrops = scope:Computed(function(use)
        local tournamentId = use(tournamentStates.TournamentId)

        return Dependencies.Information.StageDrops:GetDisplayedDrops({
            Gamemode = props.Gamemode,
            MapName = tournamentId,
            ActName = 50
        })
    end)
    local featuredUnit = scope:Computed(function(use)
        local featuredStageDrops = use(featuredStageDrops)
        for _, rewardEntry in featuredStageDrops do
            local assetType = Dependencies.Information:GetAssetType(rewardEntry.Asset)
            if assetType == "Unit" then
                return rewardEntry.Asset
            end
        end
    end)
    local unitStates = scope:UnitProcessor({
        Asset = featuredUnit
    })

    -- Styling
    local intro = props.Intro or scope:Intro(6)
    local gradient = props.Gradient

    -- Functions

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 8),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 64),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 64), true),
                PaddingTop = UDim.new(0, 32),
                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), true)
            },
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 32),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), true),
                PaddingTop = UDim.new(0, 32),
                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), true)
            },
            FeaturedReward = scope:StyledBlock({
                Size = UDim2.new(1, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 12),
                LayoutOrder = -10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 8)
                    },
                    FeaturedUnit = scope:Computed(function(use, scope: typeof(scope))
                        if not use(unitStates.HasUnit) then
                            return
                        end

                        return {
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, -4),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:Frame({
                                        Size = UDim2.new(1, 0, 0, 72),

                                        [Children] = {
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromOffset(0, 72),
                                                AutomaticSize = Enum.AutomaticSize.X,
                                                Text = unitStates.DisplayName,
                                                TextSize = 72,
                                                TextGradient = Colors.Gradients.CutWhite,
                                                StrokeThickness = 4,
                                                FontFace = Font.fromId(12187376739, Enum.FontWeight.Heavy)
                                            }),
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromOffset(0, 100),
                                                AutomaticSize = Enum.AutomaticSize.X,
                                                Position = UDim2.new(0, -24, 1, -4),
                                                AnchorPoint = Vector2.yAxis,
                                                Text = unitStates.DisplayName,
                                                TextSize = 96,
                                                TextTransparency = 0.75,
                                                TextColor3 = Colors.Black,
                                                StrokeThickness = 0,
                                                StrokeTransparency = 1,
                                                FontFace = Font.fromId(12187376739, Enum.FontWeight.Heavy),
                                                ZIndex = -10,

                                                [Children] = scope:StyledTextLabel({
                                                    Size = UDim2.fromOffset(0, 100),
                                                    AutomaticSize = Enum.AutomaticSize.X,
                                                    Text = unitStates.DisplayName,
                                                    TextSize = 96,
                                                    StrokeThickness = 0,
                                                    StrokeTransparency = 1,
                                                    FontFace = Font.fromId(12187376739, Enum.FontWeight.Heavy),
                                                    ZIndex = -10,

                                                    [Children] = scope:GradientShine({
                                                        Color = gradient,
                                                        Speed = 0.25,
                                                        Interval = 0.5,
                                                        Rotation = 0
                                                    })
                                                })
                                            })
                                        }
                                    }),
                                    scope:FlowLabel({
                                        Size = UDim2.fromOffset(800, 0),
                                        Text = scope:Output(string.format, "%s Tower Unit", unitStates.Rarity),
                                        TextSize = 24,
                                        TextGradient = scope:ScrollingGradient({ ColorSequence = gradient }),
                                        GradientRotation = 0,
                                        StrokeThickness = 3,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),

                                        Styling = {
                                            scope:DirectionalSpecks({
                                                Size = UDim2.fromScale(0.5, 1),
                                                Position = UDim2.fromScale(1, 0),
                                                AnchorPoint = Vector2.xAxis,
                                                Gradient = gradient,
                                                Direction = -Vector2.xAxis,
                                                Count = 8
                                            })
                                        }
                                    })
                                }
                            }),
                            Tags = scope:StyledBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8),
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8)
                                    },
                                    Types = scope:ForPairs({ "Element", "Archetype" }, function(
                                        use,
                                        scope: typeof(scope),
                                        index: number,
                                        key: string
                                    )
                                        local value = unitStates[key] or scope:KeyOf(unitStates.Info, key)
                                        local hasValue = scope:IsValid(value)

                                        return index,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if use(hasValue) then
                                                    return scope:StyledIconLabel({
                                                        Icon = scope:Switch(value)(Images.Icons_26px),
                                                        Text = value,
                                                        Gradient = scope:Switch(value)(Colors.Gradients),
                                                        LayoutOrder = index,

                                                        [Children] = scope:New "UIScale" {
                                                            Scale = 1.25
                                                        }
                                                    })
                                                end
                                            end)
                                    end),
                                    Shiny = scope:Computed(function(use, scope: typeof(scope))
                                        if use(unitStates.Shiny) then
                                            return scope:ShinyIconLabel({
                                                AssetType = unitStates.Type,
                                                LayoutOrder = -10,

                                                [Children] = scope:New "UIScale" {
                                                    Scale = 1.35
                                                }
                                            })
                                        end
                                    end)
                                },
                                Styling = scope:Frame({
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black,
                                    BackgroundTransparency = 0.5,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(1, 0)
                                        },
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new({
                                                NumberSequenceKeypoint.new(0, 0),
                                                NumberSequenceKeypoint.new(0.5, 0.5),
                                                NumberSequenceKeypoint.new(1, 0)
                                            })
                                        }
                                    }
                                }),
                                [Children] = scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, -8)
                                }
                            }),
                            Description = scope:ThemedBlock({
                                Size = UDim2.fromOffset(480, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                LayoutOrder = 20,
                                Theme = "Ink",

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 24),
                                        PaddingRight = UDim.new(0, 24),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Output(
                                            string.format,
                                            "Defeat floor %i to obtain the limited Tower unit %s!",
                                            50,
                                            unitStates.DisplayName
                                        ),
                                        TextSize = 20,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        TextWrapped = true,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                    })
                                }
                            })
                        }
                    end),
                    Milestones = scope:ThemedBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Theme = "Black",
                        LayoutOrder = 100,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            scope:ThemedBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Theme = "FutureGray",

                                Content = {
                                    scope:StyledBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12),
                                                PaddingTop = UDim.new(0, 6),
                                                PaddingBottom = UDim.new(0, 6)
                                            },
                                            scope:FlowLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = "Season Rewards",
                                                Icon = Images.Icons_26px.Gift,
                                                TextSize = 20,
                                                TextGradient = gradient,
                                                GradientRotation = 90,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            })
                                        },
                                        Styling = {
                                            scope:RoundFrame({
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.DarkerGray,
                                                CornerRadius = Constants.CornerRadius.Block,
                                                CornerPosition = Vector2.new(0.5, 0)
                                            })
                                        }
                                    }),
                                    scope:MilestoneRewards({
                                        Value = clearedFloor,
                                        Rewards = processedRewards,
                                        ClaimedRewards = scope:KeyOf(tournamentStates.SeasonData, "ClaimedMilestones"),
                                        SlotSize = 56,
                                        ItemWidth = 180,
                                        Gradient = gradient,
                                        LayoutOrder = 10,

                                        OnClaim = function() end
                                    })
                                }
                            })
                        }
                    })
                },
                Styling = {
                    Model = scope:Computed(function(use, scope: typeof(scope))
                        if not use(unitStates.HasUnit) then
                            return
                        end

                        return scope:UnitViewportModel({
                            Size = UDim2.fromOffset(800, 800),
                            Position = UDim2.fromScale(0.5, 0.45),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            UnitStates = unitStates,
                            Distance = 5,
                            RarityAuraEnabled = false,
                            ZIndex = 1000
                        })
                    end)
                }
            })
        },
        [Children] = scope:New "UIFlexItem" {
            FlexMode = Enum.UIFlexMode.Fill
        }
    }))
end
