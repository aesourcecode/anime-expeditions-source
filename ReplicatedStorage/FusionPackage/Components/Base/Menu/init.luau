local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Checkered = require(Package.Components.Patterns.Checkered),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MenuBackground = require(Package.Components.Base.Menu.Background),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    MenuHeaderBar = require(Package.Components.Base.Menu.HeaderBar),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close)
}

export type Properties = StyledBlock.Properties & {
    Title: Fusion.UsedAs<string>,
    TitleTextSize: Fusion.UsedAs<number>?,
    HeaderIcon: Fusion.UsedAs<string>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    CornerRadius: Fusion.UsedAs<UDim>?,

    DeviceScale: Fusion.UsedAs<number>?,
    HideCloseButton: Fusion.UsedAs<boolean>?,
    HeaderHeight: Fusion.UsedAs<number>?,
    HeaderChildren: Fusion.Child?,
    HeaderFooter: Fusion.Child?,
    DirectChildren: Fusion.Child?,

    OnInitialize: Fusion.UsedAs<() -> ()>?,
    OnClose: (() -> ())?,
    [any]: any
}
local DefaultProperties = {
    Size = Constants.Size.Menu,
    AutomaticSize = Enum.AutomaticSize.None,
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 0,
    Active = true,
    CornerRadius = Constants.CornerRadius.Menu
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling When a Visible state is provided (cached menus that toggle visibility
    -- instead of rebuilding), replay the intro animation on each open.
    local intro = scope:Intro(12, 0.75, nil, props.Visible)
    local strokeIntro = scope:Intro(8, nil, nil, props.Visible)

    local gradient = scope:Fallback(
        props.Gradient,
        scope:Computed(function(use, scope: typeof(scope))
            local color = use(props.Color) or Colors.White
            return ColorSequence.new(color)
        end)
    )
    local initialPosition = scope:Computed(function(use, scope: typeof(scope))
        local position = use(props.Position)
        return position + UDim2.fromScale(0, 0.1)
    end)

    if props.Visible ~= nil then
        scope:Observer(props.Visible):onChange(function()
            if peek(props.Visible) then
                scope:PlaySound("OpenMenu")
            end
        end)
        if peek(props.Visible) then
            scope:PlaySound("OpenMenu")
        end
    else
        scope:PlaySound("OpenMenu")
    end

    local component = scope:StyledBlock(Utils.merge(props, {
        Position = scope:Lerp(initialPosition, props.Position, intro),
        BackgroundTransparency = 1,
        FillDirection = Enum.FillDirection.Vertical,
        Padding = UDim.new(),

        Content = {
            props.Content,

            Header = scope:New "Frame" {
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local headerHeight = use(props.HeaderHeight) or 60
                    return UDim2.new(1, 0, 0, headerHeight)
                end),
                BackgroundTransparency = 1
            },
            Stroke = scope:New "Frame" {
                Size = UDim2.new(1, 0, 0, 2),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.yAxis,
                BackgroundColor3 = Colors.DarkGray,
                BackgroundTransparency = 0.5,
                LayoutOrder = 5
            },
            Padding = scope:New "Frame" {
                Size = UDim2.new(1, 0, 0, 2),
                Position = UDim2.fromScale(0, 1),
                BackgroundTransparency = 1,
                LayoutOrder = 10
            },
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = props.AutomaticSize,
                BackgroundTransparency = 1,
                ClipsDescendants = props.ClipsDescendants,
                LayoutOrder = 20,
                ZIndex = 100,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = scope:Switch(props.AutomaticSize)({
                            [Enum.AutomaticSize.None] = Enum.UIFlexMode.Fill,
                            [Enum.AutomaticSize.Y] = Enum.UIFlexMode.None
                        })
                    },
                    props[Children]
                }
            }
        },
        Styling = {
            props.Styling,

            IntroStroke = scope:Stroke({
                Thickness = 3,
                Inset = 3,
                CornerRadius = props.CornerRadius,
                Color = Colors.White,
                Transparency = scope:Lerp(0.5, 1, props.BackgroundTransparency),
                ZIndex = -100,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient,
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.5, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    }),
                    Rotation = 90,
                    Offset = scope:Lerp(Vector2.yAxis, -Vector2.yAxis, strokeIntro)
                }
            }),
            scope:Stroke({
                Inset = 0,
                Thickness = 3,
                CornerRadius = props.CornerRadius,
                Transparency = props.BackgroundTransparency,
                ZIndex = -190
            }),
            scope:Stroke({
                Thickness = 3,
                Inset = 3,
                CornerRadius = props.CornerRadius,
                Color = Colors.White,
                Transparency = 0.8,
                ZIndex = -190,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient,
                    Rotation = 90
                }
            }),
            scope:Stroke({
                Inset = -3,
                Thickness = 2,
                Color = Colors.White,
                CornerRadius = props.CornerRadius,
                Transparency = props.BackgroundTransparency,
                ZIndex = -190,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient,
                    Rotation = 90
                }
            }),
            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3 or Colors.Black,
                BackgroundTransparency = props.BackgroundTransparency,
                ZIndex = -200,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            },
            Glow = scope:BorderGlow({
                Size = UDim2.new(1, 104, 1, 104),
                ImageTransparency = 0.75,
                ZIndex = -210,

                [Children] = scope:New "UIGradient" {
                    Color = props.Gradient,
                    Rotation = 90
                }
            }),
            scope:MenuHeaderBar({
                Gradient = gradient,
                CornerRadius = props.CornerRadius,
                HeaderHeight = props.HeaderHeight,
                ZIndex = 1000
            })
        },
        Overlay = {
            props.Overlay,

            scope:MenuHeader({
                Text = props.Title,
                TextSize = props.TitleTextSize,
                Icon = props.HeaderIcon,
                Gradient = gradient,
                Position = UDim2.fromOffset(-41, -11)
            }),
            CloseButton = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HideCloseButton) then
                    return scope:CloseButton({
                        Position = UDim2.new(1, 8, 0, -8),
                        AnchorPoint = Vector2.xAxis,

                        [OnEvent("Activated")] = props.OnClose
                    })
                end
            end),
            HeaderFooter = scope:New "Frame" {
                Size = scope:Computed(function(use)
                    local headerHeight = use(props.HeaderHeight) or 60
                    return UDim2.new(1, -24, 0, math.max(headerHeight - 68, 0))
                end),
                Position = UDim2.fromOffset(12, 60),
                BackgroundTransparency = 1,

                [Children] = props.HeaderFooter
            },
            HeaderContent = scope:New "Frame" {
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local headerHeight = use(props.HeaderHeight) or 60
                    return UDim2.new(1, 0, 0, headerHeight)
                end),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 400),
                        PaddingRight = UDim.new(0, 64)
                    },
                    props.HeaderChildren
                }
            }
        },
        [Children] = {
            props.DirectChildren,

            scope:New "UIScale" {
                Scale = props.DeviceScale or scope:DeviceScale()
            }
        }
    }))

    local onInitialize = peek(props.OnInitialize)
    if onInitialize then
        table.insert(scope, task.spawn(onInitialize))
    end

    return component
end
