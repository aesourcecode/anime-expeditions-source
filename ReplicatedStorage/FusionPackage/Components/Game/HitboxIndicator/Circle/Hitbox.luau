local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local DURATION = 1.5

local Components = {
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Size: Fusion.UsedAs<number>?,
    CFrame: Fusion.UsedAs<CFrame>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Anchored: Fusion.UsedAs<boolean>?,
    Parent: Fusion.UsedAs<Model>,
    [any]: any
}
local DefaultProperties: Properties = {
    Color = Colors.IndicatorBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local _rotation = scope:Value(0)
    local osClock = scope:OsClock(false)
    local intro = scope:Intro(15, 0.65)

    local gradient = scope:Fallback(
        props.Gradient,
        scope:Output(ColorSequence.new, scope:Fallback(props.Color, Colors.IndicatorBlue))
    )
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 5
    })
    local gradientRotation = scope:Computed(function(use, scope: typeof(scope))
        local osClock = use(osClock)
        return osClock * -45
    end)

    return scope:New "Part" {
        Size = scope:Computed(function(use, scope: typeof(scope))
            local size = use(props.Size) or 1
            return Vector3.new(size * 2, 1, size * 2)
        end),
        CFrame = props.CFrame,
        Transparency = 1,
        Anchored = props.Anchored,
        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        Parent = props.Parent or workspace,

        [Children] = {
            scope:New "SurfaceGui" {
                Brightness = 4,
                PixelsPerStud = 1000,
                Face = Enum.NormalId.Top,

                [Children] = {
                    scope:New "Frame" {
                        Size = scope:Lerp(UDim2.fromScale(0.3, 0.3), UDim2.fromScale(1, 1), intro),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = scope:Computed(function(use, scope: typeof(scope))
                            local osClock = use(osClock)
                            return osClock * 45
                        end),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://112410458521397",

                                [Children] = scope:New "UIGradient" {
                                    Color = scrollingGradient,
                                    Rotation = gradientRotation
                                }
                            },
                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1.07, 1.07),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://70859898805097",
                                ImageTransparency = 0.75,

                                [Children] = scope:New "UIGradient" {
                                    Color = scrollingGradient,
                                    Rotation = gradientRotation
                                }
                            },
                            scope:New "ImageLabel" {
                                Size = scope:Computed(function(use, scope: typeof(scope))
                                    local osClock = use(osClock)
                                    local alpha = (osClock % DURATION) / DURATION
                                    return UDim2.fromScale(alpha * 1.75, alpha * 1.75)
                                end),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://107138173034979",
                                ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                                    local osClock = use(osClock)
                                    local alpha = (osClock % DURATION) / DURATION
                                    return 1 - ((1 - alpha) * 0.75)
                                end),

                                [Children] = scope:New "UIGradient" {
                                    Color = scrollingGradient,
                                    Rotation = gradientRotation
                                }
                            },
                            scope:New "ImageLabel" {
                                Size = scope:Computed(function(use, scope: typeof(scope))
                                    local osClock = use(osClock)
                                    local alpha = (osClock % DURATION) / DURATION
                                    return UDim2.fromScale(0.8 + alpha * 0.5, 0.8 + alpha * 0.5)
                                end),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://70859898805097",
                                ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                                    local osClock = use(osClock)
                                    local alpha = (osClock % DURATION) / DURATION
                                    return 1 - (1 - math.abs(1 - alpha * 2)) * 0.25
                                end),

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = scrollingGradient,
                                        Rotation = gradientRotation
                                    },
                                    scope:New "ImageLabel" {
                                        Size = UDim2.fromScale(0.85, 0.85),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        BackgroundTransparency = 1,
                                        Image = "rbxassetid://73127261874255",
                                        ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                                            local osClock = use(osClock)
                                            local alpha = (osClock % DURATION) / DURATION
                                            return 1 - (1 - math.abs(1 - alpha * 2)) * 0.25
                                        end),

                                        [Children] = scope:New "UIGradient" {
                                            Color = scrollingGradient,
                                            Rotation = gradientRotation
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
end
