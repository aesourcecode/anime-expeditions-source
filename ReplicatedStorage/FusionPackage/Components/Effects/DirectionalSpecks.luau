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
    Transparency: Fusion.UsedAs<number>?,
    Reversed: boolean?,
    Speed: number?,
    Enabled: Fusion.UsedAs<boolean>?,
    Direction: Fusion.UsedAs<Vector2>?,
    SpawnSpan: Fusion.UsedAs<number>?,
    Disabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

local random = Random.new()
local sizes = { 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3 }

local abs = math.abs
local clamp = math.clamp
local max = math.max
local min = math.min
local sin = math.sin
local pi = math.pi

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local color = props.Color
    local transparency = props.Transparency or 0
    local speed = props.Speed or 1
    local reversed = props.Reversed
    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.SolidWhite)

    local direction = props.Direction
    local spawnSpan = props.SpawnSpan

    local osClock = scope:OsClock(1 / 30)

    local dirState = scope:Computed(function(use, scope: typeof(scope))
        local d = use(direction) or Vector2.new(0, 1)
        if d.Magnitude < 1e-6 then
            d = Vector2.new(0, 1)
        end
        if reversed then
            d = d * -1
        end
        return d.Unit
    end)

    local dominantAxis = scope:Computed(function(use, scope: typeof(scope))
        local d = use(dirState)
        return if abs(d.X) >= abs(d.Y) then "X" else "Y"
    end)

    local entryEdge = scope:Computed(function(use, scope: typeof(scope))
        local d = use(dirState)
        local axis = use(dominantAxis)
        if axis == "X" then
            return if d.X > 0 then 0 else 1
        else
            return if d.Y > 0 then 0 else 1
        end
    end)

    local spanClamped = scope:Computed(function(use, scope: typeof(scope))
        local s = use(spawnSpan)
        if typeof(s) ~= "number" then
            return 0
        end
        if s ~= s then
            return 0
        end
        return clamp(s, 0, 1)
    end)

    local orthoState = scope:Computed(function(use, scope: typeof(scope))
        local d = use(dirState)
        return Vector2.new(-d.Y, d.X)
    end)

    local travelLenState = scope:Computed(function(use, scope: typeof(scope))
        return 1 + use(spanClamped) + 0.20
    end)

    local rawParticleSet = table.create(peek(props.Count), true)
    do
        local count = #rawParticleSet
        for index in rawParticleSet do
            rawParticleSet[index] = {
                Size = sizes[random:NextInteger(1, #sizes)],
                Speed = random:NextNumber(0.02, 0.08) * speed,
                WaveOffset = random:NextNumber(0, pi * 2),
                WaveAmplitude = random:NextNumber(0.05, 0.2),
                WaveFrequency = random:NextNumber(1, 3),
                Delta = (index - 1) / count + (math.noise(0.01 * index) - 0.5) / 50,
                SeedOrth = random:NextNumber(),
                SeedSpan = random:NextNumber()
            }
        end
    end

    local dotColor = scope:Computed(function(use, scope: typeof(scope))
        if use(gradient) ~= Colors.Gradients.SolidWhite then
            return Colors.White
        end

        local c: Color3 = use(color) or Colors.White
        local h, s, v = c:ToHSV()
        return Color3.fromHSV(h, max(s - 0.2, 0), min(v + 0.2, 1))
    end)

    local glowColor = scope:Computed(function(use, scope: typeof(scope))
        if use(gradient) ~= Colors.Gradients.SolidWhite then
            return Colors.White
        end

        local c: Color3 = use(color) or Colors.White
        local h, s, v = c:ToHSV()
        if s == 0 and v == 1 then
            return Colors.White
        end
        return Color3.fromHSV(h, min(s + 0.6, 1), min(v + 0.2, 1))
    end)

    -- The particle set is fixed at construction. Only Disabled rebuilds its instances;
    -- animation and appearance changes update the existing batch.
    local particles = scope:Computed(function(use, scope: typeof(scope))
        if #rawParticleSet == 0 or use(props.Disabled) then
            return {}
        end

        local animation = scope:Computed(function(use, scope: typeof(scope))
            return {
                Axis = use(dominantAxis),
                Entry = use(entryEdge),
                Span = use(spanClamped),
                Direction = use(dirState),
                Orthogonal = use(orthoState),
                TravelLength = use(travelLenState),
                Time = use(osClock),
                Transparency = use(transparency)
            }
        end)

        local appearance = scope:Computed(function(use, scope: typeof(scope))
            return {
                DotColor = use(dotColor),
                GlowColor = use(glowColor),
                Gradient = use(gradient)
            }
        end)

        local dots = table.create(#rawParticleSet)
        local glows = table.create(#rawParticleSet)
        local dotGradients = table.create(#rawParticleSet)
        local glowGradients = table.create(#rawParticleSet)

        for index, p in rawParticleSet do
            local dotGradient = scope:New "UIGradient" {}
            local glowGradient = scope:New "UIGradient" {}
            local glow = scope:New "ImageLabel" {
                Size = UDim2.fromScale(16, 16),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = "rbxassetid://10088313398",

                [Children] = {
                    glowGradient
                }
            }

            dots[index] = scope:New "ImageLabel" {
                Size = UDim2.fromOffset(p.Size, p.Size),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = "rbxassetid://10087963335",

                [Children] = {
                    dotGradient,
                    glow
                }
            }
            glows[index] = glow
            dotGradients[index] = dotGradient
            glowGradients[index] = glowGradient
        end

        -- These observers belong to the particle scope, so disabling or cleaning up the
        -- component disconnects them before its instances are destroyed.
        scope:Observer(animation):onBind(function()
            local current = peek(animation)
            local axis = current.Axis
            local entry = current.Entry
            local span = current.Span
            local dir = current.Direction
            local ortho = current.Orthogonal
            local tNow = current.Time
            local baseT = current.Transparency
            local travelLength = current.TravelLength
            local sign = if axis == "X" then (dir.X >= 0 and 1 or -1) else (dir.Y >= 0 and 1 or -1)

            for index, p in rawParticleSet do
                local t = (tNow * p.Speed + p.Delta) % 1
                local along = entry + (p.SeedSpan * span) * sign
                local orth = p.SeedOrth

                local x, y
                if axis == "X" then
                    x = clamp(along, 0, 1)
                    y = orth
                else
                    x = orth
                    y = clamp(along, 0, 1)
                end

                local base = Vector2.new(x, y) - dir * 0.10
                local alongOffset = dir * (t * travelLength)
                local wave = sin((t * pi * p.WaveFrequency) + p.WaveOffset) * p.WaveAmplitude
                local wobble = ortho * wave
                local pos = base + alongOffset + wobble

                local progress1 = (tNow * 2 * p.Speed + p.Delta) % 1
                local imageTransparency = 1 - (sin(t * pi) * sin(progress1 * pi)) * (1 - baseT)

                dots[index].Position = UDim2.fromScale(pos.X, pos.Y)
                dots[index].ImageTransparency = imageTransparency
                glows[index].ImageTransparency = 0.5 + (1 - 0.5) * imageTransparency
            end
        end)

        scope:Observer(appearance):onBind(function()
            local current = peek(appearance)
            for index, dot in dots do
                dot.ImageColor3 = current.DotColor
                glows[index].ImageColor3 = current.GlowColor
                dotGradients[index].Color = current.Gradient
                glowGradients[index].Color = current.Gradient
            end
        end)

        return dots
    end)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = props.Enabled,
        ZIndex = props.ZIndex,
        ClipsDescendants = props.ClipsDescendants,
        Parent = props.Parent,

        [Children] = {
            props[Children],
            particles
        }
    }
end
