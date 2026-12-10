local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.WinterRules)

-- Scales a model's emitters, lights and glow parts with fuel. Models with no fire of
-- their own get a Rules.Fire preset, so the plain School Grounds lanterns work as they
-- are.

const STEP = 0.05
const FIRE_NAME = "WinterFire"
const GLOW_TAG = "WinterGlow"

local Flame = {}
Flame.__index = Flame

type LightValues = {
    Brightness: number,
    Range: number
}

export type Class = typeof(setmetatable(
    {} :: {
        Emitters: { [ParticleEmitter]: number },
        Lights: { [Light]: LightValues },
        Glows: { [BasePart]: number }, -- full opacity
        Scale: number?
    },
    Flame
))

local function getPiece(preset, key: string)
    local piece = preset[key]
    return if type(piece) == "string" then Rules.Fire[piece][key] else piece
end

local function hasFire(model: Instance): boolean
    for _, descendant in model:GetDescendants() do
        if descendant:IsA("ParticleEmitter") or descendant:IsA("Light") then
            return true
        end
    end
    return false
end

local function scaleSequence(sequence: NumberSequence, factor: number): NumberSequence
    local keypoints = {}
    for _, keypoint in sequence.Keypoints do
        table.insert(
            keypoints,
            NumberSequenceKeypoint.new(keypoint.Time, keypoint.Value * factor, keypoint.Envelope * factor)
        )
    end
    return NumberSequence.new(keypoints)
end

function Flame.Build(model: Model, presetName: string)
    if hasFire(model) then
        return
    end
    local preset = Rules.Fire[presetName]
    local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
    if not preset or not part then
        warn(`WinterGamemode: can't add fire {presetName} to {model:GetFullName()}`)
        return
    end

    local boxCFrame, boxSize = model:GetBoundingBox()
    local size = boxSize.Y / preset.ReferenceHeight
    local position = boxCFrame.Position + Vector3.yAxis * boxSize.Y * (preset.Height - 0.5)

    -- WorldPosition came out wrong on the School Grounds lantern, which has a large pivot
    -- offset
    local attachment = Instance.new("Attachment")
    attachment.Name = FIRE_NAME
    attachment.CFrame = part.CFrame:ToObjectSpace(CFrame.new(position))
    attachment.Parent = part

    for _, key in { "Core", "Embers" } do
        local emitter = Instance.new("ParticleEmitter")
        emitter.Name = key
        for property, value in getPiece(preset, key) do
            emitter[property] = value
        end
        emitter.Size = scaleSequence(emitter.Size, size)
        emitter.Speed = NumberRange.new(emitter.Speed.Min * size, emitter.Speed.Max * size)
        emitter.Parent = attachment
    end

    local light = Instance.new("PointLight")
    for property, value in getPiece(preset, "Light") do
        light[property] = value
    end
    light.Range *= size
    light.Parent = attachment

    local glowConfig = getPiece(preset, "Glow")
    local diameter = boxSize.X * glowConfig.Size
    local glow = Instance.new("Part")
    glow.Name = FIRE_NAME
    glow.Shape = Enum.PartType.Ball
    glow.Material = Enum.Material.Neon
    glow.Color = glowConfig.Color
    glow.Size = Vector3.new(diameter, diameter * 1.4, diameter)
    glow.CFrame = CFrame.new(position)
    glow.Anchored = true
    glow.CanCollide = false
    glow.CanQuery = false
    glow.CanTouch = false
    glow.CastShadow = false
    glow:AddTag(GLOW_TAG)
    glow.Parent = model
end

function Flame.new(model: Instance, presetName: string?): Class
    if presetName and model:IsA("Model") then
        Flame.Build(model, presetName)
    end

    local self = setmetatable({
        Emitters = {},
        Lights = {},
        Glows = {},
        Scale = nil
    }, Flame)

    for _, descendant in model:GetDescendants() do
        if descendant:IsA("ParticleEmitter") then
            self.Emitters[descendant] = descendant.Rate
        elseif descendant:IsA("Light") then
            self.Lights[descendant] = { Brightness = descendant.Brightness, Range = descendant.Range }
        elseif descendant:IsA("BasePart") and descendant:HasTag(GLOW_TAG) then
            self.Glows[descendant] = 1 - descendant.Transparency
        end
    end

    return self
end

function Flame.GetScale(fraction: number, minScale: number): number
    if fraction <= 0 then
        return 0
    end
    return minScale + (1 - minScale) * math.min(fraction, 1)
end

function Flame.Set(self: Class, scale: number)
    scale = math.ceil(scale / STEP) * STEP
    if scale == self.Scale then
        return
    end
    self.Scale = scale

    local isLit = scale > 0
    for emitter, rate in self.Emitters do
        emitter.Enabled = isLit
        emitter.Rate = rate * scale
    end
    for light, values in self.Lights do
        light.Enabled = isLit
        light.Brightness = values.Brightness * scale
        light.Range = values.Range * scale
    end
    for glow, opacity in self.Glows do
        glow.Transparency = 1 - opacity * scale
    end
end

return Flame
