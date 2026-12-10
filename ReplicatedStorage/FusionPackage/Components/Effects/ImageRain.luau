local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Visible: Fusion.UsedAs<boolean>,
    Image: Fusion.UsedAs<string>,

    Color: Fusion.UsedAs<Color3>?,
    Transparency: Fusion.UsedAs<number>?,
    Lifetime: Fusion.UsedAs<number>?,
    ParticleSize: Fusion.UsedAs<number>?,
    FallDistance: Fusion.UsedAs<number>?,
    DriftDistance: Fusion.UsedAs<number>?,
    RotationAmount: Fusion.UsedAs<number>?,

    [any]: any
}

local random = Random.new()
local clamp = math.clamp
local floor = math.floor
local max = math.max

local SPAWN_DURATION = 0.1
local DESPAWN_DURATION = 0.18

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

    local particleCount = max(floor(peek(props.Count) or 12), 0)
    local rawParticles = table.create(particleCount)
    local isVisible = if props.Visible == nil then true else props.Visible

    for index = 1, particleCount do
        rawParticles[index] = {
            Seed = random:NextInteger(1, 1_000_000),
            Phase = random:NextNumber(),
            LifetimeScale = random:NextNumber(0.8, 1.2)
        }
    end

    local clock = scope:OsClock(1 / 60)

    return scope:New "Frame" {
        BackgroundTransparency = 1,
        Visible = isVisible,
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
                    local lifetime = max((use(props.Lifetime) or 1.8) * particle.LifetimeScale, 0.05)
                    return use(clock) / lifetime + particle.Phase
                end)

                local cycle = scope:Computed(function(use, scope: typeof(scope))
                    return floor(use(elapsed))
                end)

                local progress = scope:Computed(function(use, scope: typeof(scope))
                    return use(elapsed) % 1
                end)

                local spawnData = scope:Computed(function(use, scope: typeof(scope))
                    local currentCycle = use(cycle)
                    local seed = particle.Seed + currentCycle * 31.4159
                    local rotationDirection = if hash01(seed + 83.91) < 0.5 then -1 else 1

                    return {
                        X = 0.08 + hash01(seed + 12.43) * 0.84,
                        Y = -0.02 + hash01(seed + 29.17) * 0.12,
                        SizeScale = 0.75 + hash01(seed + 41.73) * 0.5,
                        FallScale = 0.9 + hash01(seed + 57.29) * 0.2,
                        DriftDirection = hash01(seed + 68.51) * 2 - 1,
                        StartRotation = -15 + hash01(seed + 74.37) * 30,
                        RotationDirection = rotationDirection,
                        RotationScale = 0.65 + hash01(seed + 96.13) * 0.35
                    }
                end)

                local particlePosition = scope:Computed(function(use, scope: typeof(scope))
                    local isVisible = use(isVisible)
                    if not isVisible then
                        return UDim2.new()
                    end

                    local currentProgress = use(progress)
                    local data = use(spawnData)

                    local fallDistance = (use(props.FallDistance) or 1.1) * data.FallScale
                    local driftDistance = (use(props.DriftDistance) or 0.06) * data.DriftDirection
                    local fallAlpha = currentProgress * currentProgress

                    return UDim2.fromScale(data.X + driftDistance * currentProgress, data.Y + fallDistance * fallAlpha)
                end)

                local particleSize = scope:Computed(function(use, scope: typeof(scope))
                    local isVisible = use(isVisible)
                    if not isVisible then
                        return UDim2.new()
                    end

                    local currentProgress = use(progress)
                    local data = use(spawnData)
                    local baseSize = use(props.ParticleSize) or 28

                    local spawnScale = smoothstep(currentProgress / SPAWN_DURATION)
                    local despawnScale = smoothstep((1 - currentProgress) / DESPAWN_DURATION)
                    local size = max(baseSize * data.SizeScale * spawnScale * despawnScale, 0.001)

                    return UDim2.fromOffset(size, size)
                end)

                local particleTransparency = scope:Computed(function(use, scope: typeof(scope))
                    local isVisible = use(isVisible)
                    if not isVisible then
                        return 1
                    end

                    local currentProgress = use(progress)
                    local baseTransparency = clamp(use(props.Transparency) or 0, 0, 1)

                    local fadeIn = smoothstep(currentProgress / SPAWN_DURATION)
                    local fadeOut = smoothstep((1 - currentProgress) / DESPAWN_DURATION)
                    local opacity = fadeIn * fadeOut

                    return 1 - (1 - baseTransparency) * opacity
                end)

                local particleRotation = scope:Computed(function(use, scope: typeof(scope))
                    local isVisible = use(isVisible)
                    if not isVisible then
                        return 0
                    end

                    local currentProgress = use(progress)
                    local data = use(spawnData)
                    local rotationAmount = use(props.RotationAmount) or 360

                    return data.StartRotation
                        + rotationAmount * data.RotationDirection * data.RotationScale * currentProgress
                end)

                return index,
                    scope:New "ImageLabel" {
                        BackgroundTransparency = 1,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = particlePosition,
                        Size = particleSize,
                        Rotation = particleRotation,

                        Image = props.Image,
                        ImageColor3 = props.Color or Colors.White,
                        ImageTransparency = particleTransparency,
                        ScaleType = props.ScaleType or Enum.ScaleType.Fit,
                        ResampleMode = props.ResampleMode,
                        ZIndex = props.ZIndex,
                        Visible = isVisible
                    }
            end)
        }
    }
end
