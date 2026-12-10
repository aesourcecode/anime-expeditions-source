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
    ParticleSize: Fusion.UsedAs<number>?,
    RotationSpeed: Fusion.UsedAs<number>?,

    [any]: any
}

local random = Random.new()

local function generateSpreadPositions(count: number): { { X: number, Y: number } }
    local positions = table.create(count)

    local minDistance = math.min(0.18, 0.9 / math.sqrt(count))
    local minDistanceSq = minDistance * minDistance
    local maxAttemptsPerParticle = 24

    for index = 1, count do
        local x = random:NextNumber()
        local y = random:NextNumber()
        local placed = false

        for _ = 1, maxAttemptsPerParticle do
            local valid = true

            for otherIndex = 1, index - 1 do
                local other = positions[otherIndex]
                local dx = x - other.X
                local dy = y - other.Y

                if dx * dx + dy * dy < minDistanceSq then
                    valid = false
                    break
                end
            end

            if valid then
                placed = true
                break
            end

            x = random:NextNumber()
            y = random:NextNumber()
        end

        if not placed then
            local bestX = x
            local bestY = y
            local bestNearestSq = -1

            for _ = 1, 10 do
                local candidateX = random:NextNumber()
                local candidateY = random:NextNumber()
                local nearestSq = math.huge

                for otherIndex = 1, index - 1 do
                    local other = positions[otherIndex]
                    local dx = candidateX - other.X
                    local dy = candidateY - other.Y
                    local distSq = dx * dx + dy * dy

                    if distSq < nearestSq then
                        nearestSq = distSq
                    end
                end

                if nearestSq > bestNearestSq then
                    bestNearestSq = nearestSq
                    bestX = candidateX
                    bestY = candidateY
                end
            end

            x = bestX
            y = bestY
        end

        positions[index] = {
            X = x,
            Y = y
        }
    end

    return positions
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local particleCount = peek(props.Count) or 8
    local positions = generateSpreadPositions(particleCount)
    local rawParticles = table.create(particleCount)

    for index = 1, particleCount do
        local position = positions[index]

        rawParticles[index] = {
            X = position.X,
            Y = position.Y,
            Phase = random:NextNumber(),
            Scale = random:NextNumber(0.65, 1),
            RotationOffset = random:NextNumber(0, 360)
        }
    end

    local clock = scope:OsClock(1 / 30)
    local hasGradient = scope:Computed(function(use, scope: typeof(scope))
        return typeof(use(props.Gradient)) == "ColorSequence"
    end)

    local particleColor = scope:Computed(function(use, scope: typeof(scope))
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
        ClipsDescendants = props.ClipsDescendants,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(scope:Value(rawParticles), function(use, scope: typeof(scope), index: number, particle)
                local pulseAlpha = scope:Computed(function(use, scope: typeof(scope))
                    local lifetime = math.max(use(props.Lifetime) or 2, 0.05)
                    local progress = ((use(clock) / lifetime) + particle.Phase) % 1
                    return math.sin(progress * math.pi)
                end)

                local particleSize = scope:Computed(function(use, scope: typeof(scope))
                    local baseSize = use(props.ParticleSize) or 16
                    local alpha = use(pulseAlpha)
                    local scale = math.clamp(alpha, 0, 1) * particle.Scale
                    local finalSize = math.max(baseSize * scale, 0.001)
                    return UDim2.fromOffset(finalSize, finalSize)
                end)

                local particleRotation = scope:Computed(function(use, scope: typeof(scope))
                    local rotationSpeed = use(props.RotationSpeed) or 0
                    if rotationSpeed ~= 0 then
                        return particle.RotationOffset + use(clock) * rotationSpeed
                    end
                    return particle.RotationOffset
                end)

                return index,
                    scope:New "ImageLabel" {
                        BackgroundTransparency = 1,
                        Image = "rbxassetid://10088313398",
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.fromScale(particle.X, particle.Y),
                        Size = particleSize,
                        Rotation = particleRotation,
                        ImageColor3 = particleColor,
                        ZIndex = props.ZIndex,

                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasGradient) then
                                    return scope:New "UIGradient" {
                                        Color = props.Gradient
                                    }
                                end
                            end)
                        }
                    }
            end)
        }
    }
end
