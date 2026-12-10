local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

type Properties = ButtonBase.Properties & {
    Difficulty: Fusion.UsedAs<string>,
    Selected: Fusion.UsedAs<boolean>,
    Outlined: Fusion.UsedAs<boolean>,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(80, 80),
    DisableScaling = true,
    CornerRadius = UDim.new(0, 10)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States

    -- Styling
    local button = scope:Value()
    local styling = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local gradient = scope:KeyOf(Colors.Gradients, props.Difficulty)
    local selectionGradient = scope:Switch(props.Selected)({
        Default = gradient,
        [true] = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)
    })

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = gradient,
            Lifetime = 1,
            Rotation = -90,
            Parent = styling,
            CornerRadius = props.CornerRadius,
            ZIndex = 100
        })
    end
    table.insert(
        scope,
        scope:Observer(buttonStates.Pressing):onChange(function()
            if peek(buttonStates.Pressing) then
                shine()
            end
        end)
    )

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Content = styling:set(scope:New "Frame" {
            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = 0.25,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                },
                Selected = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Selected) then
                        return {
                            BackgroundGradient = scope:New "Frame" {
                                Size = UDim2.new(1, -6, 1, -6),
                                Position = UDim2.fromOffset(3, 3),
                                BackgroundTransparency = 0.5,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius - UDim.new(0, 3)
                                    },
                                    scope:GradientShine({
                                        Color = gradient,
                                        Speed = 0.5,
                                        Interval = 1,
                                        Rotation = -90
                                    })
                                }
                            }
                        }
                    end
                end),
                scope:HoverStroke({
                    Inset = 0,
                    Transparency = 0.25,
                    Hovering = buttonStates.Hovering,
                    CornerRadius = props.CornerRadius
                }),
                Outlined = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Selected) then
                        return scope:Stroke({
                            Thickness = 2,
                            Color = Colors.White,
                            Transparency = 0.25,
                            CornerRadius = props.CornerRadius
                        })
                    end
                end),

                Icon = scope:New "ImageLabel" {
                    Size = scope:Lerp(UDim2.fromOffset(56, 56), UDim2.fromOffset(64, 64), buttonStates.Spring),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Image = scope:Fallback(scope:KeyOf(Images.DifficultyIcons, props.Difficulty), ""),
                    ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                        return if use(props.Selected) then 0 else 0.5
                    end),
                    ZIndex = 5,

                    [Children] = scope:New "UIGradient" {
                        Color = selectionGradient,
                        Rotation = 90
                    }
                },
                Label = scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Position = UDim2.fromScale(0.5, 1),
                    AnchorPoint = Vector2.new(0.5, 0.8),
                    Text = props.Difficulty,
                    TextSize = 18,
                    TextGradient = selectionGradient,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    ZIndex = 10
                }),

                BackgroundGradient = scope:New "Frame" {
                    Size = UDim2.new(1, -18, 1, -18),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = scope:Spring(
                        scope:Computed(function(use, scope: typeof(scope))
                            return if use(props.Selected) then 0.5 else 0.75
                        end),
                        15
                    ),

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new(1, 0),
                            Rotation = 90
                        },
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius - UDim.new(0, 6)
                        }
                    }
                },
                InnerStroke = scope:Stroke({
                    Inset = 6,
                    Thickness = 3,
                    Color = Colors.White,
                    Transparency = 0.5,
                    CornerRadius = props.CornerRadius,

                    [Children] = scope:New "UIGradient" {
                        Color = gradient,
                        Rotation = -90
                    }
                })
            }
        })
    })))
end
