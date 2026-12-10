local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local xtypeof = require("@packages/Fusion").xtypeof
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke)
}

export type Properties = {
    Progress: Fusion.UsedAs<number>,
    Divisions: Fusion.UsedAs<number>?,
    -- Gradient wins over Color; one of the two should be set.
    Color: Fusion.UsedAs<Color3 | ColorSequence>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    BackgroundColor: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    FillTransparency: Fusion.UsedAs<number>?,
    StrokeColor: Fusion.UsedAs<Color3>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    IdleShine: Fusion.UsedAs<boolean>?,
    GradientRotation: Fusion.UsedAs<number>?,

    Orientation: ("Horizontal" | "Vertical")?,
    ReverseFill: Fusion.UsedAs<boolean>?,
    VisualizeDecrease: Fusion.UsedAs<boolean>?,
    UseSpring: false?,
    ShineOnProgress: boolean?,
    BounceOnProgress: boolean?,

    [any]: any
}

return function(outerScope: Fusion.Scope, props: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)

    local gradients = scope:Value({})
    local uiScale = scope:Spring(scope:Value(1), 10)
    local rotation = scope:Spring(scope:Value(0), 20)

    local oldProgress = peek(props.Progress) or 0
    local shineEffectCD = false
    local idleThread

    local isVertical = scope:Computed(function(use, scope: typeof(scope))
        return use(props.Orientation) == "Vertical"
    end)
    local fillPosition = scope:Computed(function(use, scope: typeof(scope))
        local progress = use(props.Progress) or 0
        local isVertical = use(isVertical)

        if isVertical then
            return UDim2.fromScale(0, math.clamp(1 - progress, 0, 1))
        else
            return UDim2.fromScale(math.clamp(progress - 1, -1, 0), 0)
        end
    end)
    if props.UseSpring ~= false then
        fillPosition = scope:Spring(fillPosition, 20)
    end

    local defaultGradientRotation = scope:Computed(function(use, scope: typeof(scope))
        return if use(isVertical) then 90 else 0
    end)
    local hasDivisions = scope:Computed(function(use, scope: typeof(scope))
        local divisions = use(props.Divisions) or 6
        return divisions > 0
    end)
    local gradient = scope:Fallback(
        props.Gradient,
        scope:Computed(function(use, scope: typeof(scope))
            local color = use(props.Color)
            if typeof(color) == "Color3" then
                return ColorSequence.new(color)
            elseif typeof(color) == "ColorSequence" then
                return color
            end
            return Colors.Gradients.SolidWhite
        end)
    )

    if props.ShineOnProgress ~= false or props.IdleShine ~= false then
        local function createShineEffect()
            local scope = innerScope(scope)
            local currentGradients = peek(gradients)
            local _progress = peek(props.Progress)

            local goal = scope:Value(0)
            local alpha = scope:Tween(goal, TweenInfo.new(2, Enum.EasingStyle.Cubic))
            goal:set(1)

            local gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(0.5, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local alpha = use(alpha)
                            local isVertical = use(isVertical)

                            if isVertical then
                                return Vector2.new(0, alpha * -4 + 0.75)
                            else
                                return Vector2.new(alpha * 2 - 1, 0)
                            end
                        end),
                        Rotation = scope:Computed(function(use, scope: typeof(scope))
                            return if use(isVertical) then -90 else 0
                        end)
                    }
                }
            }

            table.insert(currentGradients, gradient)
            gradients:set(currentGradients)

            table.insert(
                scope,
                task.delay(8, function()
                    scope:doCleanup()
                    table.remove(currentGradients, 1)
                    gradients:set(currentGradients)
                end)
            )
        end

        if props.IdleShine ~= false then
            table.insert(
                scope,
                task.defer(function()
                    while true do
                        createShineEffect()
                        task.wait(2)
                    end
                end)
            )
        end

        if props.ShineOnProgress ~= false and xtypeof(props.Progress) == "State" then
            table.insert(
                scope,
                scope:Observer(props.Progress):onChange(function()
                    local newProgress = peek(props.Progress) or 0
                    if newProgress > oldProgress and not shineEffectCD then
                        createShineEffect()
                        shineEffectCD = true

                        task.delay(0.5, function()
                            shineEffectCD = false
                        end)
                    end
                    oldProgress = newProgress
                end)
            )
        end
    end

    table.insert(scope, function()
        if idleThread then
            task.cancel(idleThread)
            idleThread = nil
        end
    end)

    if props.BounceOnProgress and xtypeof(props.Progress) == "State" then
        table.insert(
            scope,
            scope:Observer(props.Progress):onChange(function()
                uiScale:setPosition(1)
                uiScale:addVelocity(2)
            end)
        )
    end

    return scope:New "Frame" {
        Size = props.Size or UDim2.new(1, 0, 0, 24),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Rotation = props.Rotation,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            props[Children],

            scope:New "Frame" {
                Size = UDim2.new(1, 4, 1, 4),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = scope:Computed(function(use)
                    local rotation = use(rotation) or 0
                    local isReverseFill = use(props.ReverseFill)
                    if isReverseFill then
                        rotation += 180
                    end
                    return rotation
                end),
                BackgroundTransparency = props.BackgroundTransparency or 0.15,
                BackgroundColor3 = props.StrokeColor or Colors.Black,
                ZIndex = -1000,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = uiScale
                    },
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    Divisions = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasDivisions) then
                            local divisionTable = scope:Computed(function(use, scope: typeof(scope))
                                local divisions = use(props.Divisions) or 6
                                return table.create(math.max(divisions, 1), true)
                            end)

                            return scope:New "Folder" {
                                [Children] = {
                                    scope:New "UIListLayout" {
                                        FillDirection = scope:Computed(function(use, scope: typeof(scope))
                                            if use(isVertical) then
                                                return Enum.FillDirection.Vertical
                                            end
                                            return Enum.FillDirection.Horizontal
                                        end),
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        HorizontalFlex = Enum.UIFlexAlignment.SpaceEvenly,
                                        VerticalFlex = Enum.UIFlexAlignment.SpaceEvenly
                                    },
                                    scope:ForPairs(divisionTable, function(use, scope: typeof(scope), index: number)
                                        return index,
                                            scope:New "Frame" {
                                                Size = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(isVertical) then
                                                        return UDim2.new(1, 0, 0, 2)
                                                    end
                                                    return UDim2.new(0, 2, 1, 0)
                                                end),
                                                BackgroundColor3 = props.StrokeColor or Colors.Black,
                                                BackgroundTransparency = 0.15,
                                                ZIndex = 5
                                            }
                                    end)
                                }
                            }
                        end
                        return nil
                    end),
                    Background = scope:New "Frame" {
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = props.BackgroundColor or Colors.Black,
                        ZIndex = -200,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            }
                        }
                    },
                    Shadow = scope:New "Frame" {
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.5,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -110,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            }
                        }
                    },
                    InnerShadow = scope:New "Frame" {
                        Size = UDim2.new(1, -8, 1, -8),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.85,
                        BackgroundColor3 = Colors.Black,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            }
                        }
                    },
                    Fill = scope:New "CanvasGroup" {
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        ZIndex = -100,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            },
                            Fill = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                Position = fillPosition,
                                BackgroundTransparency = props.FillTransparency,
                                ZIndex = -100,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Rotation = props.GradientRotation or defaultGradientRotation
                                    },
                                    gradients
                                }
                            },
                            DecreaseVisual = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.VisualizeDecrease) then
                                    local decreaseProgress = scope:Value(peek(props.Progress) or 0)
                                    local oldProgress = peek(props.Progress) or 0
                                    local delayThread

                                    table.insert(
                                        scope,
                                        scope:Observer(props.Progress):onChange(function()
                                            local newProgress = peek(props.Progress) or 0
                                            local change = newProgress - oldProgress

                                            if change < 0 then
                                                uiScale:addVelocity(-2)
                                                rotation:addVelocity((1 - math.random(0, 1) * 2) * 90)

                                                if delayThread then
                                                    pcall(task.cancel, delayThread)
                                                    delayThread = nil
                                                end

                                                delayThread = task.delay(0.25, function()
                                                    decreaseProgress:set(peek(props.Progress))
                                                    delayThread = nil
                                                end)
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

                                    return scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        Position = scope:Spring(
                                            scope:Computed(function(use, scope: typeof(scope))
                                                local progress = use(decreaseProgress) or 0
                                                return UDim2.fromScale(math.clamp(progress - 1, -1, 0), 0)
                                            end),
                                            10
                                        ),
                                        BackgroundTransparency = 0,
                                        BackgroundColor3 = Colors.Red,
                                        ZIndex = -200
                                    }
                                end
                                return nil
                            end)
                        }
                    }
                }
            }
        }
    }
end
