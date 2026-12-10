local TweenService = game:GetService("TweenService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

export type Properties = {
    Count: Fusion.UsedAs<number>,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Lifetime: Fusion.UsedAs<number>?,
    Rotate: boolean?,
    Direction: Fusion.UsedAs<Vector2>?,
    SpawnSpan: Fusion.UsedAs<number>?,
    SpawnOffset: Fusion.UsedAs<number>?,
    SpeedMin: Fusion.UsedAs<number>?,
    SpeedMax: Fusion.UsedAs<number>?,
    [any]: any
}

local random = Random.new()
local sizes = { 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3, 4 }

local LUT_STEPS = 1000
local ProgressLUT, DotTLUT, GlowTLUT =
    table.create(LUT_STEPS + 1), table.create(LUT_STEPS + 1), table.create(LUT_STEPS + 1)
do
    for i = 0, LUT_STEPS do
        local a = i / LUT_STEPS
        local e = TweenService:GetValue(a, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
        ProgressLUT[i] = e
        DotTLUT[i] = 1 - math.sin(e * math.pi)
        GlowTLUT[i] = 1 - (math.sin(e * math.pi) * 0.2)
    end
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    -- States
    local color = props.Color
    local gradient = props.Gradient
    local lifetime = props.Lifetime
    local direction = props.Direction
    local span = props.SpawnSpan
    local offset = props.SpawnOffset

    local startTime = os.clock()
    local osClock = scope:OsClock(1 / 60)

    local alphaIndex = scope:Computed(function(use, scope: typeof(scope))
        local lifetime = use(lifetime) or 1
        local a = math.clamp((use(osClock) - startTime) / lifetime, 0, 1)
        return math.round(a * LUT_STEPS)
    end)

    local rawDotSet = table.create(peek(props.Count), true)
    do
        for i in rawDotSet do
            rawDotSet[i] = {
                Size = sizes[random:NextInteger(1, #sizes)],
                Seed = random:NextNumber(),
                FinalRot = random:NextNumber(-360, 360),
                SpeedMul = random:NextNumber(0.2, 1)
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
            return Color3.fromHSV(h, math.max(s - 0.2, 0), math.min(v + 0.2, 1))
        end
        return Colors.White
    end)

    local glowColor = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasGradient) then
            local c: Color3 = use(color)
            local h, s, v = c:ToHSV()
            return Color3.fromHSV(h, math.min(s + 0.6, 1), math.min(v + 0.2, 1))
        end
        return Colors.White
    end)

    -- Particle instances are fixed for this burst; animate them in one batch.
    local animation = scope:Computed(function(use)
        return {
            Index = use(alphaIndex),
            Direction = use(direction) or Vector2.xAxis,
            Span = use(span) or 1,
            Offset = use(offset) or 0
        }
    end)
    local dots = table.create(#rawDotSet)
    local glows = table.create(#rawDotSet)

    for index, particle in rawDotSet do
        local glow = scope:New "ImageLabel" {
            Size = UDim2.fromOffset(80, 80),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = "rbxassetid://10088313398",
            ImageColor3 = glowColor,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasGradient) then
                    return
                end

                return scope:New "UIGradient" {
                    Color = gradientColor
                }
            end)
        }
        dots[index] = scope:New "Frame" {
            Size = UDim2.fromOffset(particle.Size, particle.Size),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = dotColor,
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
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],
            dots
        }
    }

    -- Keep direction and transparency calculations outside the particle loop.
    scope:Observer(animation):onBind(function()
        local current = peek(animation)
        local direction = current.Direction
        if direction.Magnitude < 1e-6 then
            direction = Vector2.xAxis
        end
        direction = direction.Unit

        local useX = math.abs(direction.X) >= math.abs(direction.Y)
        local entry = if (if useX then direction.X else direction.Y) >= 0 then 0 else 1
        local distance = 1 - 2 * entry
        local dotTransparency = DotTLUT[current.Index] or 0
        local glowTransparency = GlowTLUT[current.Index] or 0

        for index, particle in rawDotSet do
            local progressIndex = math.clamp(math.floor(current.Index * particle.SpeedMul + 0.5), 0, LUT_STEPS)
            local progress = ProgressLUT[progressIndex] or 0
            local orthogonal = math.clamp(current.Offset + particle.Seed * current.Span, 0, 1)
            local along = math.clamp(entry + distance * progress, 0, 1)

            dots[index].Position = if useX
                then UDim2.fromScale(along, orthogonal)
                else UDim2.fromScale(orthogonal, along)
            dots[index].BackgroundTransparency = dotTransparency
            glows[index].ImageTransparency = glowTransparency
        end
    end)

    local killer
    killer = task.delay(peek(lifetime) or 1, function()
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
