local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Enabled: Fusion.UsedAs<boolean>,

    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Lifetime: Fusion.UsedAs<number>?,
    Transparency: Fusion.UsedAs<number>?,
    ParticleSize: Fusion.UsedAs<number>?,
    RiseDistance: Fusion.UsedAs<number>?,

    [any]: any
}

local APPEAR_DURATION = 0.2
local INITIAL_SCALE = 2

local random = Random.new()
local clamp = math.clamp
local floor = math.floor
local max = math.max

local function smoothstep(value: number): number
    value = clamp(value, 0, 1)
    return value * value * (3 - 2 * value)
end

local function hash01(seed: number): number
    local value = math.sin(seed * 12.9898) * 43758.5453
    return value - floor(value)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local particleCount = max(floor(peek(props.Count)), 0)
    local rawParticles = table.create(particleCount)

    for index = 1, particleCount do
        rawParticles[index] = {
            Seed = random:NextInteger(1, 1_000_000),

            WidthScale = random:NextNumber(0.35, 0.8),
            HeightScale = random:NextNumber(1, 3),

            Phase = random:NextNumber(),
            LifetimeScale = random:NextNumber(0.75, 1.3),
            RiseScale = random:NextNumber(0.7, 1.25),
            Brightness = 1
        }
    end

    local clock = scope:OsClock(1 / 60)

    local hasGradient = scope:Computed(function(use, scope: typeof(scope))
        return typeof(use(props.Gradient)) == "ColorSequence"
    end)

    local baseColor = scope:Computed(function(use, scope: typeof(scope))
        if use(hasGradient) then
            return Colors.White
        end

        return use(props.Color) or Colors.White
    end)

    return scope:New "Frame" {
        BackgroundTransparency = 1,
        Visible = props.Enabled,
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        ZIndex = props.ZIndex,
        ClipsDescendants = if props.ClipsDescendants == nil then true else props.ClipsDescendants,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(scope:Value(rawParticles), function(use, scope: typeof(scope), index: number, particle)
                local elapsed = scope:Computed(function(use, scope: typeof(scope))
                    local lifetime = max((use(props.Lifetime) or 1.2) * particle.LifetimeScale, 0.05)
                    return use(clock) / lifetime + particle.Phase
                end)

                local cycle = scope:Computed(function(use, scope: typeof(scope))
                    return floor(use(elapsed))
                end)

                local progress = scope:Computed(function(use, scope: typeof(scope))
                    return use(elapsed) % 1
                end)

                local spawnPosition = scope:Computed(function(use, scope: typeof(scope))
                    local currentCycle = use(cycle)
                    local seed = particle.Seed + currentCycle * 31.4159

                    return Vector2.new(0.04 + hash01(seed + 17.17) * 0.92, 0.25 + hash01(seed + 71.73) * 0.8)
                end)

                local particlePosition = scope:Computed(function(use, scope: typeof(scope))
                    local currentProgress = use(progress)
                    local position = use(spawnPosition)
                    local riseAlpha = smoothstep(currentProgress)
                    local riseDistance = (use(props.RiseDistance) or 0.22) * particle.RiseScale

                    return UDim2.fromScale(position.X, position.Y - riseDistance * riseAlpha)
                end)

                local particleSize = scope:Computed(function(use, scope: typeof(scope))
                    local currentProgress = use(progress)
                    local baseSize = use(props.ParticleSize) or 4

                    local appearProgress = clamp(currentProgress / APPEAR_DURATION, 0, 1)
                    local appearScale = 1 + (INITIAL_SCALE - 1) * (1 - smoothstep(appearProgress))

                    local shrinkProgress = clamp((currentProgress - APPEAR_DURATION) / (1 - APPEAR_DURATION), 0, 1)
                    local remaining = 1 - smoothstep(shrinkProgress)

                    local width = max(baseSize * particle.WidthScale * appearScale, 0.001)
                    local height = max(baseSize * particle.HeightScale * remaining * appearScale, 0.001)

                    return UDim2.fromOffset(width, height)
                end)

                local particleTransparency = scope:Computed(function(use, scope: typeof(scope))
                    local currentProgress = use(progress)
                    local baseTransparency = clamp(use(props.Transparency) or 0, 0, 1)

                    local opacity

                    if currentProgress < APPEAR_DURATION then
                        opacity = smoothstep(currentProgress / APPEAR_DURATION)
                    else
                        local fadeProgress = (currentProgress - APPEAR_DURATION) / (1 - APPEAR_DURATION)
                        opacity = 1 - smoothstep(fadeProgress)
                    end

                    return 1 - (1 - baseTransparency) * opacity
                end)

                local particleColor = scope:Computed(function(use, scope: typeof(scope))
                    local color = use(baseColor)
                    local hue, saturation, value = color:ToHSV()

                    return Color3.fromHSV(hue, saturation, clamp(value * particle.Brightness, 0, 1))
                end)

                return index,
                    scope:New "Frame" {
                        AnchorPoint = Vector2.new(0.5, 0),
                        Position = particlePosition,
                        Size = particleSize,
                        BackgroundColor3 = particleColor,
                        BackgroundTransparency = particleTransparency,
                        BorderSizePixel = 0,
                        ZIndex = props.ZIndex,

                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasGradient) then
                                    return scope:New "UIGradient" {
                                        Color = props.Gradient,
                                        Rotation = 90
                                    }
                                end
                            end)
                        }
                    }
            end)
        }
    }
end
