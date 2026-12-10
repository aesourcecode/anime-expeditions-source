return {
    ["Clip"] = true,
    ["Layers"] = {
        [1] = {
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
                ["Lifetime"] = 8,
                ["Preallocate"] = 4,
                ["Rate"] = 1,
                ["Rotation"] = NumberRange.new(0, 360),
                ["RotationOverLife"] = 0,
                ["Scale"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(1, 0.25, 0)
                }),
                ["Size"] = UDim2.new(1, 0, 1, 0),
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
        [2] = {
            ["Config"] = {
                ["Acceleration"] = Vector2.new(0, 0),
                ["BurstCount"] = 0,
                ["CanvasSize"] = Vector2.new(360, 360),
                ["Color"] = Color3.new(1, 1, 1),
                ["Direction"] = 0,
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
                ["Rate"] = 8,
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
                ["SpawnShape"] = "Ring",
                ["Speed"] = 0,
                ["Spin"] = 0,
                ["Spread"] = Vector2.new(1, 1),
                ["Target"] = {
                    ["Position"] = Vector2.new(0, 0),
                    ["Progress"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0, 0),
                        NumberSequenceKeypoint.new(1, 1, 0)
                    })
                },
                ["Texture"] = "rbxassetid://10088313398",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.15, 0, 0),
                    NumberSequenceKeypoint.new(0.65, 0.2, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                }),
                ["Wobble"] = {
                    ["Amplitude"] = Vector2.new(0.05, 0.05),
                    ["Frequency"] = Vector2.new(0.5, 0.5)
                }
            },
            ["Enabled"] = true,
            ["Id"] = "9d401796-a464-4a60-ba94-2557e3a66eb7",
            ["Name"] = "Rising Sparkles"
        },
        [3] = {
            ["Config"] = {
                ["BurstCount"] = 2,
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Burst",
                ["Gradient"] = {
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
                        ColorSequenceKeypoint.new(1, Color3.new(0.55999994, 0, 1))
                    }),
                    ["Transparency"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1, 0),
                        NumberSequenceKeypoint.new(0.35, 0, 0),
                        NumberSequenceKeypoint.new(0.65, 0, 0),
                        NumberSequenceKeypoint.new(1, 1, 0)
                    })
                },
                ["Lifetime"] = 8,
                ["LifetimeMode"] = "Hold",
                ["MaxParticles"] = 5,
                ["Origin"] = UDim2.new(0.9, 0, 0.9, 0),
                ["Preallocate"] = 2,
                ["Rate"] = 0,
                ["Rotation"] = -15,
                ["Scroll"] = {
                    ["RandomStart"] = true,
                    ["TileSize"] = Vector2.new(2, 1),
                    ["Velocity"] = Vector2.new(0.35, 0)
                },
                ["Seed"] = 183,
                ["Size"] = UDim2.new(0.8, 0, 0.24, 0),
                ["Space"] = "Scale",
                ["Texture"] = "rbxassetid://11331510551",
                ["Transparency"] = 0.5
            },
            ["Enabled"] = true,
            ["Id"] = "eb25480c-0119-4226-b054-77e798567a3b",
            ["Name"] = "Flowing trail"
        },
        [4] = {
            ["Config"] = {
                ["BurstCount"] = 2,
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Burst",
                ["Gradient"] = {
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
                        ColorSequenceKeypoint.new(1, Color3.new(0.55999994, 0, 1))
                    }),
                    ["Transparency"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1, 0),
                        NumberSequenceKeypoint.new(0.35, 0, 0),
                        NumberSequenceKeypoint.new(0.65, 0, 0),
                        NumberSequenceKeypoint.new(1, 1, 0)
                    })
                },
                ["Lifetime"] = 8,
                ["LifetimeMode"] = "Hold",
                ["MaxParticles"] = 5,
                ["Origin"] = UDim2.new(0.1, 0, 0.9, 0),
                ["Preallocate"] = 2,
                ["Rate"] = 0,
                ["Rotation"] = -165,
                ["Scroll"] = {
                    ["RandomStart"] = true,
                    ["TileSize"] = Vector2.new(2, 1),
                    ["Velocity"] = Vector2.new(0.35, 0)
                },
                ["Seed"] = 183,
                ["Size"] = UDim2.new(0.8, 0, 0.24, 0),
                ["Space"] = "Scale",
                ["Texture"] = "rbxassetid://11331510551",
                ["Transparency"] = 0.5
            },
            ["Enabled"] = true,
            ["Id"] = "f4cd3115-95c2-4c6c-8995-61577ef5798c",
            ["Name"] = "Flowing trail copy"
        }
    },
    ["Version"] = 2
}
