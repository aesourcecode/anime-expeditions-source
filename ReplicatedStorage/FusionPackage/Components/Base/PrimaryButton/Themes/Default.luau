local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ButtonBase = require(Package.Components.Base.Button)
local ButtonStates = require(Package.State.ButtonStates)
local RepeatActivation = require(Package.Components.Base.Button.RepeatActivation)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

export type Properties = ButtonBase.Properties & {
    ButtonStates: ButtonStates.State,
    RepeatStates: RepeatActivation.State,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buttonStates = props.ButtonStates
    local repeatStates = props.RepeatStates

    -- Styling
    local gradient = props.Gradient
    local buttonStyling = scope:Value()

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = gradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 4,
            CornerRadius = props.CornerRadius,
            Parent = buttonStyling
        })
    end
    table.insert(
        scope,
        scope:Observer(buttonStates.Pressing):onChange(function()
            if peek(buttonStates.Pressing) then
                Utils.debounceCall(0.25, false, shine)
            end
        end)
    )
    table.insert(
        scope,
        repeatStates.Activated:Connect(function()
            Utils.debounceCall(0.25, false, shine)
        end)
    )

    return {
        Styling = {
            props[Children],

            Fill = buttonStyling:set(scope:New "Frame" {
                Size = UDim2.new(1, -6, 1, -6),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = scope:Switch(buttonStates.Hovering)({
                    [true] = Colors.DarkGray,
                    [false] = Colors.Gray
                }),
                BackgroundTransparency = props.BackgroundTransparency,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = scope:Computed(function(use, scope: typeof(scope))
                            local cornerRadius = use(props.CornerRadius)
                            if cornerRadius.Offset ~= 0 then
                                return UDim.new(cornerRadius.Scale, cornerRadius.Offset - 3)
                            end
                            return cornerRadius
                        end)
                    },
                    scope:New "UIGradient" {
                        Color = gradient,
                        Rotation = props.GradientRotation or 90,
                        Transparency = scope:Switch(buttonStates.Hovering)({
                            [true] = NumberSequence.new(0.5, 0),
                            [false] = NumberSequence.new(1, 0)
                        })
                    }
                }
            }),
            InnerStroke = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = props.BackgroundTransparency,
                ZIndex = -100,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = gradient,
                        Rotation = props.GradientRotation or 90
                    },
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            OuterStroke = scope:New "Frame" {
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local strokeThickness = use(props.StrokeThickness) or 2
                    return UDim2.new(1, strokeThickness * 2, 1, strokeThickness * 2)
                end),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Color3.new(),
                ZIndex = -110,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = scope:Computed(function(use, scope: typeof(scope))
                            local cornerRadius = use(props.CornerRadius)
                            if cornerRadius.Offset ~= 0 then
                                local strokeThickness = use(props.StrokeThickness) or 2
                                return UDim.new(cornerRadius.Scale, cornerRadius.Offset + strokeThickness)
                            end
                            return cornerRadius
                        end)
                    }
                }
            },
            Hovering = scope:HoverStroke({
                Hovering = buttonStates.Hovering,
                CornerRadius = props.CornerRadius,
                Gradient = gradient
            }),
            Repeat = scope:Computed(function(use, scope: typeof(scope))
                local repeatStartTime = use(repeatStates.StartTime)
                if not repeatStartTime then
                    return
                end

                local gradient = scope:Switch(repeatStates.IsRepeating)({
                    Default = Colors.Gradients.SolidWhite,
                    [true] = scope:ScrollingGradient({
                        ColorSequence = Colors.Gradients.Rainbow
                    })
                })

                return scope:Stroke({
                    Thickness = 4,
                    Inset = -2,
                    Color = Colors.White,
                    CornerRadius = props.CornerRadius,
                    ZIndex = 5,

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = gradient,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.001, 1),
                                NumberSequenceKeypoint.new(1, 1)
                            }),
                            Offset = scope:Lerp(Vector2.zero, Vector2.xAxis, repeatStates.StartAlpha)
                        }
                    }
                })
            end)
        }
    }
end
