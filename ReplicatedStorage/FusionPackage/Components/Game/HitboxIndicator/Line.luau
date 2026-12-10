local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Size: Fusion.UsedAs<number>?,
    Range: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Parent: Fusion.UsedAs<Model>,
    Target: Fusion.UsedAs<Model?>,
    TargetPosition: Fusion.UsedAs<Vector3>?,
    UseFallback: boolean?,

    [any]: any
}

local DURATION = 1.5
local THICKNESS = 400
local END_THICKNESS = THICKNESS * 2.5

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _rotation = scope:Value(0)
    local osClock = scope:OsClock(false)
    local intro = scope:Intro(15, 0.65)
    local isActive = true

    local gradient = scope:Fallback(
        props.Gradient,
        scope:Output(ColorSequence.new, scope:Fallback(props.Color, Colors.IndicatorBlue))
    )
    local _color = scope:KeyOf(gradient, "Keypoints", 1, "Value")
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 5
    })
    local plainScrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 2
    })

    local line = scope:New "Part" {
        Size = scope:Computed(function(use, scope: typeof(scope))
            local range = use(props.Range) or 1
            local size = use(props.Size) or 1
            return Vector3.new(size, 1, range)
        end),
        Transparency = 1,

        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        Parent = workspace,

        [Children] = {
            scope:New "SurfaceGui" {
                Brightness = 4,
                PixelsPerStud = 1000,
                Face = Enum.NormalId.Top,

                [Children] = {
                    scope:New "Frame" {
                        Size = scope:Lerp(UDim2.fromScale(0.9, 0.3), UDim2.fromScale(1, 1), intro),
                        Position = UDim2.fromScale(0, 0.5),
                        AnchorPoint = Vector2.new(0, 0.5),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "Frame" {
                                Size = UDim2.new(1, -THICKNESS * 2, 1, -THICKNESS * 2),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = scope:Lerp(1, 0.8, intro),

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = scrollingGradient,
                                        Transparency = NumberSequence.new(0, 0.75)
                                    }
                                }
                            },
                            scope:New "Frame" {
                                Size = UDim2.new(1, -THICKNESS * 2, 1, -THICKNESS * 2),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = scope:Lerp(1, 0.7, intro),

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.2, 1),
                                            NumberSequenceKeypoint.new(0.5, 0),
                                            NumberSequenceKeypoint.new(0.8, 1),
                                            NumberSequenceKeypoint.new(1, 1)
                                        }),
                                        Offset = scope:Computed(function(use, scope: typeof(scope))
                                            local osClock = use(osClock)
                                            local alpha = (osClock % DURATION) / DURATION
                                            return Vector2.new(-1 + (alpha * 2), 0)
                                        end)
                                    }
                                }
                            },
                            scope:New "UIStroke" {
                                Thickness = THICKNESS,
                                Color = Colors.White,
                                Transparency = scope:Lerp(1, 0, intro),
                                LineJoinMode = Enum.LineJoinMode.Miter,

                                [Children] = scope:New "UIGradient" {
                                    Color = scrollingGradient
                                }
                            },
                            scope:New "Frame" {
                                Size = UDim2.new(0, END_THICKNESS, 1),
                                Position = UDim2.fromScale(1, 0),
                                AnchorPoint = Vector2.xAxis,
                                Transparency = scope:Lerp(1, 0, intro),

                                [Children] = scope:New "UIGradient" {
                                    Color = plainScrollingGradient
                                }
                            },
                            scope:New "Frame" {
                                Size = UDim2.new(0, THICKNESS, 1),
                                Position = UDim2.new(1, -END_THICKNESS, 0),
                                AnchorPoint = Vector2.xAxis,
                                BackgroundTransparency = scope:Lerp(1, 0.9, intro),

                                [Children] = scope:New "UIGradient" {
                                    Color = plainScrollingGradient
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    table.insert(scope, function()
        isActive = false
    end)
    table.insert(
        scope,
        RunService.RenderStepped:Connect(function(dt: number)
            if not isActive then
                return
            end
            local parent = peek(props.Parent)
            local targetPosition = peek(props.TargetPosition)
            if typeof(parent) ~= "Instance" or not parent:IsA("Model") then
                return
            end
            if not targetPosition then
                return
            end

            local range = peek(props.Range) or 1
            local parentCFrame = parent:GetPivot()
            local parentPosition = parentCFrame.Position
            local extSize = parent:GetAttribute("BoundingBoxSize") or parent:GetExtentsSize()

            local origin = Vector3.new(parentPosition.X, parentPosition.Y - (extSize.Y / 2), parentPosition.Z)
            local target = Vector3.new(targetPosition.X, parentPosition.Y - (extSize.Y / 2), targetPosition.Z)
            local startOffset = 0

            local direction = target - origin
            local unit = direction.Unit
            local start = origin + unit * startOffset
            local mid = start + unit * (range * 0.5)
            line.CFrame = CFrame.lookAt(mid, mid + unit, Vector3.yAxis)
        end)
    )

    return
end
