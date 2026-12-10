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
                ["Rate"] = 0.5,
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
        [2] = {
            ["Config"] = {
                ["BurstCount"] = 0,
                ["CanvasSize"] = Vector2.new(360, 360),
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Continuous",
                ["Flipbook"] = {
                    ["Columns"] = 4,
                    ["FPS"] = 1,
                    ["FrameSize"] = Vector2.new(256, 256),
                    ["Frames"] = 1,
                    ["Loop"] = false,
                    ["RandomStart"] = false
                },
                ["Gradient"] = {
                    ["BlendColor"] = Color3.new(0, 0, 0),
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
                        ColorSequenceKeypoint.new(1, Color3.new(0.55999994, 0, 1))
                    }),
                    ["Enabled"] = true,
                    ["Offset"] = Vector2.new(0, 0),
                    ["Rotation"] = 0,
                    ["Transparency"] = 0.5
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
                ["Size"] = UDim2.new(1, 0, 1, 0),
                ["SizeVariation"] = NumberRange.new(1, 1.5),
                ["Space"] = "Scale",
                ["SpawnShape"] = "Point",
                ["Spin"] = NumberRange.new(0, 30),
                ["StartTime"] = 8,
                ["Texture"] = "rbxassetid://15964014208",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.3, 0, 0),
                    NumberSequenceKeypoint.new(0.7, 0, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                })
            },
            ["Enabled"] = false,
            ["Id"] = "de871728-7803-4064-8dcc-947d294ce72d",
            ["Name"] = "Portal copy"
        },
        [3] = {
            ["Config"] = {
                ["BurstCount"] = 1,
                ["Color"] = Color3.new(0, 0, 0),
                ["EmissionMode"] = "Burst",
                ["ImageRectOffset"] = Vector2.new(0, 0),
                ["ImageRectSize"] = Vector2.new(0, 0),
                ["Lifetime"] = 1,
                ["LifetimeMode"] = "Hold",
                ["Rate"] = 6,
                ["Size"] = UDim2.new(1, 0, 1, 0),
                ["Texture"] = "rbxassetid://12160798454"
            },
            ["Enabled"] = true,
            ["Id"] = "8468c959-d06b-48f9-8de3-d5f7a99cba31",
            ["Name"] = "Blank"
        },
        [4] = {
            ["Config"] = {
                ["Acceleration"] = Vector2.new(0, 0),
                ["BurstCount"] = 0,
                ["CanvasSize"] = Vector2.new(360, 360),
                ["Color"] = Color3.new(1, 1, 1),
                ["Direction"] = 0,
                ["Drag"] = 0,
                ["Gradient"] = {
                    ["BlendColor"] = Color3.new(1, 1, 1),
                    ["BlendOpacity"] = 0.5,
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
                        ColorSequenceKeypoint.new(1, Color3.new(0.6199999, 0, 1))
                    }),
                    ["Enabled"] = true,
                    ["Offset"] = Vector2.new(0, 0),
                    ["Rotation"] = 0,
                    ["Transparency"] = 0
                },
                ["Lifetime"] = 1,
                ["MaxParticles"] = 32,
                ["Origin"] = UDim2.new(0.5, 0, 0.5, 0),
                ["Preallocate"] = 16,
                ["Rate"] = 2,
                ["Rotation"] = 0,
                ["Scale"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0, 0),
                    NumberSequenceKeypoint.new(0.25, 1, 0),
                    NumberSequenceKeypoint.new(1, 0, 0)
                }),
                ["Seed"] = 100,
                ["Size"] = UDim2.new(2, 0, 2, 0),
                ["SizeVariation"] = 1,
                ["Space"] = "Scale",
                ["SpawnShape"] = "Point",
                ["Speed"] = 0,
                ["Spin"] = 0,
                ["Spread"] = Vector2.new(1, 1),
                ["StartTime"] = 2,
                ["Texture"] = "rbxassetid://10088313398",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.15, 0, 0),
                    NumberSequenceKeypoint.new(0.85, 0, 0),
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
