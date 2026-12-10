local StarterGui = game:GetService("StarterGui")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    WaterDecal = require(Package.Components.Decals.Water),
    SkyBackground = require(Package.Components.Menu.MapSelection.Background),
    MapButton = require(Package.Components.Menu.MapSelection.MapButton),
    RewardPreview = require(Package.Components.Menu.MapSelection.RewardPreview)
}

type Properties = StyledBlock.Properties & {
    SelectedMap: Fusion.Value<string>?,
    MapTags: Fusion.UsedAs<{
        [string]: { [string]: true }
    }>?,
    Gamemode: Fusion.UsedAs<string>?,
    QueueData: Fusion.UsedAs<Types.QueueData?>,
    Guide: Fusion.UsedAs<boolean>?,
    UIScale: Fusion.UsedAs<number>?,

    OnClose: (() -> ())?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Active = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedMap = props.SelectedMap
    local isMapUnselected = scope:IsInvalid(selectedMap, "string")

    local orderedMaps = scope:Computed(function(use, scope: typeof(scope))
        local gamemode = use(props.Gamemode)
        return Dependencies.Information.Maps:GetOrderedMaps(gamemode)
    end)

    -- Styling
    local _guiInset = scope:GuiInset()
    local deviceScale = scope:Fallback(props.UIScale, scope:DeviceScale(nil, 1.1))
    local canvasPosition = scope:Value(Vector2.zero)

    local skyGradient = scope:Switch(props.Gamemode)({
        Default = Colors.Gradients.StorySky,
        Raid = Colors.Gradients.RaidSky
    })

    Actions.ToggleTopBar(false)
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)

    table.insert(scope, function()
        Actions.ToggleTopBar(true)
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
    end)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:StyledBlock(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                Content = {
                    props.Content,

                    Header = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                                PaddingRight = scope:InsetPadding("Right", UDim.new(), true),
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true)
                            },
                            scope:Computed(function(use, scope: typeof(scope))
                                if not use(isMapUnselected) then
                                    return
                                end

                                return scope:MenuHeader({
                                    Text = props.Gamemode,
                                    Gradient = scope:Switch(props.Gamemode)(Constants.GamemodeGradients)
                                })
                            end)
                        }
                    },
                    Content = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(), true),
                                PaddingRight = scope:InsetPadding("Right", UDim.new(), true)
                            },
                            Maps = scope:VirtualScroller({
                                Size = UDim2.new(1, 0, 1, -8),
                                BackgroundTransparency = 1,
                                ScrollingDirection = Enum.ScrollingDirection.X,
                                ScrollBarImageColor3 = props.ScrollBarImageColor3 or Colors.Black,
                                ScrollBarThickness = 16,
                                ClipsDescendants = false,
                                CanvasPosition = canvasPosition,
                                Interactable = isMapUnselected,
                                UIScale = deviceScale,

                                ItemHeight = 560,
                                ItemPadding = 32,
                                ItemCount = scope:Length(orderedMaps),

                                RenderItem = function(scope: typeof(scope), index: number)
                                    local intro = scope:Intro(12)
                                    local map = scope:KeyOf(orderedMaps, index)

                                    return scope:New "Frame" {
                                        Size = UDim2.new(0, 560, 1, 0),
                                        BackgroundTransparency = 1,
                                        LayoutOrder = index,

                                        [Children] = {
                                            scope:MapButton({
                                                Map = map,
                                                Gamemode = props.Gamemode,
                                                Gradient = scope:Output(
                                                    Utils.overlay,
                                                    scope:Output(Utils.overlay, skyGradient)
                                                ),
                                                Active = isMapUnselected,
                                                Tags = scope:TKeyOf(props.MapTags, { map }, {}),

                                                [OnEvent("Activated")] = function()
                                                    selectedMap:set(peek(map))
                                                end,

                                                [Children] = {
                                                    scope:New "UIScale" {
                                                        Scale = scope:Lerp(0.8, 1, intro)
                                                    }
                                                }
                                            }),
                                            scope:RewardPreview({
                                                Position = UDim2.new(0.5, 0, 1, 24),
                                                AnchorPoint = Vector2.new(0.5, 0),
                                                Gradient = Colors.Gradients.BrightYellow,
                                                MapName = map,
                                                Gamemode = props.Gamemode,
                                                LayoutOrder = 10,
                                                ZIndex = 10000
                                            })
                                        }
                                    }
                                end,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 64),
                                        PaddingRight = UDim.new(0, 64),
                                        PaddingBottom = UDim.new(0, 280)
                                    }
                                }
                            })
                        },
                        Styling = {
                            Water = scope:New "Frame" {
                                Size = UDim2.new(1, 0, 0, 640),
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                BackgroundTransparency = 0,
                                BackgroundColor3 = Color3.fromRGB(0, 107, 232),
                                ZIndex = -50,

                                [Children] = {
                                    Stroke = scope:New "Frame" {
                                        Size = UDim2.new(1, 0, 0, 3),
                                        AnchorPoint = Vector2.yAxis,
                                        BackgroundTransparency = 0,
                                        BackgroundColor3 = Colors.Black
                                    },
                                    Shine = scope:New "Frame" {
                                        Size = UDim2.new(1, 0, 0, 4),
                                        BackgroundTransparency = 0.75
                                    },
                                    WaterDecals = scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Vertical,
                                        Padding = UDim.new(0, -32),
                                        ZIndex = -100,

                                        [Children] = {
                                            scope:ForPairs(
                                                table.create(5, true),
                                                function(use, scope: typeof(scope), index: number)
                                                    return index,
                                                        scope:WaterDecal({
                                                            Size = UDim2.new(1, 0, 0, 115),
                                                            Velocity = index * 0.025,
                                                            Progress = scope:KeyOf(canvasPosition, "X"),
                                                            ImageTransparency = (index - 1) * 0.2,
                                                            Index = index
                                                        })
                                                end
                                            )
                                        }
                                    }),
                                    GradientOverlay = scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = 0.35,

                                        [Children] = scope:New "UIGradient" {
                                            Color = skyGradient,
                                            Transparency = NumberSequence.new(0, 0.75),
                                            Rotation = 90
                                        }
                                    }
                                }
                            }
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Footer = scope:Computed(function(use, scope: typeof(scope))
                        if props.OnClose then
                            return scope:ScreenFooter({
                                Actions = {
                                    Back = {
                                        Text = "Back",
                                        ContentType = "LeftContent",

                                        [OnEvent("Activated")] = props.OnClose
                                    }
                                }
                            })
                        end
                    end)
                },
                Styling = {
                    props.Styling,

                    scope:SkyBackground({
                        Gradient = skyGradient,
                        ZIndex = -100
                    })
                },
                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }))
        }
    }))
end
