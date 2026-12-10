return {
    ["Acceleration"] = Vector2.new(0, -0.5),
    ["BurstCount"] = 0,
    ["Color"] = Color3.new(1, 1, 1),
    ["Direction"] = 0,
    ["Drag"] = 0.7,
    ["Flutter"] = {
        ["Frequency"] = 2,
        ["MinWidth"] = 0.5
    },
    ["Lifetime"] = NumberRange.new(1, 2),
    ["MaxParticles"] = 32,
    ["Origin"] = UDim2.new(0.5, 0, 0.5, 0),
    ["Preallocate"] = 16,
    ["Rate"] = 8,
    ["Rotation"] = 0,
    ["Scale"] = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0, 0),
        NumberSequenceKeypoint.new(0.25, 1, 0),
        NumberSequenceKeypoint.new(0.75, 1, 0),
        NumberSequenceKeypoint.new(1, 0, 0)
    }),
    ["Seed"] = 100,
    ["Size"] = UDim2.new(0, 24, 0, 24),
    ["SizeVariation"] = NumberRange.new(0.5, 1.5),
    ["Space"] = "Scale",
    ["SpawnShape"] = "Ellipse",
    ["Speed"] = 0,
    ["Spin"] = 0,
    ["Spread"] = Vector2.new(1, 1),
    ["Texture"] = "rbxassetid://10088313398",
    ["Transparency"] = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1, 0),
        NumberSequenceKeypoint.new(0.15, 0, 0),
        NumberSequenceKeypoint.new(0.65, 0.2, 0),
        NumberSequenceKeypoint.new(1, 1, 0)
    })
}
