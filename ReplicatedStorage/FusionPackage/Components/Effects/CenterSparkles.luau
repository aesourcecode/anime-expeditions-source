local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Enabled: Fusion.UsedAs<boolean>,

    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Transparency: Fusion.UsedAs<number>?,

    MinDistance: number?,
    MaxDistance: number?,
    MinSpeed: number?,
    MaxSpeed: number?,
    MinSize: number?,
    MaxSize: number?,
    Spin: number?,
    Lifetime: number?,

    Image: string?,
    GlowImage: string?,

    Parent: Instance?,
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ZIndex: Fusion.UsedAs<number>?,
    ClipsDescendants: boolean?,

    [any]: any
}

local random = Random.new()

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local enabled = props.Enabled
    local count = props.Count

    local color = props.Color
    local gradient = props.Gradient
    local transparency = props.Transparency or 0

    local lifetime = props.Lifetime or 0.55

    local minDist = props.MinDistance or 0.18
    local maxDist = props.MaxDistance or 0.55
    local minSpeed = props.MinSpeed or 0.6
    local maxSpeed = props.MaxSpeed or 1

    local minSize = props.MinSize or 12
    local maxSize = props.MaxSize or 52

    local spin = props.Spin or 220

    local image = props.Image or Images.Icons_26px.Sparkle
    local glowImage = props.GlowImage or Images.SoftGlow

    local osClock = scope:OsClock(1 / 60)

    local rawParticleSet = table.create(peek(count), true)
    do
        for index in rawParticleSet do
            local angle = random:NextNumber(0, math.pi * 2)
            local dist = random:NextNumber(minDist, maxDist)

            rawParticleSet[index] = {
                Angle = angle,
                Distance = dist,
                Speed = random:NextNumber(minSpeed, maxSpeed),
                Size = random:NextInteger(minSize, maxSize),
                Spin = random:NextNumber(-spin, spin),
                Delta = (index - 1) / math.max(1, peek(count)) + (math.noise(0.01 * index) - 0.5) / 25
            }
        end
    end

    local hasGradient = scope:Computed(function(use, scope: typeof(scope))
        return typeof(use(gradient)) == "ColorSequence"
    end)

    local dotColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local c: Color3 = use(color)
            local h, s, v = c:ToHSV()
            return Color3.fromHSV(h, math.max(s - 0.2, 0), math.min(v + 0.2, 1))
        end
        return Colors.White
    end)

    local glowColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local c: Color3 = use(color)
            local h, s, v = c:ToHSV()
            return Color3.fromHSV(h, math.min(s + 0.6, 1), math.min(v + 0.25, 1))
        end
        return Colors.White
    end)

    local component = scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = enabled,
        ZIndex = props.ZIndex,
        ClipsDescendants = props.ClipsDescendants,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(scope:Value(rawParticleSet), function(use, scope: typeof(scope), index: number, p)
                local progress = scope:Computed(function(use, scope: typeof(scope))
                    local t = use(osClock)
                    return ((t / lifetime) * p.Speed + p.Delta) % 1
                end)

                local position = scope:Computed(function(use, scope: typeof(scope))
                    local k = use(progress)
                    local r = p.Distance * k
                    return UDim2.fromScale(0.5 + math.cos(p.Angle) * r, 0.5 + math.sin(p.Angle) * r)
                end)

                local imageTransparency = scope:Computed(function(use, scope: typeof(scope))
                    local k = use(progress)
                    local base = use(transparency)
                    local alpha = math.sin(k * math.pi)
                    return 1 - alpha * (1 - base)
                end)

                local rotation = scope:Computed(function(use, scope: typeof(scope))
                    local t = use(osClock)
                    local k = use(progress)
                    return (p.Spin * (t / lifetime) * 0.25 + k * 90) % 360
                end)

                local size = scope:Computed(function(use, scope: typeof(scope))
                    local k = use(progress)
                    local bloom = 1 + (math.sin(k * math.pi) * 0.35)
                    return UDim2.fromOffset(p.Size * bloom, p.Size * bloom)
                end)

                return index,
                    scope:New "ImageLabel" {
                        Size = size,
                        Position = position,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = image,
                        ImageColor3 = dotColor,
                        ImageTransparency = imageTransparency,
                        Rotation = rotation,
                        ZIndex = (props.ZIndex :: any) or 2,

                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasGradient) then
                                    return scope:New "UIGradient" {
                                        Color = gradient
                                    }
                                end
                            end),

                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(3.5, 3.5),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = glowImage,
                                ImageColor3 = glowColor,
                                ImageTransparency = scope:Lerp(0.5, 1, imageTransparency),
                                Rotation = rotation,
                                ZIndex = ((props.ZIndex :: any) or 2) - 1,

                                [Children] = {
                                    scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasGradient) then
                                            return scope:New "UIGradient" {
                                                Color = gradient
                                            }
                                        end
                                    end)
                                }
                            }
                        }
                    }
            end)
        }
    }

    return component
end
