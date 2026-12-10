local BaseDrop = require(script.Parent.BaseDrop)

local ExpeditionOrbDrop = {}
ExpeditionOrbDrop.__index = ExpeditionOrbDrop
setmetatable(ExpeditionOrbDrop, BaseDrop)

export type Class = BaseDrop.Class

function ExpeditionOrbDrop.new(...)
    local self = setmetatable(BaseDrop.new(...), ExpeditionOrbDrop) :: Class
    return self
end

function ExpeditionOrbDrop.CreatePart(self: Class): Part
    local drop = BaseDrop.CreatePart(self)
    drop.Size = Vector3.new(2, 2, 2)
    drop:AddTag("ExpeditionOrb")
    return drop
end

function ExpeditionOrbDrop.GetCollectSoundName(self: Class)
    local list = { "CollectOrb", "CollectOrb2", "CollectOrb3", "CollectOrb4" }
    return list[math.random(1, #list)]
end

function ExpeditionOrbDrop.Decorate(self: Class, part: Part)
    -- Billboard
    local billboardGui = Instance.new("BillboardGui")
    billboardGui.Size = UDim2.fromScale(2, 2)
    billboardGui.Brightness = 2
    billboardGui.Parent = part

    local imageLabel = Instance.new("ImageLabel")
    imageLabel.Size = UDim2.fromScale(1, 1)
    imageLabel.BackgroundTransparency = 1
    imageLabel.Image = "rbxassetid://124721389072864"
    imageLabel.Parent = billboardGui

    -- Trail
    local a0 = Instance.new("Attachment")
    local a1 = Instance.new("Attachment")
    a0.Position = Vector3.new(-0.5, 0, 0.5)
    a1.Position = Vector3.new(0.5, 0, -0.5)
    a0.Parent = part
    a1.Parent = part

    local trail = Instance.new("Trail")
    trail.Color = ColorSequence.new(Color3.fromRGB(206, 213, 255))
    trail.LightInfluence = 0
    trail.LightEmission = 0.2
    trail.Lifetime = 0.4
    trail.MaxLength = 15
    trail.MinLength = 0.5
    trail.WidthScale = NumberSequence.new(0.5)
    trail.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.25),
        NumberSequenceKeypoint.new(0.5, 0.5),
        NumberSequenceKeypoint.new(1, 1)
    })
    trail.Attachment0 = a0
    trail.Attachment1 = a1
    trail.Parent = part
end

return ExpeditionOrbDrop
