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

    local hueColorSequence: ColorSequence
    do
        local keypoints = {}

        for index = 1, 18 do
            local color = Color3.fromHSV((19 - index) / 19, 1, 1)
            local keypoint = ColorSequenceKeypoint.new(index / 20, color)
            table.insert(keypoints, keypoint)
        end

        table.insert(keypoints, 1, ColorSequenceKeypoint.new(0, Color3.fromHSV(1, 1, 1)))
        table.insert(keypoints, ColorSequenceKeypoint.new(1, Color3.fromHSV(0, 1, 1)))
        hueColorSequence = ColorSequence.new(keypoints)
    end

    local function onDrag()
        if not peek(dragStates.Dragging) then
            return
        end

        local dragAlpha = peek(dragStates.DragAlpha)
        local y = Utils.roundNumber(dragAlpha.Y, 3)
        colorStates.Hue:set(1 - y)
    end
    scope:Observer(dragStates.DragAlpha):onChange(onDrag)
    scope:Observer(dragStates.Dragging):onChange(onDrag)

    return button:set(scope:Button({
        Size = props.Size or UDim2.new(0, 48, 1, 0),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        DisableScaling = true,
        LayoutOrder = props.LayoutOrder,
        ZIndex = scope:Switch(dragStates.Dragging)({
            [false] = 0,
            [true] = 10000
        }),

        Content = {
            Cursor = scope:New "Frame" {
                Size = scope:Lerp(UDim2.new(1, 8, 0, 16), UDim2.new(1, 16, 0, 12), dragSpring),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local hue = use(colorStates.Hue)
                    return UDim2.fromScale(0.5, 1 - hue)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = scope:Computed(function(use, scope: typeof(scope))
                    local hue = use(colorStates.Hue)
                    return Color3.fromHSV(hue, 1, 1)
                end),
                ZIndex = 50,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 4)
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Color = scope:Lerp(Colors.DarkGray, Colors.White, dragSpring),
                        CornerRadius = UDim.new(0, 4)
                    }),
                    scope:Stroke({
                        Inset = 2,
                        Thickness = 2,
                        CornerRadius = UDim.new(0, 4),
                        ZIndex = 10
                    })
                }
            },

            Styling = {
                Hue = scope:New "Frame" {
                    Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 8), dragSpring),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    ZIndex = -10,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:New "UIGradient" {
                            Color = hueColorSequence,
                            Rotation = 90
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
