local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ColorEditorProcessor = require(Package.Components.Processors.Colors.ColorEditor)
local Components = {
    Button = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    ColorStates: ColorEditorProcessor.State,
    OutputColor: Fusion.Value<Color3>,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local colorStates = props.ColorStates
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local dragStates = scope:DragInput({
        GuiObject = button,
        UseStartInput = true
    })
    local dragSpring = scope:Spring(
        scope:Switch(dragStates.Dragging)({
            [false] = 0,
            [true] = 1
        }),
        45
    )

    local function onDrag()
        if not peek(dragStates.Dragging) then
            return
        end

        local dragAlpha = peek(dragStates.DragAlpha)
        local x = Utils.roundNumber(dragAlpha.X, 3)
        local y = Utils.roundNumber(dragAlpha.Y, 3)
        colorStates.Saturation:set(x)
        colorStates.Value:set(1 - y)
    end
    scope:Observer(dragStates.DragAlpha):onChange(onDrag)
    scope:Observer(dragStates.Dragging):onChange(onDrag)

    return button:set(scope:Button({
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        DisableScaling = true,
        LayoutOrder = props.LayoutOrder,
        ZIndex = scope:Switch(dragStates.Dragging)({
            [false] = 10,
            [true] = 10000
        }),

        Content = {

            Cursor = scope:New "Frame" {
                Size = scope:Spring(
                    scope:Switch(dragStates.Dragging)({
                        [true] = UDim2.fromOffset(36, 36),
                        [false] = UDim2.fromOffset(24, 24)
                    }),
                    45
                ),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local s = use(colorStates.Saturation) or 1
                    local v = use(colorStates.Value) or 1
                    return UDim2.fromScale(s, 1 - v)
                end),
                Rotation = scope:Switch(dragStates.Dragging)({
                    [true] = 90,
                    [false] = 0
                }),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = colorStates.Color,
                ZIndex = 20,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Color = scope:Lerp(Colors.DarkGray, Colors.White, dragSpring),
                        CornerRadius = UDim.new(1, 0)
                    }),
                    scope:Stroke({
                        Inset = 2,
                        Thickness = 2,
                        CornerRadius = UDim.new(1, 0),
                        ZIndex = 10
                    })
                }
            },

            Styling = {
                Saturation = scope:New "Frame" {
                    Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 8), dragSpring),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ZIndex = -10,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:New "UIGradient" {
                            Color = scope:Computed(function(use, scope: typeof(scope))
                                local hue = use(colorStates.Hue)
                                return ColorSequence.new(Colors.White, Color3.fromHSV(hue, 1, 1))
                            end)
                        },
                        Value = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                },
                                scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }
                        },
                        scope:Stroke({
                            Thickness = 4,
                            Inset = 2,
                            Color = Colors.Black,
                            CornerRadius = props.CornerRadius
                        }),
                        scope:Stroke({
                            Thickness = 2,
                            Color = scope:Lerp(
                                scope:Lerp(Colors.DarkerGray, Colors.DarkGray, buttonStates.HoverSpring),
                                Colors.DarkGray,
                                dragSpring
                            ),
                            CornerRadius = props.CornerRadius
                        })
                    }
                }
            }
        }
    }))
end
