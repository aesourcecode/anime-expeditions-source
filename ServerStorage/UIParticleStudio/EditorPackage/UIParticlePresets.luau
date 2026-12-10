-- Starter factories for Particle Studio. Client effects use exported preset data.
local Package = game:GetService("ReplicatedStorage"):WaitForChild("FusionPackage")
local UIParticles = require(Package:WaitForChild("Components"):WaitForChild("UIParticles"):WaitForChild("UIParticles"))
type Config = UIParticles.Config

local function curve(points: { { number } }): NumberSequence
    local keys = table.create(#points)
    for i, point in points do
        keys[i] = NumberSequenceKeypoint.new(point[1], point[2])
    end
    return NumberSequence.new(keys)
end

local Presets = {}

-- Use a feather texture on a transparent background, preferably pointing right. Plays its
-- initial burst automatically. Play() replays a retained emitter.
function Presets.FeatherSweep(texture: string): Config
    return {
        Texture = texture,
        Seed = 721,
        Rate = 0,
        EmissionMode = "Burst",
        BurstCount = 8,
        Lifetime = NumberRange.new(1.6, 2.3),
        Space = "Scale",
        Origin = UDim2.fromScale(0.02, 0.85),
        SpawnShape = "Ellipse",
        Spread = Vector2.new(0.08, 0.12),
        Path = {
            Kind = "Bezier",
            Points = {
                Vector2.new(0, 0),
                Vector2.new(0.2, -0.9),
                Vector2.new(0.7, 0.12),
                Vector2.new(1.05, -0.7)
            },
            ConstantSpeed = true,
            Progress = curve({ { 0, 0 }, { 0.2, 0.1 }, { 0.65, 0.72 }, { 1, 1 } })
        },
        Wobble = {
            Amplitude = Vector2.new(0.007, 0.022),
            Frequency = Vector2.new(1.2, 1.8)
        },
        Size = UDim2.fromOffset(42, 18),
        SizeVariation = NumberRange.new(0.65, 1.25),
        Scale = curve({ { 0, 1.2 }, { 0.15, 1 }, { 0.8, 0.9 }, { 1, 0.5 } }),
        Transparency = curve({ { 0, 1 }, { 0.08, 0.05 }, { 0.75, 0.12 }, { 1, 1 } }),
        Color = ColorSequence.new(Color3.fromRGB(255, 246, 210), Color3.fromRGB(221, 211, 255)),
        OrientToMotion = true,
        Rotation = NumberRange.new(-18, 18),
        RotationOverLife = curve({ { 0, -12 }, { 0.5, 20 }, { 1, -10 } }),
        Flutter = { Frequency = NumberRange.new(0.8, 1.5), MinWidth = 0.35 }
    }
end

-- Attach over a shine/icon. A small transparent star texture works well.
function Presets.IdleSparkles(texture: string): Config
    return {
        Texture = texture,
        Seed = 100,
        Rate = 6,
        Lifetime = NumberRange.new(0.8, 1.5),
        Space = "Offset",
        Origin = UDim2.fromScale(0.5, 0.5),
        SpawnShape = "Ellipse",
        Spread = Vector2.new(45, 18),
        Direction = NumberRange.new(235, 305),
        Speed = NumberRange.new(10, 28),
        Drag = 0.7,
        Acceleration = Vector2.new(0, -7),
        Size = UDim2.fromOffset(14, 14),
        SizeVariation = NumberRange.new(0.4, 1),
        Scale = curve({ { 0, 0 }, { 0.2, 1 }, { 0.6, 0.7 }, { 1, 0 } }),
        Transparency = curve({ { 0, 1 }, { 0.15, 0 }, { 0.65, 0.2 }, { 1, 1 } }),
        Color = Color3.fromRGB(255, 236, 177),
        Rotation = NumberRange.new(0, 180),
        Spin = NumberRange.new(-35, 35)
    }
end

-- A separate broad glow image, layered behind IdleSparkles.
function Presets.ShinePulse(texture: string): Config
    return {
        Texture = texture,
        Seed = 42,
        Rate = 0.65,
        Lifetime = 1.8,
        Origin = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(110, 46),
        Scale = curve({ { 0, 0.65 }, { 0.4, 1 }, { 1, 1.15 } }),
        Transparency = curve({ { 0, 1 }, { 0.35, 0.55 }, { 1, 1 } }),
        Color = Color3.fromRGB(255, 223, 141)
    }
end

-- A single ribbon with a stationary edge fade and a scrolling interior. Use a texture
-- whose left/right edges join seamlessly for horizontal flow.
function Presets.FlowingTrail(texture: string): Config
    return {
        Texture = texture,
        Seed = 183,
        EmissionMode = "Burst",
        BurstCount = 1,
        Rate = 0,
        Lifetime = 8,
        LifetimeMode = "Hold",
        Origin = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(0.8, 0.24),
        Scroll = { Velocity = Vector2.new(0.35, 0), TileSize = Vector2.new(0.6, 1), RandomStart = true },
        Gradient = {
            Color = ColorSequence.new(Color3.fromRGB(180, 230, 255), Color3.fromRGB(255, 228, 180)),
            Transparency = curve({ { 0, 1 }, { 0.25, 0.05 }, { 0.75, 0.05 }, { 1, 1 } })
        },
        Transparency = 0
    }
end

return Presets
