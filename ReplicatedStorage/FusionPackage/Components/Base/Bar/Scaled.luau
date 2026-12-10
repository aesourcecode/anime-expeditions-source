local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke)
}

type Properties = {
    Progress: Fusion.UsedAs<number>,
    Divisions: Fusion.UsedAs<number>,
    Color: Fusion.UsedAs<Color3 | ColorSequence>,
    BackgroundColor: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    IdleShine: Fusion.UsedAs<boolean>?,
    GradientRotation: Fusion.UsedAs<number>?,

    VisualizeDecrease: Fusion.UsedAs<boolean>?,
    UseSpring: false?,

    [any]: any
}

local OFFSET_SIZE = Vector2.new(240, 28)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)

    local oldProgress = peek(props.Progress) or 0
    local idleThread

    local divisionTable = scope:Computed(function(use, scope: typeof(scope))
        local divisions = use(props.Divisions) or 6
        return table.create(divisions, true)
    end)

    table.insert(scope, function()
        if idleThread then
            task.cancel(idleThread)
            idleThread = nil
        end
    end)

    return scope:New "Frame" {
        Size = props.Size or UDim2.new(1, 0, 1, 0),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Rotation = props.Rotation,
        BackgroundTransparency = props.BackgroundTransparency or 0.35,
        BackgroundColor3 = props.BackgroundColor or Colors.Black,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {
                AspectRatio = OFFSET_SIZE.X / OFFSET_SIZE.Y
            },
            scope:New "UICorner" {
                CornerRadius = UDim.new(1, 0)
            },

            Fill = scope:New "Frame" {
                Size = UDim2.fromScale(1 - 6 / OFFSET_SIZE.X, 1 - 6 / OFFSET_SIZE.Y),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = scope:Computed(function(use, scope: typeof(scope))
                    local color = use(props.Color)
                    if typeof(color) == "Color3" then
                        return color
                    end
                    return Colors.White
                end),
                ZIndex = -100,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIGradient" {
                        Color = scope:Computed(function(use, scope: typeof(scope))
                            local color = use(props.Color)
                            if typeof(color) == "ColorSequence" then
                                return color
                            end
                            return ColorSequence.new(Color3.new(1, 1, 1))
                        end),
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.999, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local progress = use(props.Progress) or 0
                            return Vector2.new(math.clamp(progress - 1, -1, 0), 0)
                        end)
                    }
                }
            },
            DecreaseVisual = scope:Computed(function(use, scope: typeof(scope))
                if use(props.VisualizeDecrease) then
                    local decreaseProgress = scope:Value(peek(props.Progress) or 0)
                    local oldProgress = peek(props.Progress) or 0
                    local isVisible = scope:Value(false)
                    local delayThread

                    table.insert(
                        scope,
                        scope:Observer(props.Progress):onChange(function()
                            local newProgress = peek(props.Progress) or 0
                            local change = newProgress - oldProgress

                            if change < 0 then
                                isVisible:set(true)

                                if delayThread then
                                    pcall(task.cancel, delayThread)
                                    delayThread = nil
                                end

                                delayThread = task.delay(0.25, function()
                                    decreaseProgress:set(peek(props.Progress))

                                    delayThread = task.delay(0.5, function()
                                        isVisible:set(false)
                                    end)
                                end)
                            else
                                decreaseProgress:set(newProgress)
                                isVisible:set(false)
                            end
                            oldProgress = newProgress
                        end)
                    )

                    table.insert(scope, function()
                        if delayThread then
                            pcall(task.cancel, delayThread)
                            delayThread = nil
                        end
                    end)

                    return scope:Computed(function(use, scope: typeof(scope))
                        if use(isVisible) then
                            return scope:New "Frame" {
                                Size = UDim2.fromScale(1 - 6 / OFFSET_SIZE.X, 1 - 6 / OFFSET_SIZE.Y),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundColor3 = Colors.Red,
                                ZIndex = -200,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 0),
                                            NumberSequenceKeypoint.new(0.999, 0),
                                            NumberSequenceKeypoint.new(1, 1)
                                        }),
                                        Offset = scope:Spring(
                                            scope:Computed(function(use, scope: typeof(scope))
                                                local progress = use(decreaseProgress) or 0
                                                return Vector2.new(math.clamp(progress - 1, -1, 0), 0)
                                            end),
                                            10
                                        )
                                    }
                                }
                            }
                        end
                    end)
                end
            end),
            Shadow = scope:New "Frame" {
                Size = UDim2.fromScale(1 - 6 / OFFSET_SIZE.X, 1 - 6 / OFFSET_SIZE.Y),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 0.5,
                BackgroundColor3 = Color3.new(),
                ZIndex = -50,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(1, 0)
                        }),
                        Rotation = 90
                    }
                }
            }
        }
    }
end
