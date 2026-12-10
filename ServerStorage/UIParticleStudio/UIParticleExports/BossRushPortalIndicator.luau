return {
    ["Clip"] = false,
    ["Editor"] = {
        ["BackgroundColor"] = Color3.new(0.0627451, 0.08627451, 0.12941177),
        ["BackgroundTransparency"] = 0,
        ["CanvasSize"] = Vector2.new(360, 360),
        ["Grid"] = true,
        ["Guides"] = true,
        ["PreviewDuration"] = 10
    },
    ["Layers"] = {
        [1] = {
            ["Config"] = {
                ["BurstCount"] = 1,
                ["Color"] = Color3.new(0, 0, 0),
                ["EmissionMode"] = "Burst",
                ["ImageRectOffset"] = Vector2.new(0, 0),
                ["ImageRectSize"] = Vector2.new(0, 0),
                ["Lifetime"] = 1,
                ["LifetimeMode"] = "Hold",
                ["Rate"] = 6,
                ["Size"] = UDim2.new(1.5, 0, 1.5, 0),
                ["Texture"] = "rbxassetid://12160798454"
            },
            ["Enabled"] = true,
            ["Id"] = "c453e30c-bda3-492b-8d0c-3f11e8616f7f",
            ["Name"] = "Blank"
        },
        [2] = {
            ["Config"] = {
                ["BurstCount"] = 0,
                ["CanvasSize"] = Vector2.new(360, 360),
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Continuous",
                ["Gradient"] = {
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
                        ColorSequenceKeypoint.new(1, Color3.new(0.55999994, 0, 1))
                    }),
                    ["Enabled"] = true,
                    ["Offset"] = Vector2.new(0, 0),
                    ["Rotation"] = 0,
                    ["Transparency"] = 0
                },
                ["Lifetime"] = 4,
                ["Preallocate"] = 4,
                ["Rate"] = 1,
                ["Rotation"] = NumberRange.new(0, 360),
                ["RotationOverLife"] = 0,
                ["Scale"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.25, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                }),
                ["Size"] = UDim2.new(1.5, 0, 1.5, 0),
                ["SizeVariation"] = NumberRange.new(1, 1.5),
                ["Space"] = "Scale",
                ["SpawnShape"] = "Point",
                ["Spin"] = NumberRange.new(0, 15),
                ["StartTime"] = 8,
                ["Texture"] = "rbxassetid://84552996143755",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.3, 0, 0),
                    NumberSequenceKeypoint.new(0.7, 0, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                })
            },
            ["Enabled"] = true,
            ["Id"] = "layer-1",
            ["Name"] = "Portal"
        },
        [3] = {
            ["Config"] = {
                ["Acceleration"] = Vector2.new(0, 0),
                ["BurstCount"] = 0,
                ["CanvasSize"] = Vector2.new(360, 360),
                ["Color"] = Color3.new(1, 1, 1),
                ["Direction"] = 0,
                ["DirectionMode"] = "Outward",
                ["Drag"] = 0,
                ["Flutter"] = {
                    ["Frequency"] = 2,
                    ["MinWidth"] = 0.5
                },
                ["Gradient"] = {
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
                        ColorSequenceKeypoint.new(1, Color3.new(0.6199999, 0, 1))
                    }),
                    ["Enabled"] = true,
                    ["Offset"] = Vector2.new(0, 0),
                    ["Rotation"] = 0,
                    ["Transparency"] = 0
                },
                ["Lifetime"] = NumberRange.new(1, 2),
                ["MaxParticles"] = 32,
                ["Origin"] = UDim2.new(0.5, 0, 0.5, 0),
                ["Preallocate"] = 16,
                ["Rate"] = 4,
                ["Rotation"] = 0,
                ["Scale"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0, 0),
                    NumberSequenceKeypoint.new(0.25, 1, 0),
                    NumberSequenceKeypoint.new(1, 0, 0)
                }),
                ["Seed"] = 100,
                ["Size"] = UDim2.new(0, 24, 0, 24),
                ["SizeVariation"] = NumberRange.new(0.5, 1.5),
                ["Space"] = "Scale",
                ["SpawnShape"] = "Ellipse",
                ["Speed"] = NumberRange.new(0.25, 0.5),
                ["Spin"] = 0,
                ["Spread"] = Vector2.new(0.25, 0.25),
                ["Texture"] = "rbxassetid://10088313398",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.15, 0, 0),
                    NumberSequenceKeypoint.new(0.65, 0.2, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                })
            },
            ["Enabled"] = true,
            ["Id"] = "9d401796-a464-4a60-ba94-2557e3a66eb7",
            ["Name"] = "Sparkles"
        }
    },
    ["Version"] = 2
}
