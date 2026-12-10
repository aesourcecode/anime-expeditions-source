local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Button = require(Package.Components.Base.Button)
local Components = {
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    HoverSparkle = require(Package.Components.Effects.HoverSparkle),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Button = require(Package.Components.Base.Button),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    AssetInfo = require(Package.Components.Processors.Asset.AssetInfo),
    InputBindingProcessor = require(Package.Components.Processors.InputBinding)
}

export type Properties = Button.Properties & {
    Menu: Fusion.UsedAs<string>,
    Icon: Fusion.UsedAs<string>?,
    IconShine: Fusion.UsedAs<string>?,
    IconGradient: Fusion.UsedAs<ColorSequence>?,
    Label: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Content: Fusion.Child?,
    Styling: Fusion.Child?,
    Overlay: Fusion.Child?,
    Labels: Fusion.Child?,

    ColorIcon: Fusion.UsedAs<boolean>?,
    StrokeThickness: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    OnActivated: () -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(90, 90),
    CornerRadius = UDim.new(0, 10),
    StrokeThickness = 4,
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local inputName = scope:Output(string.format, "Toggle%s", props.Menu)
    local inputStates = scope:InputBindingProcessor(inputName)

    -- Styling
    local icon = scope:Value()
    local gradient = scope:Fallback(props.Gradient, scope:KeyOf(Colors.Gradients, props.Menu))
    local iconGradient = scope:Fallback(props.IconGradient, gradient)
    local brightIconGradient = scope:Output(Utils.overlay, iconGradient)

    -- Button States
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local pressSpring = scope:Spring(scope:Value(0), 30)

    -- Shine
    local shineImage = scope:Fallback(props.IconShine, scope:KeyOf(Images.HighlightedMenuIcons, props.Menu), "")
    local shineGradient = scope:Switch(props.ColorIcon)({
        Default = Colors.Gradients.SolidWhite,
        [true] = brightIconGradient
    })
    local function shineIcon()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = shineImage,
            Gradient = shineGradient,
            ScaleType = Enum.ScaleType.Crop,
            Rotation = 45,
            CornerRadius = props.CornerRadius,
            Parent = icon
        })
    end

    local lastActivatedTime = 0
    local function onActivated(...)
        local now = os.clock()
        if now - lastActivatedTime < 0.1 then
            return
        end

        lastActivatedTime = now

        if not props.OnActivated then
            return
        end

        props.OnActivated(...)
    end
    table.insert(
        scope,
        scope:Observer(buttonStates.Hovering):onChange(function()
            if peek(buttonStates.Hovering) then
                shineIcon()
            end
        end)
    )
    table.insert(
        scope,
        scope:Observer(buttonStates.Pressing):onChange(function()
            if peek(buttonStates.Pressing) then
                shineIcon()
            end
        end)
    )
    table.insert(
        scope,
        scope:Observer(buttonStates.Pressing):onChange(function()
            if not peek(buttonStates.Pressing) then
                return
            end
            pressSpring:addVelocity(100)
        end)
    )

    return button:set(scope:Button(Utils.merge(props, {
        [OnEvent("Activated")] = onActivated,

        Content = {
            Input = scope:Computed(function(use, scope: typeof(scope))
                local menu = use(props.Menu)
                scope:BindInputBegan(`Toggle{menu}`, onActivated)
            end),

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 10, 1, 10), buttonStates.Spring),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                Content = props.Content,
                Styling = {
                    props.Styling,

                    Icon = icon:set(scope:New "ImageLabel" {
                        Size = UDim2.new(1, 10, 1, 10),
                        Position = UDim2.fromScale(0.5, 0.5),
                        Rotation = scope:Lerp(0, 10, buttonStates.Spring),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(props.Icon, scope:KeyOf(Images.MenuIcons, props.Menu), ""),
                        ZIndex = 1000,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = scope:Lerp(1, 1.1, buttonStates.Spring)
                            },
                            Gradient = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.ColorIcon) then
                                    return scope:New "UIGradient" {
                                        Color = iconGradient,
                                        Rotation = 45
                                    }
                                end
                            end)
                        }
                    }),

                    scope:Stroke({
                        Thickness = 3,
                        Transparency = 0.35,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 7,
                        Transparency = 0.6,
                        Color = Colors.Black,
                        CornerRadius = props.CornerRadius
                    }),

                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 45
                            }
                        }
                    },

                    Decal = scope:New "ImageLabel" {
                        Size = UDim2.new(1, -14, 1, -14),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = Images.SlotDecals.Menu,
                        ImageColor3 = Colors.White,
                        ImageTransparency = 0.9,
                        ZIndex = 2,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 45
                            },
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius - UDim.new(0, 6)
                            }
                        }
                    },
                    Inner = scope:New "Frame" {
                        Size = scope:Computed(function(use, scope: typeof(scope))
                            local strokeThickness = use(props.StrokeThickness) or 0
                            return UDim2.new(1, -strokeThickness * 2, 1, -strokeThickness * 2)
                        end),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.15,
                        ZIndex = 1,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius - UDim.new(0, 3)
                            }
                        }
                    },
                    Glow = scope:New "ImageLabel" {
                        Size = scope:Lerp(UDim2.fromScale(1.4, 1.4), UDim2.fromScale(1.5, 1.5), buttonStates.Spring),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = Images.SlotGlow,
                        ImageTransparency = 0.25,
                        ZIndex = -1,

                        [Children] = scope:New "UIGradient" {
                            Color = gradient,
                            Rotation = 45
                        }
                    },
                    HoverGlow = scope:Computed(function(use, scope: typeof(scope))
                        if use(buttonStates.Hovering) then
                            return {

                                scope:New "ImageLabel" {
                                    Size = UDim2.fromScale(1.4, 1.4),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundTransparency = 1,
                                    Image = Images.SlotGlow,
                                    ImageTransparency = 0,
                                    ZIndex = -100,

                                    [Children] = {
                                        scope:GradientShine({
                                            Color = props.Gradient,
                                            Rotation = 45,
                                            Speed = 0.5,
                                            Interval = 0.5
                                        })
                                    }
                                },
                                scope:New "ImageLabel" {
                                    Size = UDim2.fromScale(1.4, 1.4),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundTransparency = 1,
                                    Image = Images.SlotGlow,
                                    ImageTransparency = 0,
                                    ZIndex = -100,

                                    [Children] = {
                                        scope:GradientShine({
                                            Color = props.Gradient,
                                            Rotation = 45,
                                            Speed = 0.5,
                                            Interval = 0.5
                                        })
                                    }
                                }
                            }
                        end
                    end)
                },
                Overlay = {
                    props.Overlay,

                    Keybind = scope:Computed(function(use, scope: typeof(scope))
                        if use(inputStates.HasBinding) then
                            return scope:DarkTag({
                                Position = UDim2.fromOffset(-8, -6),
                                Text = inputStates.KeyShortName,
                                TextSize = 20,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                Gradient = gradient
                            })
                        end
                    end),
                    Labels = scope:Block({
                        Size = UDim2.fromScale(1.14, 1.14),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        ZIndex = 1000,

                        [Children] = {
                            props.Labels,

                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Fallback(
                                    props.Label,
                                    scope:Switch(props.Menu)({
                                        UnitInventory = "Units",
                                        ItemInventory = "Items",
                                        Default = props.Menu
                                    })
                                ),
                                TextSize = 22,
                                TextWrapped = true,
                                LayoutOrder = 100
                            })
                        }
                    }),
                    HoverEffects = scope:Computed(function(use, scope: typeof(scope))
                        if use(buttonStates.Hovering) then
                            return {
                                scope:HoverStroke({
                                    Hovering = buttonStates.Hovering,
                                    CornerRadius = props.CornerRadius
                                }),
                                scope:HoverSparkle({
                                    ButtonStates = buttonStates,
                                    Gradient = gradient
                                })
                            }
                        end
                    end)
                }
            }),
            scope:New "UIAspectRatioConstraint" {}
        }
    })))
end
