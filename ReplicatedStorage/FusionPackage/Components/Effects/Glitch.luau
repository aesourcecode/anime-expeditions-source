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

    [any]: any
}

local random = Random.new()
local floor = math.floor
local max = math.max
local clamp = math.clamp

local function generateSpreadPositions(count: number): { { X: number, Y: number } }
    local positions = table.create(count)

    local minDistance = math.max(0.14, 0.7 / math.sqrt(math.max(count, 1)))
    local minDistanceSq = minDistance * minDistance

    for index = 1, count do
        local bestX = random:NextNumber()
        local bestY = random:NextNumber()
        local bestNearestSq = -1

        for _ = 1, 12 do
            local x = random:NextNumber()
            local y = random:NextNumber()
            local nearestSq = math.huge

            for otherIndex = 1, index - 1 do
                local other = positions[otherIndex]
                local dx = x - other.X
                local dy = y - other.Y
                local distSq = dx * dx + dy * dy

                if distSq < nearestSq then
                    nearestSq = distSq
                end
            end

            if nearestSq > bestNearestSq then
                bestNearestSq = nearestSq
                bestX = x
                bestY = y
            end
        end

        positions[index] = {
            X = bestX,
            Y = bestY
        }
    end

    return positions
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local particleCount = peek(props.Count)
    local positions = generateSpreadPositions(particleCount)
    local rawParticles = table.create(particleCount)

    for index = 1, particleCount do
        local position = positions[index]
        local kindRoll = random:NextNumber()

        local widthScale
        local heightScale

        if kindRoll < 0.65 then
            widthScale = random:NextNumber(2.5, 6)
            heightScale = random:NextNumber(0.25, 0.45)
        -- elseif kindRoll < 0.9 then widthScale = random:NextNumber(0.18, 0.5)
        -- heightScale = random:NextNumber(1.2, 3)
        else
            widthScale = random:NextNumber(0.7, 1.8)
            heightScale = random:NextNumber(0.7, 1.8)
        end

        rawParticles[index] = {
            X = position.X,
            Y = position.Y,

            WidthScale = widthScale,
            HeightScale = heightScale,

            Phase = random:NextNumber(),
            StepRate = random:NextNumber(0.7, 1.35),
            VisibleChance = random:NextNumber(0.18, 0.42),
            Jitter = random:NextNumber(0.003, 0.02),
            CornerRadius = random:NextInteger(0, 1) == 1 and random:NextNumber(0, 2) or 0,
            Brightness = random:NextNumber(0.85, 1)
        }
    end

    local clock = scope:OsClock(1 / 24)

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
        ClipsDescendants = if props.ClipsDescendants == nil then true else props.ClipsDescendants,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(scope:Value(rawParticles), function(use, scope: typeof(scope), index: number, particle)
                local step = scope:Computed(function(use, scope: typeof(scope))
                    local lifetime = max(use(props.Lifetime) or 0.9, 0.05)
                    local t = use(clock) / lifetime
                    return floor((t + particle.Phase) * 12 * particle.StepRate)
                end)

                local visibleAlpha = scope:Computed(function(use, scope: typeof(scope))
                    local currentStep = use(step)

                    local hashed = math.noise(index * 0.173, currentStep * 0.619, 0)
                    local normalized = hashed * 0.5 + 0.5

                    if normalized > (1 - particle.VisibleChance) then
                        local strengthNoise = math.noise(index * 0.391, currentStep * 0.827, 1) * 0.5 + 0.5
                        return clamp(0.65 + strengthNoise * 0.35, 0, 1)
                    end

                    return 0
                end)

                local glitchPosition = scope:Computed(function(use, scope: typeof(scope))
                    local alpha = use(visibleAlpha)
                    local currentStep = use(step)

                    if alpha <= 0 then
                        return UDim2.fromScale(particle.X, particle.Y)
                    end

                    local jitterX = math.noise(index * 0.713, currentStep * 1.137, 2) * particle.Jitter
                    local jitterY = math.noise(index * 0.529, currentStep * 1.411, 3) * particle.Jitter

                    return UDim2.fromScale(particle.X + jitterX, particle.Y + jitterY)
                end)

                local glitchSize = scope:Computed(function(use, scope: typeof(scope))
                    local baseSize = use(props.ParticleSize) or 8
                    local alpha = use(visibleAlpha)

                    if alpha <= 0 then
                        return UDim2.fromOffset(0.001, 0.001)
                    end

                    local width = max(baseSize * particle.WidthScale, 0.001)
                    local height = max(baseSize * particle.HeightScale, 0.001)

                    return UDim2.fromOffset(width, height)
                end)

                local glitchTransparency = scope:Computed(function(use, scope: typeof(scope))
                    local alpha = use(visibleAlpha)
                    local baseTransparency = use(props.Transparency) or 0
                    return baseTransparency + (1 - baseTransparency) * (1 - alpha)
                end)

                local glitchColor = scope:Computed(function(use, scope: typeof(scope))
                    local base = use(particleColor)
                    local _, s, v = base:ToHSV()
                    local brightness = particle.Brightness
                    local h = select(1, base:ToHSV())

                    return Color3.fromHSV(h, s, math.clamp(v * brightness, 0, 1))
                end)

                return index,
                    scope:New "Frame" {
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = glitchPosition,
                        Size = glitchSize,
                        BackgroundColor3 = glitchColor,
                        BackgroundTransparency = glitchTransparency,
                        BorderSizePixel = 0,
                        ZIndex = props.ZIndex,

                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasGradient) then
                                    return scope:New "UIGradient" {
                                        Color = props.Gradient
                                    }
                                end
                            end),

                            particle.CornerRadius > 0 and scope:New "UICorner" {
                                CornerRadius = UDim.new(0, particle.CornerRadius)
                            } or nil
                        }
                    }
            end)
        }
    }
end
