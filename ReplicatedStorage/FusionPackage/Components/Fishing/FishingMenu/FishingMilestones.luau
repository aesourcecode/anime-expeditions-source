local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
local Components = {
    Bar = require(Package.Components.Base.Bar),
    Slot = require(Package.Components.Base.Slot),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Offset = require(Package.Components.Base.Offset),
    Stroke = require(Package.Components.Base.Stroke),
    UIShadow = require(Package.Components.Base.UIShadow),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    RawModelViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.RawModel),
    ThemedDivider = require(Package.Components.Decals.ThemedDivider),
    WaterBackground = require(Package.Components.Decals.WaterBackground),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    NotificationIcon = require(Package.Components.Icons.Notification),
    Checkered = require(Package.Components.Patterns.Checkered),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    FishingCharacter = require(Package.Components.Fishing.FishingMenu.FishingCharacter)
}

type Properties = Block.Properties & {
    MenuStates: {
        SelectedPage: Fusion.Value<string>
    },
    FishingStates: FishingProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local fishingStates = props.FishingStates
    local fishingRod =
        scope:TKeyOf(fishingStates.FishingRodInventory, { fishingStates.EquippedRodID, "Asset" }, "NormalRod")

    local battlepassStates = scope:BattlepassProcessor({
        DataKey = fishingStates.BattlepassKey
    })

    -- Styling
    local gradient = props.Gradient
    local primaryColor = scope:KeyOf(gradient, "Keypoints", 2, "Value")
    local intro = scope:Intro(12)

    -- Functions
    local function onClaimAll()
        Actions.ClaimAllBattlepassRewards(peek(battlepassStates.DataKey))
    end

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 48),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 32),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), false),
                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), false)
            },

            CharacterPreview = scope:RawModelViewportModel({
                Size = UDim2.new(0, 400, 1, 0),
                Distance = 4.5,
                Model = scope:FishingCharacter({
                    FishingRod = fishingRod,
                    OutlineTransparency = 1
                }),
                Offset = CFrame.fromOrientation(0, math.pi / 8, 0),
                FillColor = primaryColor,
                FillTransparency = intro,
                OutlineColor = primaryColor,
                OutlineTransparency = 0
            }),
            Rewards = scope:Offset({
                Size = UDim2.fromScale(1, 1),
                OffsetPosition = scope:Lerp(UDim2.fromOffset(0, 64), UDim2.new(), intro),

                Content = scope:ThemedBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 12),
                    Theme = "Paper",
                    HasDecal = true,
                    CornerRadius = UDim.new(),
                    LayoutOrder = 10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 24),
                            PaddingRight = UDim.new(0, 24),
                            PaddingTop = UDim.new(0, 24),
                            PaddingBottom = UDim.new(0, 24)
                        },
                        Header = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 4),

                            [Children] = {
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:Computed(function(use)
                                        local level = use(battlepassStates.Level) or 0
                                        return `Milestone Level {level}`
                                    end),
                                    TextSize = 36,
                                    TextColor3 = Colors.PaperShadow,
                                    StrokeThickness = 0
                                }),
                                scope:ThemedBlock({
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Theme = "Color",
                                    BackgroundColor3 = Colors.PaperShadow,
                                    BackgroundTransparency = 0,
                                    Padding = UDim.new(0, 6),
                                    LayoutOrder = 5,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 4),
                                            PaddingBottom = UDim.new(0, 4),
                                            PaddingLeft = UDim.new(0, 8),
                                            PaddingRight = UDim.new(0, 8)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Computed(function(use)
                                                local exp = use(battlepassStates.Exp) or 0
                                                local maxExp = use(battlepassStates.ExpPerLevel) or 1
                                                local formattedExp = Utils.formatNumber(exp)
                                                local formattedMaxExp = Utils.formatNumber(maxExp)
                                                return `{formattedExp}/{formattedMaxExp} EXP`
                                            end),
                                            TextSize = 18,
                                            TextColor3 = Colors.PaperHighlight,
                                            StrokeThickness = 0,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        })
                                    }
                                })
                            }
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Earn Milestone EXP by catching any fish. The higher the rarity, the more EXP earned!",
                            TextSize = 18,
                            TextColor3 = Colors.PaperHighlight,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            StrokeColor = Colors.PaperShadow,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            LayoutOrder = 10
                        }),
                        scope:ThemedDivider({
                            Theme = "Dotted",
                            ImageColor3 = Colors.PaperShadow,
                            LayoutOrder = 20
                        }),
                        scope:StyledVirtualScroller({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            ScrollBarImageColor3 = Colors.PaperShadow,
                            StyledBlockConstructor = Components.ThemedBlock,
                            Theme = "PaperShadow",
                            PaddingLeft = UDim.new(0, 24 + 16 + 24),
                            PaddingRight = UDim.new(0, 12),
                            PaddingTop = UDim.new(0, 24),
                            PaddingBottom = UDim.new(0, 24),
                            LayoutOrder = 30,

                            ItemCount = battlepassStates.RewardCount,
                            ItemPadding = 24,
                            ItemHeight = 120,
                            RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                                local isClaimed =
                                    scope:KeyOf(battlepassStates.ClaimHistory, "Free", scope:ToString(index))
                                local isLocked = scope:IsLessThan(battlepassStates.Level, index)

                                return scope:ThemedBlock({
                                    Size = UDim2.new(1, 0, 0, 120),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Theme = "Paper",
                                    BackgroundColor3 = Colors.PaperHighlight,

                                    Content = scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,
                                        Padding = UDim.new(0, 32),
                                        ClipsDescendants = true,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 24),
                                                PaddingRight = UDim.new(0, 24),
                                                PaddingTop = UDim.new(0, 12),
                                                PaddingBottom = UDim.new(0, 12)
                                            },
                                            scope:StyledBlock({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                                Content = {
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = index,
                                                        TextSize = 48,
                                                        StrokeColor = Colors.PaperShadow
                                                    })
                                                },
                                                Styling = {
                                                    scope:New "Frame" {
                                                        Size = UDim2.fromScale(0.4, 0.4),
                                                        Position = UDim2.fromScale(0.5, 0.5),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        BackgroundColor3 = Colors.PaperShadow,
                                                        Rotation = 45,
                                                        ZIndex = -10,

                                                        [Children] = {
                                                            scope:Stroke({
                                                                Thickness = 8,
                                                                Inset = 8,
                                                                Color = Colors.PaperHighlight,
                                                                Transparency = 0.9,
                                                                LineJoinMode = Enum.LineJoinMode.Miter,

                                                                [Children] = scope:New "UIGradient" {
                                                                    Color = props.Gradient
                                                                }
                                                            }),
                                                            scope:Stroke({
                                                                Thickness = 4,
                                                                Color = Colors.PaperShadow,
                                                                LineJoinMode = Enum.LineJoinMode.Miter
                                                            }),
                                                            scope:Stroke({
                                                                Thickness = 2,
                                                                Inset = -20,
                                                                Transparency = 0.5,
                                                                Color = Colors.PaperShadow,
                                                                LineJoinMode = Enum.LineJoinMode.Miter
                                                            }),
                                                            scope:Stroke({
                                                                Thickness = 8,
                                                                Inset = -8,
                                                                Transparency = 0.5,
                                                                Color = Colors.PaperShadow,
                                                                LineJoinMode = Enum.LineJoinMode.Miter
                                                            })
                                                        }
                                                    }
                                                },
                                                [Children] = scope:New "UIAspectRatioConstraint" {}
                                            }),
                                            scope:ThemedBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Theme = "PaperShadow",
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 12),
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:RewardSlot({
                                                        Size = UDim2.fromOffset(72, 72),
                                                        RewardEntry = scope:KeyOf(
                                                            battlepassStates.Rewards,
                                                            index,
                                                            "Free"
                                                        ),
                                                        Claimed = isClaimed
                                                    })
                                                },
                                                [Children] = {
                                                    scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    },
                                                    scope:New "UISizeConstraint" {
                                                        MaxSize = Vector2.new(320, math.huge)
                                                    }
                                                }
                                            }),
                                            scope:PrimaryButton({
                                                Size = UDim2.new(0, 64, 1, 0),
                                                Icon = scope:Switch(isClaimed)({
                                                    Default = Images.Icons_26px.Download,
                                                    [true] = Images.Icons_26px.Check
                                                }),
                                                Disabled = scope:Or(isClaimed, isLocked),
                                                Gradient = gradient,
                                                LayoutOrder = 20,

                                                [OnEvent("Activated")] = onClaimAll,

                                                [Children] = {
                                                    Notification = scope:Computed(function(use, scope: typeof(scope))
                                                        if use(isLocked) or use(isClaimed) then
                                                            return
                                                        end

                                                        return scope:NotificationIcon({
                                                            ZIndex = 100000
                                                        })
                                                    end)
                                                }
                                            })
                                        }
                                    })
                                })
                            end,

                            Content = {
                                scope:Bar({
                                    Size = UDim2.new(0, 16, 1, 0),
                                    Position = UDim2.fromOffset(-24, 0),
                                    AnchorPoint = Vector2.xAxis,
                                    Progress = scope:Computed(function(use)
                                        local level = use(battlepassStates.Level) or 0
                                        local maxLevel = use(battlepassStates.MaxLevel) or 1
                                        local exp = use(battlepassStates.Exp) or 0
                                        local maxExp = use(battlepassStates.ExpPerLevel) or 1
                                        return (level + math.clamp(exp / maxExp, 0, 1)) / maxLevel
                                    end),
                                    Divisions = scope:Computed(function(use)
                                        local rewardCount = use(battlepassStates.RewardCount) or 0
                                        return rewardCount - 1
                                    end),
                                    Orientation = "Vertical",
                                    ReverseFill = true,
                                    IdleShine = false,
                                    Gradient = gradient,
                                    BackgroundColor = Colors.PaperShadow,
                                    StrokeColor = Colors.PaperShadow
                                })
                            },
                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }
                        })
                    },
                    Styling = {
                        scope:UIShadow({
                            BlurRadius = UDim.new(0, 32),
                            Color = Colors.WaterShadow
                        })
                    }
                }),
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UISizeConstraint" {
                        MaxSize = Vector2.new(800, math.huge)
                    }
                }
            })
        }
    }))
end
