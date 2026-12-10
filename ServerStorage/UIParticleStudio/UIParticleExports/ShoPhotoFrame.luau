return {
    ["Clip"] = false,
    ["Layers"] = {
        [1] = {
            ["Config"] = {
                ["Acceleration"] = Vector2.new(0, -0.05),
                ["BurstCount"] = 12,
                ["Color"] = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1))
                }),
                ["Direction"] = 0,
                ["DirectionMode"] = "Outward",
                ["Drag"] = 1,
                ["EmissionDuration"] = 0,
                ["EmissionMode"] = "Burst",
                ["Flutter"] = {
                    ["Frequency"] = 0.5,
                    ["MinWidth"] = 0.15
                },
                ["Lifetime"] = NumberRange.new(0.5, 2),
                ["MaxParticles"] = 24,
                ["OrientToMotion"] = true,
                ["Origin"] = UDim2.new(0.5, 0, 0.5, 0),
                ["Preallocate"] = 12,
                ["Rate"] = 0,
                ["Rotation"] = NumberRange.new(90, 105),
                ["RotationOverLife"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, -12, 0),
                    NumberSequenceKeypoint.new(1, -12, 0)
                }),
                ["Scale"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.5, 0),
                    NumberSequenceKeypoint.new(0.2, 1, 0),
                    NumberSequenceKeypoint.new(0.8, 1, 0),
                    NumberSequenceKeypoint.new(1, 0.5, 0)
                }),
                ["Seed"] = 721,
                ["Size"] = UDim2.new(0, 48, 0, 64),
                ["SizeVariation"] = NumberRange.new(0.20000000298023224, 1.2000000476837158),
                ["Space"] = "Scale",
                ["SpawnShape"] = "BoxEdge",
                ["Speed"] = NumberRange.new(0.05000000074505806, 0.30000001192092896),
                ["Spread"] = Vector2.new(0.9, 0.9),
                ["Texture"] = "rbxassetid://119138149777987",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.25, 0, 0),
                    NumberSequenceKeypoint.new(0.75, 0, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                }),
                ["Wobble"] = {
                    ["Amplitude"] = Vector2.new(0.015, 0.015),
                    ["Frequency"] = Vector2.new(0.5, 0.5)
                }
            },
            ["Enabled"] = true,
            ["Id"] = "c8189edb-c80a-4fcc-8a46-614e8c64c184",
            ["Name"] = "Feathers"
        },
        [2] = {
            ["Config"] = {
                ["BurstCount"] = 24,
                ["Color"] = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1))
                }),
                ["Direction"] = 0,
                ["DirectionMode"] = "Outward",
                ["Drag"] = 3,
                ["EmissionDuration"] = 0,
                ["EmissionMode"] = "Burst",
                ["Flutter"] = {
                    ["Frequency"] = 2,
                    ["MinWidth"] = 0.25
                },
                ["Lifetime"] = NumberRange.new(0.5, 2),
                ["MaxParticles"] = 24,
                ["OrientToMotion"] = false,
                ["Origin"] = UDim2.new(0.5, 0, 0.5, 0),
                ["Preallocate"] = 12,
                ["Rate"] = 0,
                ["Scale"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.5, 0),
                    NumberSequenceKeypoint.new(0.2, 1, 0),
                    NumberSequenceKeypoint.new(0.8, 1, 0),
                    NumberSequenceKeypoint.new(1, 0.5, 0)
                }),
                ["Size"] = UDim2.new(0, 32, 0, 32),
                ["SizeVariation"] = NumberRange.new(0.20000000298023224, 1.2000000476837158),
                ["Space"] = "Scale",
                ["SpawnShape"] = "BoxEdge",
                ["Speed"] = NumberRange.new(0.20000000298023224, 0.800000011920929),
                ["Spread"] = Vector2.new(0.9, 0.9),
                ["Texture"] = "rbxassetid://10088313398",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.25, 0, 0),
                    NumberSequenceKeypoint.new(0.75, 0, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                })
            },
            ["Enabled"] = true,
            ["Id"] = "20392973-d3ff-4c43-928e-38a894f36663",
            ["Name"] = "Feathers copy"
        }
    },
    ["Version"] = 2
}
