local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    Value: Fusion.UsedAs<number>?,
    Min: Fusion.UsedAs<number>,
    Max: Fusion.UsedAs<number>,
    Step: Fusion.UsedAs<number>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    PointerGradient: Fusion.UsedAs<ColorSequence>?,
    PointerContent: Fusion.Child?,
    DragUpdates: boolean?,
    Disabled: Fusion.UsedAs<boolean>?,
    OnChange: ((newValue: number) -> nil)?,
    OnDrag: ((newValue: number) -> nil)?,
    [any]: any
}
local CORNER_RADIUS = UDim.new(1, 0)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local inputValue = scope:Value(peek(props.Value) or 0)

    local dragInput = scope:DragInput({
        GuiObject = button,
        UseStartInput = true,
        DragEnabled = scope:Not(props.Disabled)
    })
    local dragSpring = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            return if use(dragInput.Dragging) or use(buttonStates.Hovering) then 1 else 0
        end),
        Constants.Spring.Speed
    )
    local range = scope:Computed(function(use, scope: typeof(scope))
        local min = use(props.Min) or 0
        local max = use(props.Max) or 1
        return max - min
    end)
    local draggingValue = scope:Computed(function(use, scope: typeof(scope))
        local range = use(range) or 0
        local min = use(props.Min) or 0
        if range == 0 then
            return min
        end

        local dragAlpha = use(dragInput.DragAlpha)
        local step = use(props.Step) or 1
        local output = math.round((min + dragAlpha.X * range) / step) * step

        if step < 1 then
            local formatted = string.format("%.3f", output)
            local output = string.gsub(formatted, "%.?0+$", "")
            return tonumber(output)
        end
        return output
    end)
    local steppedAlpha = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            local inputValue = use(inputValue)
            local range = use(range)
            local min = use(props.Min) or 0
            return math.clamp(math.abs(inputValue - min) / math.max(math.abs(range), 0.0001), 0, 1)
        end),
        40
    )
    local isRounded = scope:Computed(function(use, scope: typeof(scope))
        local step = use(props.Step) or 1
        return step >= 1
    end)

    local function updateInput()
        if not peek(dragInput.Dragging) then
            return
        end
        inputValue:set(peek(draggingValue))
    end
    table.insert(scope, scope:Observer(draggingValue):onChange(updateInput))
    table.insert(scope, scope:Observer(dragInput.Dragging):onChange(updateInput))

    if props.OnChange then
        table.insert(
            scope,
            scope:Observer(draggingValue):onChange(function()
                if not peek(props.DragUpdates) or not peek(dragInput.Dragging) then
                    return
                end
                task.defer(props.OnChange, peek(draggingValue))
            end)
        )
        table.insert(
            scope,
            scope:Observer(dragInput.Dragging):onChange(function()
                if peek(props.Disabled) or peek(dragInput.Dragging) then
                    return
                end

                props.OnChange(peek(draggingValue))
            end)
        )
    end
    if props.OnDrag then
        table.insert(
            scope,
            scope:Observer(draggingValue):onChange(function()
                if not peek(dragInput.Dragging) then
                    return
                end
                task.defer(props.OnDrag, peek(draggingValue))
            end)
        )
    end
    table.insert(
        scope,
        scope:Observer(props.Value):onChange(function()
            local newValue = peek(props.Value)
            if type(newValue) == "number" then
                inputValue:set(newValue)
            end
        end)
    )

    -- Force tooltip while dragging
    scope:Observer(dragInput.Dragging):onChange(function()
        local isDragging = peek(dragInput.Dragging)
        if isDragging then
            Dependencies.ForcedTooltipHover:set(peek(button))
        elseif peek(Dependencies.ForcedTooltipHover) == peek(button) then
            Dependencies.ForcedTooltipHover:set(nil)
        end
    end)
    table.insert(scope, function()
        if peek(Dependencies.ForcedTooltipHover) == peek(button) then
            Dependencies.ForcedTooltipHover:set(nil)
        end
    end)

    return scope:New "Frame" {
        Name = props.Name,
        Size = props.Size or UDim2.new(1, 0, 0, 24),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            InputFrame = button:set(scope:New "TextButton" {
                Size = UDim2.new(1, 0, 1, 24),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                TextTransparency = 1,
                Active = true,
                Interactable = scope:Not(props.Disabled),

                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                [Keys.Tooltip] = scope:Output(
                    Utils.formatNumber,
                    inputValue,
                    scope:Switch(isRounded)({
                        [false] = 2,
                        [true] = 0
                    })
                )
            }),

            Pointer = scope:New "Frame" {
                Size = scope:Lerp(UDim2.fromOffset(16, 36), UDim2.fromOffset(18, 48), dragSpring),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local steppedAlpha = use(steppedAlpha) or 0
                    return UDim2.new(steppedAlpha, 0, 0.5, 0)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = scope:Lerp(Colors.LightGray, Colors.White, dragSpring),
                ZIndex = 10,

                [Children] = {
                    props.PointerContent,
                    scope:New "UIGradient" {
                        Color = props.PointerGradient or Colors.Gradients.White,
                        Rotation = 90
                    },
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 4)
                    },
                    scope:Stroke({
                        Thickness = 2,
                        CornerRadius = UDim.new(0, 4)
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Transparency = 0.5,
                        CornerRadius = UDim.new(0, 4)
                    })
                }
            },

            Styling = {
                Bar = scope:New "Frame" {
                    Size = scope:Lerp(UDim2.new(1, 0, 1, -8), UDim2.new(1, 8, 1, -4), buttonStates.Spring),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Colors.LightGray,
                    ZIndex = -10,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS
                        },
                        scope:New "UIGradient" {
                            Color = Colors.Gradients.DarkGrey,
                            Rotation = 90
                        },
                        Fill = scope:New "Frame" {
                            Size = scope:Computed(function(use, scope: typeof(scope))
                                local steppedAlpha = use(steppedAlpha) or 0
                                return UDim2.new(steppedAlpha, -2, 1, -2)
                            end),
                            Position = UDim2.fromOffset(1, 1),
                            BackgroundColor3 = scope:Lerp(Colors.Gray, Colors.White, dragSpring),
                            BackgroundTransparency = scope:Lerp(0.5, 0, dragSpring),
                            Active = true,
                            ZIndex = -10,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS
                                },
                                scope:Computed(function(use, scope: typeof(scope))
                                    if use(dragInput.Dragging) or use(buttonStates.Hovering) then
                                        return scope:New "UIGradient" {
                                            Color = scope:ScrollingGradient({
                                                ColorSequence = props.Gradient,
                                                Keypoints = 3
                                            })
                                        }
                                    end
                                end)
                            }
                        },
                        scope:Stroke({
                            Thickness = 3,
                            Inset = 3,
                            Transparency = 0,
                            CornerRadius = CORNER_RADIUS
                        }),
                        scope:Stroke({
                            Thickness = 2,
                            Inset = 5,
                            Transparency = 0.9, -- scope:Lerp(0.9, 0, dragSpring),
                            Color = Colors.White,
                            CornerRadius = CORNER_RADIUS
                        }),
                        Hovering = scope:Computed(function(use, scope: typeof(scope))
                            if use(buttonStates.Hovering) or use(dragInput.Dragging) then
                                return scope:Stroke({
                                    Thickness = 2,
                                    Inset = 0,
                                    Color = Colors.White,
                                    Transparency = 0.25,
                                    CornerRadius = CORNER_RADIUS
                                })
                            end
                        end)
                    }
                }
            }
        }
    }
end
