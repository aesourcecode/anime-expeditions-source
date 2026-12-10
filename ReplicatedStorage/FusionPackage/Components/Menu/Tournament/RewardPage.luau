local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    RewardProcessor = require(Package.Components.Processors.Reward),
    AssetModel = require(Package.Components.Processors.Asset.AssetModel)
}

type Properties = {
    TournamentStates: TournamentProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local tournamentStates = props.TournamentStates

    local _selectedId = scope:GetState("Tournament_SelectedId")
    local selectedPage = scope:GetState("Tournament_SelectedPage")
    local selectedSeason = scope:GetState("Tournament_SelectedSeason", peek(tournamentStates.Season) or 1)

    local viewingStates = scope:TournamentProcessor({
        TournamentId = tournamentStates.ID,
        Season = selectedSeason
    })

    local topRewards = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(viewingStates.Rewards) or {}

        for _, rankingType in { "GlobalTop", "Top", "Percentile" } do
            local typeRewards = rewards[rankingType] or {}
            local topRewardInfo = typeRewards[1] or {}
            local topRewards = topRewardInfo.Rewards

            if topRewards then
                return topRewards
            end
        end
        return {}
    end)

    local featuredTypes = { "Unit", "Skin" }
    local featuredRewardEntry = scope:Computed(function(use, scope: typeof(scope))
        local topRewards = use(topRewards) or {}

        for _, rewardEntry: Types.RewardEntry in topRewards do
            local assetType = Actions.GetAssetType(rewardEntry.Asset)
            if not assetType then
                continue
            end

            if table.find(featuredTypes, assetType) then
                return rewardEntry
            end
        end
    end)
    local featuredReward = scope:KeyOf(featuredRewardEntry, "Asset")
    local rewardStates = scope:RewardProcessor(featuredRewardEntry)
    local hasFeaturedReward = scope:IsValid(featuredRewardEntry)

    local typeDisplayNames = {
        GlobalTop = "Global Top %i",
        Top = "Top %i",
        Percentile = "Top %i%%"
    }
    local orderedRewardBrackets = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(viewingStates.Rewards) or {}
        local output = {}

        for _, rankingType in { "GlobalTop", "Top", "Percentile" } do
            local typeRewards = rewards[rankingType] or {}
            local displayName = typeDisplayNames[rankingType] or rankingType

            for index, rewardInfo in typeRewards do
                local bracketName

                if rewardInfo.MinPercent then
                    local displayValue = 100 - rewardInfo.MinPercent
                    bracketName = string.format(displayName, displayValue)
                else
                    bracketName = string.format(displayName, rewardInfo.Rank)
                end

                table.insert(output, {
                    BracketName = bracketName,
                    Rewards = rewardInfo.Rewards
                })
            end
        end
        return output
    end)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = viewingStates.Gradient

    return {
        Content = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 24),
            LayoutOrder = 20,

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                Left = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 2),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        Title = scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Output(
                                string.format,
                                "Season %s Leaderboard Rewards",
                                viewingStates.DisplaySeason
                            ),
                            TextSize = 20,
                            TextGradient = gradient,
                            GradientRotation = 90,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        }),
                        Rewards = scope:VirtualScroller({
                            Size = UDim2.fromScale(1, 0),
                            ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                            ScrollBarThickness = 8,
                            ScrollingDirection = Enum.ScrollingDirection.Y,
                            LayoutOrder = 10,

                            ItemPadding = 12,
                            ItemCount = scope:Length(orderedRewardBrackets),
                            ItemHeight = 125,

                            RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                                local scope = innerScope(scope, Fusion, State, Components)

                                local bracketInfo = scope:KeyOf(orderedRewardBrackets, index)
                                local bracketName = scope:KeyOf(bracketInfo, "BracketName")
                                local rewards = scope:KeyOf(bracketInfo, "Rewards")

                                return scope:Block({
                                    Size = UDim2.new(1, 0, 0, 203),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Padding = UDim.new(0, 4),

                                    [Children] = {
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = bracketName,
                                            TextSize = 18,
                                            TextTransparency = 0.25,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        }),
                                        scope:StyledBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 4),
                                            Wraps = true,
                                            LayoutOrder = 10,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12),
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12)
                                                },
                                                scope:ForPairs(
                                                    scope:StableKeys(rewards),
                                                    function(use, scope: typeof(scope), index: number)
                                                        local rewardEntry = scope:KeyOf(rewards, index)

                                                        return index,
                                                            scope:RewardSlot({
                                                                Size = UDim2.fromOffset(80, 80),
                                                                RewardEntry = rewardEntry,
                                                                LayoutOrder = index,

                                                                [Children] = scope:New "UIScale" {
                                                                    Scale = 78 / 80
                                                                }
                                                            })
                                                    end
                                                )
                                            },
                                            Styling = scope:Stroke({
                                                Thickness = 2,
                                                Inset = 2,
                                                Color = Colors.DarkGray,
                                                Transparency = 0.5,
                                                CornerRadius = UDim.new(0, 8)
                                            })
                                        })
                                    }
                                })
                            end,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:New "UIPadding" {
                                    PaddingTop = scope:Lerp(UDim.new(0, 48), UDim.new(0, 4), intro),
                                    PaddingBottom = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16)
                                }
                            }
                        })
                    }
                }),
                Right = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasFeaturedReward) then
                        local isSkin = scope:IsEqual(rewardStates.Type, "Skin")
                        local isUnit = scope:IsEqual(rewardStates.Type, "Unit")

                        return scope:New "Frame" {
                            Size = UDim2.new(0, 360, 1, 0),
                            BackgroundTransparency = 1,
                            LayoutOrder = 10,
                            ZIndex = -10,

                            [Children] = {
                                Model = scope:Computed(function(use, scope: typeof(scope))
                                    if use(isSkin) or use(isUnit) then
                                        local assetModel = scope:AssetModel(featuredReward)

                                        return scope:ModelDisplay({
                                            Size = UDim2.fromScale(1.5, 1.2),
                                            Position = UDim2.fromScale(0.6, 1),
                                            AnchorPoint = Vector2.new(0.5, 1),
                                            Model = assetModel,
                                            ImageTransparency = scope:Lerp(1, 0, intro),
                                            ShadowTransparency = scope:Lerp(1, 0, intro),
                                            CameraDistance = scope:Lerp(9.5, 9, intro),
                                            CameraRotation = scope:Lerp(0.75, 0.25, intro),
                                            CameraOffset = scope:Lerp(
                                                Vector3.new(-0.75, 0.5, 0),
                                                Vector3.new(0, 0.5, 0),
                                                intro
                                            )
                                        })
                                    end
                                end),
                                scope:Shine({
                                    Size = scope:Lerp(UDim2.fromScale(1.5, 1.5), UDim2.fromScale(2.5, 2.5), intro),
                                    Position = UDim2.fromScale(0.6, 0.5),
                                    Gradient = gradient,
                                    GradientRotation = 90,
                                    StaticGradient = true,
                                    Transparency = scope:Lerp(1, 0, intro),
                                    TransparencyGradient = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 0),
                                        NumberSequenceKeypoint.new(0.7, 1),
                                        NumberSequenceKeypoint.new(1, 1)
                                    }),
                                    ZIndex = -10,

                                    [Children] = scope:New "UIAspectRatioConstraint" {}
                                }),
                                Labels = scope:Block({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                    LayoutOrder = 10,
                                    ZIndex = 10,

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingRight = scope:Lerp(UDim.new(0, 32), UDim.new(), intro),
                                            PaddingBottom = UDim.new(0, 24)
                                        },
                                        scope:FlowLabel({
                                            Size = UDim2.fromScale(1.6, 0),
                                            Text = "Featured Reward",
                                            TextSize = 22,
                                            TextGradient = gradient,
                                            GradientRotation = 90,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            HorizontalAlignment = Enum.HorizontalAlignment.Right
                                        }),
                                        Name = scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = rewardStates.Name,
                                            TextSize = 28,
                                            LayoutOrder = 10
                                        }),
                                        Type = scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Output(string.format, "Tournament %s", rewardStates.Type),
                                            TextSize = 20,
                                            TextTransparency = 0.25,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            LayoutOrder = 20
                                        })
                                    }
                                })
                            }
                        }
                    end
                end)
            }
        }),
        Actions = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 12),
            LayoutOrder = 100,

            [Children] = {
                Previous = scope:PrimaryButton({
                    Size = UDim2.fromOffset(72, 72),
                    Icon = Images.Icons_26px.RightArrow,
                    IconMirrorXAxis = true,
                    Color = Colors.Gray,
                    Disabled = scope:IsEqual(selectedSeason, 1),

                    [Keys.Tooltip] = "Previous Season",
                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                    [OnEvent("Activated")] = function()
                        selectedSeason:set(math.clamp(peek(selectedSeason) - 1, 1, peek(tournamentStates.Season)))
                    end
                }),
                Rewards = scope:PrimaryButton({
                    Size = UDim2.fromOffset(0, 72),
                    Text = scope:Switch(tournamentStates.IsRewardClaimed)({
                        Default = "Claim Rewards",
                        [true] = "Already Claimed"
                    }),
                    TextSize = 24,
                    Gradient = scope:Switch(tournamentStates.IsRewardClaimed)({
                        Default = Colors.Gradients.Green
                    }),
                    Color = scope:Switch(tournamentStates.IsRewardClaimed)({
                        [true] = Colors.Gray
                    }),
                    LayoutOrder = 10,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },

                    [OnEvent("Activated")] = function()
                        Actions.TournamentClaimRewards(peek(tournamentStates.ID), peek(selectedSeason))
                    end
                }),
                Back = scope:PrimaryButton({
                    Size = UDim2.fromOffset(0, 72),
                    Text = "Back",
                    TextSize = 24,
                    Color = Colors.Gray,
                    LayoutOrder = 20,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },

                    [OnEvent("Activated")] = function()
                        selectedPage:set("Entry")
                    end
                }),
                Next = scope:PrimaryButton({
                    Size = UDim2.fromOffset(72, 72),
                    Icon = Images.Icons_26px.RightArrow,
                    Color = Colors.Gray,
                    Disabled = scope:IsEqual(selectedSeason, tournamentStates.Season),
                    LayoutOrder = 30,

                    [Keys.Tooltip] = "Next Season",
                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                    [OnEvent("Activated")] = function()
                        selectedSeason:set(math.clamp(peek(selectedSeason) + 1, 1, peek(tournamentStates.Season)))
                    end
                })
            }
        })
    }
end
