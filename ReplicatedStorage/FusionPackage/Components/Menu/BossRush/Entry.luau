local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    ThemedButton = require(Package.Components.Base.Button.Themed),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    UnitViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    UIParticles = require(Package.Components.UIParticles.UIParticles),
    Checkered = require(Package.Components.Patterns.Checkered),
    LockCamera = require(Package.Components.Camera.LockCamera),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    MapButton = require(Package.Components.Menu.Expedition.MapButton),
    BossPreview = require(Package.Components.Menu.MapSelection.BossPreview),
    SelectButton = require(Package.Components.Menu.MapSelection.SelectButton),
    MatchmakingButton = require(Package.Components.Menu.MapSelection.MatchmakingButton),
    AssetBuffsButton = require(Package.Components.Menu.MapSelection.AssetBuffsButton),
    BannerButton = require(Package.Components.Menu.Summon.BannerButton),
    BossRushPortalOrbButton = require(Package.Components.Gamemodes.BossRush.BossRushPortalOrbButton)
}

type Properties = StyledBlock.Properties & {
    MenuStates: {
        SelectedPage: Fusion.UsedAs<string>,
        SelectedMap: Fusion.UsedAs<string>,
        SelectedGateIndex: Fusion.UsedAs<number>
    },
    MapStates: QueueDataProcessor.State,

    OnSelect: (Types.QueueData) -> (),
    OnMatchmake: (Types.QueueData) -> (),
    OnClose: () -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(0, 8)
}

local camera = workspace.CurrentCamera

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local mapStates = props.MapStates

    local maps = Dependencies.Information.Maps:GetOrderedMaps("BossRush")
    local featuredAsset = scope:TKeyOf(mapStates.PreviewInfo, { "FeaturedAsset" }, "BenimaruEVO")
    local _featuredAssetStates = scope:AssetInfoProcessor(featuredAsset)

    -- Styling
    local intro = scope:Intro(6)
    local transitionIntro = scope:Intro(6)
    local deviceScale = scope:DeviceScale()
    local gradient = mapStates.GamemodeGradient
    local brightGradient = scope:Output(Utils.overlay, gradient)
    local primaryColor = scope:TKeyOf(gradient, { "Keypoints", 1, "Value" })

    scope:Observer(menuStates.SelectedMap):onChange(function()
        transitionIntro:setPosition(0)
    end)

    Actions.PromptTutorial("BossRush")

    -- Functions
    local function selectPage(page: string)
        menuStates.SelectedPage:set(page)
    end

    -- Background
    scope:LockCamera(camera.CFrame.Position + Vector3.new(0, 500, 0))
    scope:ViewportGui({
        Transparency = 0,
        LightInfluence = 0,
        Distance = 5,
        ZOffset = -10,

        [Children] = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black
            },
            MapPreview = scope:New "ImageLabel" {
                Size = UDim2.new(1, 48, 1, 48),
                BackgroundTransparency = 1,
                Image = scope:Fallback(mapStates.PreviewImage, ""),
                ScaleType = Enum.ScaleType.Crop,

                -- [Keys.Parallax] = true,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(0, 0.5),
                    Rotation = 90
                }
            },
            Gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.5,
                ZIndex = 11,

                [Children] = scope:New "UIGradient" {
                    Color = brightGradient,
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            },
            BlackGradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.Black,
                ZIndex = 10,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            },
            scope:ScreenRays({
                Size = UDim2.fromScale(1.1, 1.1),
                Gradient = brightGradient,
                BackgroundTransparency = 0

                -- [Keys.Parallax] = true,
            }),
            scope:Checkered({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.9,
                ZIndex = 20
            }),
            Vignette = scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = Images.VignetteOverlay,
                ImageColor3 = Colors.Black
            }
        }
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            Maps = scope:ThemedBlock({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.X,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                Padding = UDim.new(0, 12),
                Theme = "DarkGray",
                StrokeTransparency = 0.5,
                LineJoinMode = Enum.LineJoinMode.Miter,
                CornerRadius = UDim.new(),

                Content = {
                    scope:New "UIPadding" {
                        PaddingRight = UDim.new(0, 16),
                        PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 16), true),
                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true),
                        PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 16), true)
                    },
                    scope:BlackVirtualScroller({
                        Size = UDim2.new(0, 360, 1, 0),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16),
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        LayoutOrder = 10,

                        ItemCount = scope:Length(maps),
                        ItemHeight = 160,
                        ItemPadding = 16,

                        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                            local mapName = scope:KeyOf(maps, index)

                            return scope:MapButton({
                                Size = UDim2.new(1, 0, 0, 160),
                                MapName = mapName,
                                Gamemode = "BossRush",
                                Selected = scope:IsEqual(menuStates.SelectedMap, mapName),
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    menuStates.SelectedMap:set(peek(mapName))
                                end
                            })
                        end,
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Footer = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 72),
                                Color = Colors.Gray,
                                Text = "Back",
                                TextSize = 24,

                                [OnEvent("Activated")] = props.OnClose,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 5
                                }
                            })
                        }
                    })
                }
            }),
            Content = scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 32),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true)
                    },
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 2),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 32),
                                PaddingRight = UDim.new(0, 32)
                            },
                            Gamemode = scope:FlowLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = mapStates.GamemodeDisplayName,
                                Icon = Images.Icons_26px.Skull,
                                TextSize = 24,
                                TextGradient = gradient,
                                GradientRotation = 90,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            }),
                            MapName = scope:ShadowTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = mapStates.DisplayName,
                                TextSize = 48,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 32)
                                    }
                                }
                            }),
                            Description = scope:StyledScrollingFrame({
                                Size = UDim2.new(0, 480, 1, 0),
                                Padding = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 8),
                                UIScale = deviceScale,
                                ClipsDescendants = false,
                                LayoutOrder = 50,

                                Content = {
                                    scope:ThemedBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Theme = "BossRush",
                                        Gradient = gradient,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 12),
                                                PaddingBottom = UDim.new(0, 12),
                                                PaddingLeft = UDim.new(0, 32),
                                                PaddingRight = UDim.new(0, 32)
                                            },
                                            scope:SplitTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = "Defeat the Boss!\n \n"
                                                    .. "The boss is protected by several gates—portals to smaller stages within the Boss Rush. Each gate awards buffs for completion.\n \n"
                                                    .. "Clear two to reveal the boss' vulnerability, and clear them all to decimate the final fight!",
                                                TextSize = 20,
                                                GradientRotation = 90,
                                                TextTransparency = 0.2,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                            })
                                        }
                                    }),
                                    scope:ThemedBlock({
                                        Theme = "Black",
                                        LayoutOrder = 100,
                                        ZIndex = -100,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 16),
                                                PaddingBottom = UDim.new(0, 16),
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16)
                                            },
                                            scope:BannerButton({
                                                Size = UDim2.fromOffset(320, 96),
                                                Banner = scope:Output(string.format, "%sBanner", mapStates.MapName),
                                                SubText = "Boss Rush Banner",
                                                TextSize = 28,

                                                [OnEvent("Activated")] = function()
                                                    selectPage("Banner")
                                                end
                                            })
                                        },

                                        Styling = {
                                            scope:ThemedBlock({
                                                Size = UDim2.fromOffset(480, 480),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 4),
                                                Theme = "UIParticles",
                                                Gradient = gradient,
                                                ZIndex = -1000
                                            })
                                        }
                                    })
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 50,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 32),
                                PaddingRight = UDim.new(0, 32)
                            },
                            Rewards = scope:Block({
                                Size = UDim2.fromOffset(640, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    Label = scope:FlowLabel({
                                        Icon = Images.Icons_26px.Gift,
                                        Text = "Rewards",
                                        TextSize = 24,
                                        TextGradient = gradient,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    }),
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 5,

                                        [Children] = {
                                            scope:ForPairs(
                                                table.create(6, true),
                                                function(use, scope: typeof(scope), index: number)
                                                    local isSelected =
                                                        scope:IsEqual(menuStates.SelectedGateIndex, index)

                                                    return index,
                                                        scope:BossRushPortalOrbButton({
                                                            Size = UDim2.fromOffset(64, 64),
                                                            Index = index,
                                                            Gradient = gradient,
                                                            Selected = isSelected,
                                                            LayoutOrder = index,

                                                            [Keys.Tooltip] = `{index} Gate Clear Reward`,
                                                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                            [OnEvent("Activated")] = function()
                                                                menuStates.SelectedGateIndex:set(index)
                                                            end
                                                        })
                                                end
                                            )
                                        }
                                    }),
                                    Slots = scope:StyledVirtualScroller({
                                        BackgroundTransparency = 0.75,
                                        Rewards = mapStates.Rewards,
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollingFrameConstructor = Components.RewardScroller,
                                        StyledBlockConstructor = Components.ThemedBlock,
                                        Theme = "BossRush",
                                        Gradient = gradient,
                                        UIScale = deviceScale,
                                        Intro = intro,
                                        LayoutOrder = 10
                                    })
                                }
                            })
                        }
                    }),
                    Actions = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(0.75, 0),
                                Rotation = 90
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 32),
                                PaddingRight = UDim.new(0, 32),
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 16), true)
                            },
                            scope:SelectButton({
                                Size = UDim2.fromOffset(360, 72),
                                MapStates = mapStates,
                                OnSelect = function(queueData: Types.QueueData)
                                    return props.OnSelect(queueData)
                                end
                            }),
                            scope:MatchmakingButton({
                                Size = UDim2.fromOffset(360, 72),
                                MapStates = mapStates,
                                OnMatchmake = function(queueData: Types.QueueData)
                                    return props.OnMatchmake(queueData)
                                end,
                                LayoutOrder = 10
                            }),
                            AssetBuffs = scope:Computed(function(use, scope: typeof(scope))
                                if use(mapStates.HasAssetBuffs) then
                                    return scope:AssetBuffsButton({
                                        Size = UDim2.fromOffset(360, 72),
                                        MapStates = mapStates,
                                        StackOrder = props.StackOrder,
                                        LayoutOrder = 20
                                    })
                                end
                            end)
                        }
                    })
                },
                Styling = {
                    -- scope:BossPreview { MapStates = mapStates, },
                    FeaturedUnit = scope:UnitViewportModel({
                        Size = UDim2.fromOffset(320, 320),
                        Position = UDim2.fromScale(0.7, 0.6),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Asset = featuredAsset,
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local transitionIntro = use(transitionIntro)
                            return CFrame.new(0, math.lerp(-0.1, 0, transitionIntro), 0)
                        end),
                        OutlineColor = primaryColor,
                        OutlineTransparency = 0,
                        FillColor = Colors.Black,
                        FillTransparency = 1,
                        Distance = 4,
                        RarityAuraEnabled = false
                    }),
                    scope:UIParticles({
                        Preset = "BossRush",
                        Gradient = gradient
                    })
                },
                Overlay = {
                    Transition = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = transitionIntro,
                        ZIndex = 100
                    }
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
