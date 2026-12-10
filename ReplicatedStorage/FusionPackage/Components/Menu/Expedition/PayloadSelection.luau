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
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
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
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    PayloadButton = require(Package.Components.Menu.Expedition.PayloadButton),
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
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    CornerRadius = UDim.new(0, 8)
}

local camera = workspace.CurrentCamera

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local mapStates = props.MapStates
    local payloads = Dependencies.Information.Payloads
    local sortedPayloads = scope:AssetSorter({ Assets = payloads, Reversed = true })
    local selectedPayload = scope:Value()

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
    selectedPayload:set(peek(equippedPayload))

    local selectedPayloadName = scope:Computed(function(use)
        local id = use(selectedPayload)
        local inventory = use(payloadInventory) or {}
        local data = inventory[id]
        return data and data.Asset or id
    end)

    local payloadStates = scope:PayloadProcessor({ ID = selectedPayload })

    -- Styling
    local _intro = scope:Intro(6)
    local transitionIntro = scope:Intro(6)
    local deviceScale = scope:DeviceScale()
    local gradient = payloadStates.AssetGradient
    local brightGradient = scope:Output(Utils.overlay, gradient)

    local component = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)

    scope:Observer(selectedPayload):onChange(function()
        transitionIntro:setPosition(0)
    end)

    -- Functions
    local function findOwnedPayloadId(payloadName: string): string?
        local inventory = peek(payloadInventory) or {}
        for id, data in inventory do
            if data.Asset == payloadName then
                return id
            end
        end
        return nil
    end
    local function onEquip(payload: string)
        Actions.EquipAsset("Payload", payload)
    end
    local function onUnequip(payload: string)
        Actions.UnequipAsset("Payload", payload)
    end
    local function onBack()
        menuStates.SelectedPage:set("Entry")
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
                Image = scope:Fallback(payloadStates.Image, ""),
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
                    Color = gradient,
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
                Gradient = scope:Output(Utils.overlay, gradient),
                Direction = -Vector2.yAxis,
                Transparency = 0,
                Count = 24,
                ClipsDescendants = true,
                ZIndex = 5
            }),
            scope:ScreenRays({
                Size = UDim2.fromScale(1.1, 1.1),
                Gradient = brightGradient,
                BackgroundTransparency = 0,
                [Keys.Parallax] = true
            }),
            scope:Checkered({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.9,
                ZIndex = 20
            })
        }
    })

    return component:set(scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            Payloads = scope:ThemedBlock({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.X,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                Padding = UDim.new(0, 12),
                Theme = "DarkGray",
                StrokeTransparency = 0.5,
                LineJoinMode = Enum.LineJoinMode.Miter,
                CornerRadius = UDim.new(),
                LayoutOrder = 10,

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
                                Icon = Images.Icons_26px.Wagon,
                                ImageGradient = mapStates.GamemodeGradient,
                                GradientRotation = 90
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Payload Skins",
                                TextSize = 24,
                                TextGradient = mapStates.GamemodeGradient,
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
                                        Color = mapStates.GamemodeGradient
                                    }
                                }),
                                scope:Stroke({
                                    Inset = 2,
                                    Thickness = 2,
                                    Color = Colors.White,
                                    Transparency = 0.75,
                                    LineJoinMode = Enum.LineJoinMode.Miter,

                                    [Children] = scope:New "UIGradient" {
                                        Color = mapStates.GamemodeGradient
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
                                        Color = mapStates.GamemodeGradient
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

                        ItemCount = scope:Length(payloads),
                        ItemHeight = 160,
                        ItemPadding = 16,

                        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                            local payload = scope:KeyOf(sortedPayloads, index)

                            return scope:PayloadButton({
                                Size = UDim2.new(1, 0, 0, 160),
                                Asset = payload,
                                Selected = scope:IsEqual(selectedPayloadName, payload), --scope:IsEqual(selectedPayload, payload),
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    local name = peek(payload)
                                    selectedPayload:set(findOwnedPayloadId(name) or name)
                                    -- selectedPayload:set(peek(payload))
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

                                [OnEvent("Activated")] = onBack,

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
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 48), true),
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true)
                            },
                            Gamemode = scope:FlowLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Payload Skin",
                                Icon = Images.Icons_26px.Wagon,
                                TextSize = 24,
                                TextGradient = gradient,
                                GradientRotation = 90,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            }),
                            MapName = scope:ShadowTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = payloadStates.DisplayName,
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

                                Content = scope:ShadowTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = payloadStates.Description,
                                    TextSize = 20,
                                    GradientRotation = 90,
                                    TextTransparency = 0.2,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    TextWrapped = true
                                }),
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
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
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = 200,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16),
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 16), true)
                            },
                            Equip = scope:Computed(function(use, scope: typeof(scope))
                                -- if not use(payloadStates.Owned) then return end

                                return scope:PrimaryButton({
                                    Size = UDim2.fromOffset(320, 72),
                                    Text = scope:Computed(function(use)
                                        if use(payloadStates.Equipped) then
                                            return "Unequip Payload"
                                        end
                                        if not use(payloadStates.Owned) then
                                            return "Not Owned"
                                        end
                                        return "Equip Payload"
                                    end),
                                    TextSize = 24,
                                    Gradient = scope:Switch(payloadStates.Equipped)({
                                        Default = Colors.Gradients.Green,
                                        [true] = Colors.Gradients.Red
                                    }),
                                    Disabled = scope:Not(payloadStates.Owned),

                                    [OnEvent("Activated")] = function()
                                        if peek(payloadStates.Equipped) then
                                            onUnequip(peek(payloadStates.ID))
                                        else
                                            onEquip(peek(payloadStates.ID))
                                        end
                                    end
                                })
                            end),
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(72, 72),
                                Icon = Images.Icons_26px.Search,
                                Gradient = Colors.Gradients.Grey,
                                Visible = scope:IsNotEqual(payloadStates.Asset, "DefaultPayload"),
                                LayoutOrder = 10,

                                [Keys.Tooltip] = "View Obtainments",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    Actions.PromptObtainments(peek(payloadStates.Asset))
                                end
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
                        Position = UDim2.fromScale(0.5, 0.55),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        PayloadStates = payloadStates,
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local inputPosition = use(inputPosition) or Vector2.zero
                            return CFrame.fromOrientation(0, inputPosition.X * 0.25, 0)
                        end),
                        Scale = 0.11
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
    })))
end
