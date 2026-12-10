local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Image = require(Package.Components.Base.Image),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    UnitViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    LeaderboardRewards = require(Package.Components.Menu.TowerOfGod.LeaderboardRewards),
    TournamentLeaderboard = require(Package.Components.Menu.Tournament.Leaderboard),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

type Properties = StyledBlock.Properties & {
    MenuStates: {
        SelectedPage: Fusion.Value<string>,
        SelectedFloor: Fusion.Value<string>,
        SelectedMode: Fusion.Value<string>,
        SelectedSeason: Fusion.Value<string>
    },
    TournamentStates: TournamentProcessor.State,
    UIScale: Fusion.UsedAs<number>?,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Gamemode = "TowerOfGod",
    Theme = "Outlined",
    Active = true
}

local function getFeaturedUnit(seasonRewards: { [string]: { [string | number]: { Types.RewardEntry } } }): string
    for placementType, rewardBrackets in seasonRewards do
        for rewardBracket, bracketInfo in rewardBrackets do
            for _, rewardEntry in bracketInfo.Rewards do
                local assetType = Dependencies.Information:GetAssetType(rewardEntry.Asset)
                if assetType == "Unit" then
                    return rewardEntry.Asset
                end
            end
        end
    end
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local mapStates = props.MapStates
    local tournamentStates = props.TournamentStates
    local previewTournamentStates = scope:TournamentProcessor({
        TournamentId = tournamentStates.TournamentId,
        Season = menuStates.SelectedSeason
    })

    local featuredUnit = scope:Computed(function(use)
        local rewards = use(previewTournamentStates.Rewards) or {}
        return getFeaturedUnit(rewards)
    end)
    local unitStates = scope:UnitProcessor({
        Asset = featuredUnit,
        Data = { Shiny = true }
    })

    -- Styling
    local intro = props.Intro or scope:Intro(6)
    local gradient = props.Gradient
    local displaySize = scope:DisplaySize()
    local isSmallDisplay = scope:IsEqual(displaySize, Enum.DisplaySize.Small)

    -- SelectedSeason belongs to the Tower menu and survives page changes.

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 32),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 32),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), true),
                PaddingTop = UDim.new(0, 32),
                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), true)
            },
            Leaderboard = scope:ThemedBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                Theme = "Black",

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Header = scope:ThemedBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        Theme = "FutureGray",

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Output(
                                    string.format,
                                    "Season #%i Leaderboard",
                                    previewTournamentStates.Season
                                ),
                                TextSize = 24,
                                TextGradient = gradient,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                GradientRotation = 90,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            })
                        }
                    }),
                    Content = scope:ThemedBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,

                        Content = {
                            Ranks = scope:ThemedBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Theme = "FutureGray",
                                Gradient = gradient,
                                BackgroundTransparency = 0,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Intro = 1,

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
                                                Text = "Leaderboard Ranks",
                                                Icon = Images.Icons_26px.Trophy,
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
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:TournamentLeaderboard({
                                                TournamentStates = previewTournamentStates,
                                                BracketName = "1",
                                                BackgroundColor3 = Colors.Black,
                                                Gradient = gradient,
                                                ScrollBarThickness = 8,
                                                LayoutOrder = 10
                                            })
                                        }
                                    })
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Rewards = scope:ThemedBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Theme = "FutureGray",
                                Gradient = gradient,
                                BackgroundTransparency = 0,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Intro = 1,
                                LayoutOrder = 10,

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
                                                Text = "Leaderboard Rewards",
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
                                    scope:LeaderboardRewards({
                                        TournamentStates = previewTournamentStates,
                                        Gradient = gradient,
                                        LayoutOrder = 10,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        },
                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    }),
                    Footer = scope:ThemedBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        Theme = "FutureGray",
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Previous = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(64, 64),
                                Icon = Images.Icons_26px.RightArrow,
                                IconMirrorXAxis = true,
                                Color = Colors.Gray,
                                Disabled = scope:IsEqual(menuStates.SelectedSeason, 1),

                                [Keys.Tooltip] = "Previous Season",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    menuStates.SelectedSeason:set(
                                        math.clamp(
                                            peek(menuStates.SelectedSeason) - 1,
                                            1,
                                            peek(tournamentStates.Season)
                                        )
                                    )
                                end
                            }),
                            Rewards = scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 64),
                                Text = scope:Switch(previewTournamentStates.IsRewardClaimed)({
                                    Default = "Claim Rewards",
                                    [true] = "Already Claimed"
                                }),
                                TextSize = 24,
                                Gradient = scope:Switch(previewTournamentStates.IsRewardClaimed)({
                                    Default = Colors.Gradients.Green
                                }),
                                Color = scope:Switch(previewTournamentStates.IsRewardClaimed)({
                                    [true] = Colors.Gray
                                }),
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },

                                [OnEvent("Activated")] = function()
                                    Actions.TournamentClaimRewards(
                                        peek(tournamentStates.ID),
                                        peek(menuStates.SelectedSeason)
                                    )
                                end
                            }),
                            Next = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(64, 64),
                                Icon = Images.Icons_26px.RightArrow,
                                Color = Colors.Gray,
                                Disabled = scope:IsEqual(menuStates.SelectedSeason, tournamentStates.Season),
                                LayoutOrder = 30,

                                [Keys.Tooltip] = "Next Season",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    menuStates.SelectedSeason:set(
                                        math.clamp(
                                            peek(menuStates.SelectedSeason) + 1,
                                            1,
                                            peek(tournamentStates.Season)
                                        )
                                    )
                                end
                            })
                        }
                    })
                },
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UISizeConstraint" {
                        MaxSize = Vector2.new(960, math.huge)
                    }
                }
            }),
            FeaturedReward = scope:Computed(function(use, scope: typeof(scope))
                if use(isSmallDisplay) then
                    return
                end

                return scope:StyledBlock({
                    Size = UDim2.new(0, 480, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    AnchorPoint = Vector2.yAxis,
                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = -10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 8)
                        },
                        Header = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 4),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:Frame({
                                    Size = UDim2.new(1, 0, 0, 72),
                                    AutomaticSize = Enum.AutomaticSize.Y,

                                    [Children] = {
                                        scope:SplitTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = unitStates.DisplayName,
                                            TextSize = 72,
                                            TextGradient = Colors.Gradients.CutWhite,
                                            StrokeThickness = 4,
                                            FontFace = Font.fromId(12187376739, Enum.FontWeight.Heavy)
                                        }),
                                        scope:SplitTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Position = UDim2.new(0, -24, 1, -4),
                                            AnchorPoint = Vector2.yAxis,
                                            Text = unitStates.DisplayName,
                                            TextSize = 96,
                                            TextTransparency = 0.75,
                                            TextColor3 = Colors.Black,
                                            StrokeThickness = 0,
                                            StrokeTransparency = 1,
                                            FontFace = Font.fromId(12187376739, Enum.FontWeight.Heavy),
                                            ZIndex = -10
                                        }),
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            Position = UDim2.new(0, -24, 1, -4),
                                            AnchorPoint = Vector2.yAxis,
                                            Text = unitStates.DisplayName,
                                            TextSize = 96,
                                            StrokeThickness = 0,
                                            StrokeTransparency = 1,
                                            FontFace = Font.fromId(12187376739, Enum.FontWeight.Heavy),
                                            ZIndex = -5,

                                            [Children] = scope:GradientShine({
                                                Color = gradient,
                                                Speed = 0.25,
                                                Interval = 0.5,
                                                Rotation = 0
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
                                Types = scope:ForPairs(
                                    { "Element", "Archetype" },
                                    function(use, scope: typeof(scope), index: number, key: string)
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
                                    end
                                ),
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
                            Size = UDim2.fromScale(1, 0),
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
                                        "Reach the top of the leaderboards to obtain the Shiny Tower unit %s!",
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
                    },
                    Styling = {
                        scope:UnitViewportModel({
                            Size = UDim2.fromOffset(800, 800),
                            Position = UDim2.fromScale(0.5, 0.45),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            UnitStates = unitStates,
                            CameraOffset = CFrame.fromOrientation(0, -math.pi / 8, 0),
                            RarityAuraEnabled = false,
                            ZIndex = 1000
                        })
                    }
                })
            end)
        },
        [Children] = scope:New "UIFlexItem" {
            FlexMode = Enum.UIFlexMode.Fill
        }
    }))
end
