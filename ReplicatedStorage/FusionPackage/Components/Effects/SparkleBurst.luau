local TweenService = game:GetService("TweenService")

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

    Rotate: boolean?,

    MinAngleSeparation: number?,

    Parent: Instance?,
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ZIndex: Fusion.UsedAs<number>?,
    ClipsDescendants: boolean?,

    [any]: any
}

local random = Random.new()

local abs, sin, cos, pi, clamp, max, min, rad, floor =
    math.abs, math.sin, math.cos, math.pi, math.clamp, math.max, math.min, math.rad, math.floor

local LUT_STEPS = 200
local ProgressLUT, DotTLUT, GlowTLUT =
    table.create(LUT_STEPS + 1), table.create(LUT_STEPS + 1), table.create(LUT_STEPS + 1)
do
    for i = 0, LUT_STEPS do
        local a = i / LUT_STEPS
        local e = TweenService:GetValue(a, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
        ProgressLUT[i] = e
        DotTLUT[i] = 1 - sin(e * pi)
        GlowTLUT[i] = 1 - (sin(e * pi) * 0.2)
    end
end

local function angularDistanceDeg(a: number, b: number): number
    local d = abs(a - b) % 360
    return min(d, 360 - d)
end

local function buildAngles(count: number, minSep: number)
    if count <= 0 then
        return {}
    end

    minSep = math.max(0, minSep or 0)

    local baseStep = 360 / count

    if minSep > baseStep then
        local start = random:NextNumber(0, 360)
        local angles = table.create(count)
        for i = 1, count do
            angles[i] = (start + (i - 1) * baseStep) % 360
        end
        return angles
    end

    local slack = baseStep - minSep
    local jitterMax = slack * 0.5

    local start = random:NextNumber(0, 360)
    local angles = table.create(count)

    for i = 1, count do
        local jitter = (jitterMax > 0) and random:NextNumber(-jitterMax, jitterMax) or 0
        angles[i] = (start + (i - 1) * baseStep + jitter) % 360
    end

    table.sort(angles)

    for i = 2, count do
        local prev = angles[i - 1]
        if angles[i] - prev < minSep then
            angles[i] = prev + minSep
        end
    end

    local overflow = angles[count] - (angles[1] + 360)
    if overflow > 0 then
        local shift = overflow
        for i = 1, count do
            angles[i] = angles[i] - shift
        end
    end

    for i = 1, count do
        angles[i] = angles[i] % 360
    end

    return angles
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    -- States
    local enabled = props.Enabled
    local count = props.Count

    local color = props.Color
    local gradient = props.Gradient
    local transparency = props.Transparency or 0

    local lifetimeState = props.Lifetime
    local rotateFlag = props.Rotate

    local minDist = props.MinDistance or 0.18
    local maxDist = props.MaxDistance or 0.55

    local minSize = props.MinSize or 64
    local maxSize = props.MaxSize or 208

    local spin = props.Spin or 720

    local image = props.Image or Images.LargeSparkle
    local glowImage = props.GlowImage or Images.SoftGlow

    local minAngleSep = props.MinAngleSeparation or 14

    local startTime = os.clock()
    local osClock = scope:OsClock(1 / 60)

    local alphaIndex = scope:Computed(function(use, scope: typeof(scope))
        local life = use(lifetimeState) or 0.55
        local a = clamp((use(osClock) - startTime) / life, 0, 1)
        return floor(a * LUT_STEPS + 0.5)
    end)

    local rawParticleSet = table.create(peek(count), true)
    do
        local n = peek(count)
        local angles = buildAngles(n, minAngleSep)

        for i in rawParticleSet do
            local dist = random:NextNumber(minDist, maxDist)
            local deg = angles[i] or random:NextNumber(-360, 360)
            local r = rad(deg)
            local x = sin(r) * dist + 0.5
            local y = cos(r) * dist + 0.5

            rawParticleSet[i] = {
                Size = random:NextInteger(minSize, maxSize),
                FinalX = x,
                FinalY = y,
                FinalRot = deg,
                Spin = random:NextNumber(0, spin),
                SpeedMul = random:NextNumber(0.6, 1)
            }
        end
    end

    local gradientColor = scope:Computed(function(use)
        return use(gradient) or Colors.Gradients.SolidWhite
    end)

    local hasGradient = scope:Computed(function(use, scope: typeof(scope))
        return typeof(use(gradient)) == "ColorSequence"
    end)

    local dotColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local c: Color3 = use(color)
            local h, s, v = c:ToHSV()
            return Color3.fromHSV(h, max(s - 0.2, 0), min(v + 0.2, 1))
        end
        return Colors.White
    end)

    local glowColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local c: Color3 = use(color)
            local h, s, v = c:ToHSV()
            return Color3.fromHSV(h, min(s + 0.6, 1), min(v + 0.25, 1))
        end
        return Colors.White
    end)

    -- One animation observer owns the fixed particle set.
    local animation = scope:Computed(function(use)
        return {
            Index = use(alphaIndex),
            Time = use(osClock),
            Transparency = use(transparency)
        }
    end)
    local dots = table.create(#rawParticleSet)
    local glows = table.create(#rawParticleSet)

    for index, particle in rawParticleSet do
        local glow = scope:New "ImageLabel" {
            Size = UDim2.fromScale(3.5, 3.5),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = glowImage,
            ImageColor3 = glowColor,
            ZIndex = 1,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasGradient) then
                    return
                end

                return scope:New "UIGradient" {
                    Color = gradientColor
                }
            end)
        }
        dots[index] = scope:New "ImageLabel" {
            Size = UDim2.fromOffset(particle.Size, particle.Size),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = image,
            ImageColor3 = dotColor,
            ZIndex = 2,

            [Children] = {
                glow,
                scope:Computed(function(use, scope: typeof(scope))
                    if not use(hasGradient) then
                        return
                    end

                    return scope:New "UIGradient" {
                        Color = gradientColor
                    }
                end)
            }
        }
        glows[index] = glow
    end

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
            dots
        }
    }

    scope:Observer(animation):onBind(function()
        local current = peek(animation)
        local progress = ProgressLUT[current.Index] or 0
        local elapsed = current.Time - startTime
        local dotTransparency = clamp((DotTLUT[current.Index] or 1) + current.Transparency, 0, 1)
        local glowTransparency = clamp((GlowTLUT[current.Index] or 1) + current.Transparency, 0, 1)

        for index, particle in rawParticleSet do
            local progress = progress * particle.SpeedMul
            local dot = dots[index]
            local glow = glows[index]

            dot.Position =
                UDim2.fromScale(0.5 + (particle.FinalX - 0.5) * progress, 0.5 + (particle.FinalY - 0.5) * progress)
            dot.ImageTransparency = dotTransparency
            glow.ImageTransparency = glowTransparency

            if rotateFlag ~= false then
                local rotation = progress * particle.FinalRot + elapsed * particle.Spin
                dot.Rotation = rotation
                glow.Rotation = rotation
            end
        end
    end)

    local killer
    killer = task.delay(peek(lifetimeState) or 0.55, function()
        killer = nil
        scope:doCleanup()
    end)
    table.insert(scope, function()
        if killer then
            task.cancel(killer)
            killer = nil
        end
    end)

    return component
end
