local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local _DURATION = 1.5
local PPS = 1000
local THICKNESS = 400
local END_THICKNESS = THICKNESS * 2.5

local HALF_TRANSPARENCY = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(0.5, 0),
    NumberSequenceKeypoint.new(0.501, 1),
    NumberSequenceKeypoint.new(1, 1)
})

local Components = {
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Range: Fusion.UsedAs<number>?,
    Size: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Parent: Fusion.UsedAs<Model>,
    Target: Fusion.UsedAs<Model?>,
    TargetPosition: Fusion.UsedAs<Vector3>?,
    UseFallback: boolean?,
    [any]: any
}
local DefaultProperties: Properties = {
    Color = Colors.IndicatorBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local rotation = scope:Value(0)
    local _osClock = scope:OsClock(false)
    local intro = scope:Intro(20)

    local smallIntro = scope:Lerp(0.8, 1, intro)
    local range = scope:Lerp(0, props.Range, smallIntro)
    local size = scope:Lerp(0, props.Size, smallIntro)
    local isActive = true

    local gradient = scope:Fallback(
        props.Gradient,
        scope:Output(ColorSequence.new, scope:Fallback(props.Color, Colors.IndicatorBlue))
    )
    local color = scope:KeyOf(gradient, "Keypoints", 1, "Value")
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 5
    })

    local cone = scope:New "Part" {
        Size = scope:Computed(function(use, scope: typeof(scope))
            local range = use(range) or 1
            return Vector3.new(range * 2, 1, range * 2)
        end),
        Transparency = 1,

        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        Parent = workspace,

        [Children] = {
            scope:New "SurfaceGui" {
                Brightness = 4,
                PixelsPerStud = PPS,
                Face = Enum.NormalId.Top,

                [Children] = {
                    scope:ForPairs({ 1, 2 }, function(use, scope: typeof(scope), index: number)
                        local visibleGoal = (index - 1) * 0.5 * 360
                        local isVisible = scope:IsGreaterThan(size, visibleGoal)

                        local rotation = scope:Computed(function(use, scope: typeof(scope))
                            local size = use(size) or 1
                            local progress = size / 360
                            local min = (index - 1) * 180
                            local max = index * 180
                            return math.clamp(progress * 360, min, max)
                        end)

                        return index,
                            scope:Frame({
                                Size = UDim2.fromScale(0.5, 1),
                                Position = UDim2.fromScale(2 - index, 0),
                                AnchorPoint = Vector2.new(2 - index, 0),
                                BackgroundTransparency = 1,
                                ClipsDescendants = true,
                                ZIndex = -10,

                                [Children] = scope:Computed(function(use, scope: typeof(scope))
                                    if use(isVisible) then
                                        return scope:Frame({
                                            Size = UDim2.fromScale(2, 1),
                                            Position = UDim2.fromScale(2 - index, 0),
                                            AnchorPoint = Vector2.new(2 - index, 0),
                                            BackgroundTransparency = scope:Lerp(1, 0.95, intro),
                                            BackgroundColor3 = color,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(1, 0)
                                                },
                                                scope:New "UIGradient" {
                                                    Transparency = HALF_TRANSPARENCY,
                                                    Rotation = rotation
                                                },
                                                scope:Stroke({
                                                    Thickness = THICKNESS,
                                                    Inset = THICKNESS,
                                                    Color = color,
                                                    CornerRadius = UDim.new(1, 0),

                                                    [Children] = scope:New "UIGradient" {
                                                        Transparency = HALF_TRANSPARENCY,
                                                        Rotation = rotation
                                                    }
                                                }),
                                                scope:Stroke({
                                                    Thickness = THICKNESS / 2,
                                                    Inset = THICKNESS * 1.5,
                                                    Color = color,
                                                    Transparency = 0.9,
                                                    CornerRadius = UDim.new(1, 0),

                                                    [Children] = scope:New "UIGradient" {
                                                        Transparency = HALF_TRANSPARENCY,
                                                        Rotation = rotation
                                                    }
                                                })
                                            }
                                        })
                                    end
                                end)
                            })
                    end),
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Rotation = scope:Computed(function(use, scope: typeof(scope))
                            local angle = use(size) or 90
                            return -90
                        end),

                        [Children] = {
                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(0.5, 0.5),
                                Position = UDim2.fromScale(1, 1),
                                AnchorPoint = Vector2.new(1, 1),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://74304288656671",
                                Rotation = 90,

                                [Children] = scope:New "UIGradient" {
                                    Color = scrollingGradient,
                                    Transparency = NumberSequence.new(0, 1),
                                    Rotation = 90
                                }
                            }
                        }
                    },
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Rotation = scope:Computed(function(use, scope: typeof(scope))
                            local angle = use(size) or 90
                            return -90 + angle
                        end),

                        [Children] = {
                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(0.5, 0.5),
                                Position = UDim2.fromScale(1, 0),
                                AnchorPoint = Vector2.new(1, 0),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://74304288656671",
                                ImageRectSize = Vector2.new(-1024, 1024),
                                ImageRectOffset = Vector2.new(1024, 0),
                                Rotation = 90,

                                [Children] = scope:New "UIGradient" {
                                    Color = scrollingGradient,
                                    Transparency = NumberSequence.new(0, 1),
                                    Rotation = 90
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

            local range = peek(range) or 1
            local size = peek(size) or 1
            local parentCFrame = parent:GetPivot()
            local parentPosition = parentCFrame.Position
            local extSize = parent:GetAttribute("BoundingBoxSize") or parent:GetExtentsSize()

            local origin = Vector3.new(parentPosition.X, parentPosition.Y - (extSize.Y / 2), parentPosition.Z)
            local target = Vector3.new(targetPosition.X, parentPosition.Y - (extSize.Y / 2), targetPosition.Z)
            local startOffset = 0

            local direction = target - origin
            local unit = direction.Unit
            local start = origin + unit * startOffset
            local mid = start + unit

            local rotation

            -- // 120 = -30, 60 = -60, 0 = -90
            cone.CFrame = CFrame.lookAt(mid, mid + unit, Vector3.yAxis)
                * CFrame.fromOrientation(0, math.rad(-90 + size / 2), 0)
        end)
    )

    return
end
