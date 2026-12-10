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
    ViewportGui = require(Package.Components.Base.ViewportGui),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    Checkered = require(Package.Components.Patterns.Checkered),
    LockCamera = require(Package.Components.Camera.LockCamera),
    PayloadViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Payload),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    PayloadProcessor = require(Package.Components.Processors.Asset.Payload),
    MapButton = require(Package.Components.Menu.Expedition.MapButton),
    SelectButton = require(Package.Components.Menu.MapSelection.SelectButton),
    MatchmakingButton = require(Package.Components.Menu.MapSelection.MatchmakingButton)
}

type Properties = StyledBlock.Properties & {
    MenuStates: {
        SelectedPage: Fusion.UsedAs<string>,
        SelectedMap: Fusion.UsedAs<string>,
        DifficultyLevel: Fusion.UsedAs<number>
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

    -- Prompt Expedition tutorial
    Actions.PromptTutorial("Expedition")

    -- States
    local menuStates = props.MenuStates
    local mapStates = props.MapStates
    local maps = Dependencies.Information.Maps:GetOrderedMaps("Expedition")
    local maxDifficultyLevel = #Dependencies.Information.Expeditions.DifficultyInfo

    local payloadInventory = scope:TKeyOf(Dependencies.PlayerData, { "PayloadData" }, {})
    local equippedPayload = scope:Computed(function(use)
        local payloadInventory = use(payloadInventory) or {}

        for payloadId, payloadData in payloadInventory do
            if payloadData.Equipped then
                return payloadId
            end
        end
        return "DefaultPayload"
    end)
    local payloadStates = scope:PayloadProcessor({ ID = equippedPayload })

    -- Styling
    local intro = scope:Intro(6)
    local transitionIntro = scope:Intro(6)
    local deviceScale = scope:DeviceScale()
    local gradient = mapStates.GamemodeGradient
    local _brightGradient = scope:Output(Utils.overlay, gradient)

    scope:Observer(menuStates.SelectedMap):onChange(function()
        transitionIntro:setPosition(0)
    end)

    -- Functions
    local function onCustomizePayload()
        menuStates.SelectedPage:set("PayloadSelection")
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

                [Keys.Parallax] = true,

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
                    Color = mapStates.DifficultyGradient,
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
            Front = scope:New "Frame" {
                Size = UDim2.new(1, 320, 1, 96),
                BackgroundTransparency = 1,
                ZIndex = 5,

                [Keys.Parallax] = true,

                [Children] = {
                    scope:Shine({
                        Size = UDim2.fromScale(2, 2),
                        Position = UDim2.fromScale(0.5, 0),
                        AnchorPoint = Vector2.new(0.5, 0.75),
                        -- Gradient = gradient,
                        Transparency = 0.5,

                        [Children] = scope:New "UIAspectRatioConstraint" {}
                    })
                }
            },
            Back = scope:New "Frame" {
                Size = UDim2.new(1, 160, 1, 24),
                BackgroundTransparency = 1,
                ZIndex = 5,

                [Keys.Parallax] = true,

                [Children] = {
                    scope:Shine({
                        Size = UDim2.fromScale(3, 3),
                        Position = UDim2.fromScale(0.5, 0),
                        AnchorPoint = Vector2.new(0.5, 0.75),
                        Rotation = 90,
                        -- Gradient = gradient,
                        Transparency = 0.5,

                        [Children] = scope:New "UIAspectRatioConstraint" {}
                    })
                }
            },
            scope:DirectionalSpecks({
                Gradient = scope:Output(Utils.overlay, mapStates.DifficultyGradient),
                Direction = -Vector2.yAxis,
                Transparency = 0,
                Count = 24,
                ClipsDescendants = true,
                ZIndex = 5
            }),
            scope:ScreenRays({
                Size = UDim2.fromScale(1.1, 1.1),
                [Keys.Parallax] = true
            }),
            scope:Checkered({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.9,
                ZIndex = 20
            })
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
                    Label = scope:StyledBlock({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 6),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8),
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            scope:Icon_26px({
                                Icon = Images.Icons_26px.Shield,
                                ImageGradient = gradient,
                                GradientRotation = 90
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Payload Defense",
                                TextSize = 24,
                                TextGradient = gradient,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 10
                            })
                        },
                        Styling = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.25,

                            [Children] = {
                                scope:Stroke({
                                    Thickness = 2,
                                    Color = Colors.White,
                                    LineJoinMode = Enum.LineJoinMode.Miter,

                                    [Children] = scope:New "UIGradient" {
                                        Color = gradient
                                    }
                                }),
                                scope:Stroke({
                                    Inset = 2,
                                    Thickness = 2,
                                    Color = Colors.White,
                                    Transparency = 0.75,
                                    LineJoinMode = Enum.LineJoinMode.Miter,

                                    [Children] = scope:New "UIGradient" {
                                        Color = gradient
                                    }
                                }),
                                scope:Stroke({
                                    Inset = -2,
                                    Thickness = 2,
                                    LineJoinMode = Enum.LineJoinMode.Miter
                                }),
                                scope:New "Frame" {
                                    Size = UDim2.new(0, 8, 1, 0),
                                    Position = UDim2.fromScale(1, 0),
                                    AnchorPoint = Vector2.xAxis,

                                    [Children] = scope:New "UIGradient" {
                                        Color = gradient
                                    }
                                }
                            }
                        },
                        [Children] = scope:New "UIFlexItem" {
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        }
                    }),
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
            MapPreview = scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 32),
                LayoutOrder = 10,

                Content = {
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
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true)
                            },
                            Gamemode = scope:FlowLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = mapStates.GamemodeDisplayName,
                                Icon = Images.Icons_26px.Compass,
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
                                LayoutOrder = 10
                            }),
                            DescriptionPadding = scope:New "Frame" {
                                Size = UDim2.fromOffset(0, 8),
                                BackgroundTransparency = 1,
                                LayoutOrder = 40
                            },
                            Description = scope:StyledScrollingFrame({
                                Size = UDim2.new(0, 480, 1, 0),
                                Padding = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8),
                                UIScale = deviceScale,
                                LayoutOrder = 50,

                                Content = scope:ForPairs({
                                    "Defend the payload!",
                                    "Place units on your payload to defend against hordes of enemies.",
                                    "Upgrade your payload and survive until the end!"
                                }, function(
                                    use,
                                    scope: typeof(scope),
                                    index: number,
                                    text: string
                                )
                                    return index,
                                        scope:ShadowTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = text,
                                            TextSize = 20,
                                            GradientRotation = 90,
                                            TextTransparency = 0.2,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            TextWrapped = true,
                                            LayoutOrder = index
                                        })
                                end),
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Difficulties = scope:Block({
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 70,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 32)
                            },
                            Label = scope:FlowLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Icon = Images.Icons_26px.Skull,
                                Text = "Difficulty",
                                TextSize = 24,
                                TextGradient = gradient,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            }),
                            Buttons = scope:GradientBlock({
                                Size = UDim2.fromOffset(360, 96),
                                AutomaticSize = Enum.AutomaticSize.None,
                                BackgroundTransparency = 0.75,
                                Gradient = mapStates.DifficultyGradient,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 10,
                                ZIndex = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    scope:ForPairs(
                                        { -1, 1 },
                                        function(use, scope: typeof(scope), index: number, alpha: number)
                                            local bound = scope:Switch(alpha)({
                                                [-1] = 1,
                                                [1] = maxDifficultyLevel
                                            })
                                            local isDisabled = scope:IsEqual(menuStates.DifficultyLevel, bound)

                                            return index,
                                                scope:DarkGrayButton({
                                                    Size = UDim2.fromScale(1, 1),
                                                    Icon = scope:Switch(alpha)({
                                                        [-1] = Images.Icons_26px.Minus,
                                                        [1] = Images.Icons_26px.Add
                                                    }),
                                                    Disabled = isDisabled,
                                                    LayoutOrder = alpha,

                                                    [OnEvent("Activated")] = function()
                                                        local currentLevel = peek(menuStates.DifficultyLevel)
                                                        local maxDifficultyLevel = peek(maxDifficultyLevel)
                                                        local newLevel =
                                                            math.clamp(currentLevel + alpha, 1, maxDifficultyLevel)
                                                        menuStates.DifficultyLevel:set(newLevel)
                                                    end,

                                                    [Children] = scope:New "UIAspectRatioConstraint" {}
                                                })
                                        end
                                    ),
                                    scope:BlackBlock({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 2),

                                        Content = {
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Output(
                                                    string.format,
                                                    "Difficulty %i",
                                                    menuStates.DifficultyLevel
                                                ),
                                                TextSize = 18,
                                                TextTransparency = 0.25,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                LayoutOrder = 10
                                            }),
                                            Overlay = scope:Block({
                                                Position = UDim2.fromScale(0.5, 1),
                                                AnchorPoint = Vector2.new(0.5, 0.6),
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                                [Children] = {
                                                    scope:Computed(function(use, scope: typeof(scope))
                                                        local difficultyLevel = use(menuStates.DifficultyLevel) or 1
                                                        local selectedMap = use(menuStates.SelectedMap)
                                                        local output = {}

                                                        for index = 1, difficultyLevel do
                                                            local introDelay = (index - 1) * 0.1
                                                            local intro = scope:Intro(12, nil, introDelay)

                                                            table.insert(
                                                                output,
                                                                scope:StyledBlock({
                                                                    LayoutOrder = index,

                                                                    Content = scope:Icon_26px({
                                                                        Size = UDim2.fromOffset(32, 32),
                                                                        Icon = Images.Icons_26px.Skull,
                                                                        ImageGradient = mapStates.DifficultyGradient,
                                                                        ImageTransparency = scope:Lerp(1, 0, intro),
                                                                        GradientRotation = 90
                                                                    }),
                                                                    Overlay = scope:SparkleRing({
                                                                        Size = UDim2.fromScale(2.5, 2.5),
                                                                        Gradient = mapStates.DifficultyGradient,
                                                                        Delay = introDelay
                                                                    })
                                                                })
                                                            )
                                                        end
                                                        return output
                                                    end)
                                                }
                                            })
                                        },
                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                },
                                Styling = {
                                    scope:Computed(function(use, scope: typeof(scope))
                                        local difficultyLevel = use(menuStates.DifficultyLevel) or 1
                                        local selectedMap = use(menuStates.SelectedMap)

                                        return scope:ShineSwipe({
                                            Size = UDim2.fromScale(1, 1),
                                            Gradient = mapStates.DifficultyGradient,
                                            BackgroundTransparency = 0,
                                            CornerRadius = Constants.CornerRadius.Tooltip,
                                            Rotation = -90
                                        })
                                    end)
                                }
                            })
                        }
                    }),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 100,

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
                                    Slots = scope:DarkGrayVirtualScroller({
                                        BackgroundTransparency = 0.75,
                                        Rewards = mapStates.Rewards,
                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                        ScrollingFrameConstructor = Components.RewardScroller,
                                        StyledBlockConstructor = Components.BlackBlock,
                                        UIScale = deviceScale,
                                        Intro = intro,
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            Right = scope:Block({
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 100,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill,
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,

                                        [Children] = {
                                            scope:ShadowTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = payloadStates.DisplayName,
                                                TextSize = 36,
                                                TextXAlignment = Enum.TextXAlignment.Right
                                            }),
                                            scope:ShadowTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = scope:Output(string.format, "%s Payload", payloadStates.Rarity),
                                                TextSize = 24,
                                                TextXAlignment = Enum.TextXAlignment.Right,
                                                TextGradient = scope:ScrollingGradient({
                                                    ColorSequence = payloadStates.Gradient
                                                }),
                                                GradientRotation = 0,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                LayoutOrder = 10
                                            })
                                        }
                                    }),
                                    scope:ShadowTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = payloadStates.Description,
                                        TextSize = 20,
                                        GradientRotation = 90,
                                        TextTransparency = 0.2,
                                        TextXAlignment = Enum.TextXAlignment.Right,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextWrapped = true
                                    }),
                                    ChangePayload = scope:DarkGrayButton({
                                        Size = UDim2.fromOffset(280, 64),
                                        Text = "Customize Payload",
                                        Icon = Images.Icons_26px.Change,
                                        Gradient = gradient,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = onCustomizePayload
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
                        LayoutOrder = 200,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 32),
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 16), true)
                            },
                            scope:SelectButton({
                                Size = UDim2.fromOffset(360, 72),
                                MapStates = mapStates,
                                OnSelect = function(queueData: Types.QueueData)
                                    return props.OnSelect(Utils.merge(queueData, {
                                        DifficultyLevel = peek(menuStates.DifficultyLevel)
                                    }))
                                end
                            }),
                            scope:MatchmakingButton({
                                Size = UDim2.fromOffset(360, 72),
                                MapStates = mapStates,
                                OnMatchmake = function(queueData: Types.QueueData)
                                    return props.OnMatchmake(Utils.merge(queueData, {
                                        DifficultyLevel = peek(menuStates.DifficultyLevel)
                                    }))
                                end,
                                LayoutOrder = 10
                            })
                        }
                    })
                },
                Styling = {
                    Vignette = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = Images.VignetteOverlay,
                        ImageColor3 = Colors.Black
                    },
                    scope:PayloadViewportModel({
                        Position = UDim2.fromScale(0.75, 0.7),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        PayloadStates = payloadStates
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
