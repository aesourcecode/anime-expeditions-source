return {
    ["Clip"] = true,
    ["Editor"] = {
        ["BackgroundColor"] = Color3.new(0.0627451, 0.08627451, 0.12941177),
        ["BackgroundTransparency"] = 0,
        ["CanvasSize"] = Vector2.new(640, 360),
        ["Grid"] = true,
        ["Guides"] = true,
        ["PreviewDuration"] = 10
    },
    ["Layers"] = {
        [1] = {
            ["Config"] = {
                ["BurstCount"] = 2,
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Burst",
                ["Gradient"] = {
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(0.10980392, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.new(0, 0.6, 1))
                    }),
                    ["Rotation"] = 90,
                    ["Transparency"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1, 0),
                        NumberSequenceKeypoint.new(0.35, 0, 0),
                        NumberSequenceKeypoint.new(0.65, 0, 0),
                        NumberSequenceKeypoint.new(1, 1, 0)
                    })
                },
                ["ImageRectOffset"] = Vector2.new(0, 0),
                ["ImageRectSize"] = Vector2.new(0, 0),
                ["Lifetime"] = 8,
                ["LifetimeMode"] = "Hold",
                ["MaxParticles"] = 5,
                ["Origin"] = UDim2.new(0.9, 0, 0.4, 0),
                ["Preallocate"] = 2,
                ["Rate"] = 0,
                ["Rotation"] = -390,
                ["Scroll"] = {
                    ["RandomStart"] = true,
                    ["TileSize"] = Vector2.new(1, 6),
                    ["Velocity"] = Vector2.new(0, 0.05)
                },
                ["Seed"] = 183,
                ["Size"] = UDim2.new(0.25, 0, 1.25, 0),
                ["Space"] = "Scale",
                ["Texture"] = "rbxassetid://1277456789",
                ["Transparency"] = 0
            },
            ["Enabled"] = true,
            ["Id"] = "96b46889-cfbd-494a-911c-34e9fd3c075f",
            ["Name"] = "Right Trail"
        },
        [2] = {
            ["Config"] = {
                ["BurstCount"] = 2,
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Burst",
                ["Gradient"] = {
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(0.10980392, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.new(0, 0.6, 1))
                    }),
                    ["Rotation"] = 90,
                    ["Transparency"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1, 0),
                        NumberSequenceKeypoint.new(0.35, 0, 0),
                        NumberSequenceKeypoint.new(0.65, 0, 0),
                        NumberSequenceKeypoint.new(1, 1, 0)
                    })
                },
                ["ImageRectOffset"] = Vector2.new(0, 0),
                ["ImageRectSize"] = Vector2.new(0, 0),
                ["Lifetime"] = 8,
                ["LifetimeMode"] = "Hold",
                ["MaxParticles"] = 5,
                ["Origin"] = UDim2.new(0.9, 0, 0.4, 0),
                ["Preallocate"] = 2,
                ["Rate"] = 0,
                ["Rotation"] = -390,
                ["Scroll"] = {
                    ["RandomStart"] = true,
                    ["TileSize"] = Vector2.new(1, 6),
                    ["Velocity"] = Vector2.new(0, 0.1)
                },
                ["Seed"] = 183,
                ["Size"] = UDim2.new(0.1, 0, 1.25, 0),
                ["Space"] = "Scale",
                ["Texture"] = "rbxassetid://96775955783383",
                ["Transparency"] = 0
            },
            ["Enabled"] = true,
            ["Id"] = "944765b1-8703-4a5a-be49-629266cc866d",
            ["Name"] = "Right Trail copy"
        },
        [3] = {
            ["Config"] = {
                ["BurstCount"] = 0,
                ["Color"] = Color3.new(1, 1, 1),
                ["Direction"] = 0,
                ["Drag"] = 0,
                ["Flipbook"] = {
                    ["Columns"] = 4,
                    ["FPS"] = 0,
                    ["FrameSize"] = Vector2.new(256, 256),
                    ["Frames"] = 16,
                    ["Loop"] = true,
                    ["RandomStart"] = true
                },
                ["Flutter"] = {
                    ["Frequency"] = 2,
                    ["MinWidth"] = 0.5
                },
                ["Gradient"] = {
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(0.10980392, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.new(0, 0.6, 1))
                    }),
                    ["Enabled"] = true,
                    ["Offset"] = Vector2.new(0, 0),
                    ["Rotation"] = 0,
                    ["Transparency"] = 0
                },
                ["ImageRectOffset"] = Vector2.new(0, 0),
                ["ImageRectSize"] = Vector2.new(0, 0),
                ["Lifetime"] = NumberRange.new(1, 2),
                ["MaxParticles"] = 32,
                ["Origin"] = UDim2.new(0.5, 0, 0.8, 0),
                ["Path"] = {
                    ["Kind"] = "Bezier",
                    ["Points"] = {
                        [1] = Vector2.new(0.2, -0.8),
                        [2] = Vector2.new(0.5, -0.8),
                        [3] = Vector2.new(0.5, 0.2)
                    }
                },
                ["Preallocate"] = 16,
                ["Rate"] = 4,
                ["Rotation"] = 0,
                ["Scale"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0, 0),
                    NumberSequenceKeypoint.new(0.2, 1, 0),
                    NumberSequenceKeypoint.new(0.8, 1, 0),
                    NumberSequenceKeypoint.new(1, 0, 0)
                }),
                ["Seed"] = 100,
                ["Size"] = UDim2.new(0, 24, 0, 24),
                ["SizeVariation"] = NumberRange.new(0.5, 1.5),
                ["Space"] = "Scale",
                ["SpawnShape"] = "Ellipse",
                ["Speed"] = 0,
                ["Spin"] = 0,
                ["Spread"] = Vector2.new(0.2, 0.25),
                ["StartTime"] = 4,
                ["Texture"] = "rbxassetid://122736820304816",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.2, 0, 0),
                    NumberSequenceKeypoint.new(0.8, 0, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                })
            },
            ["Enabled"] = true,
            ["Id"] = "e4c63ea2-ed26-4c38-96cb-f1ba55004d61",
            ["Name"] = "Right Sparkles"
        },
        [4] = {
            ["Config"] = {
                ["BurstCount"] = 2,
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Burst",
                ["Gradient"] = {
                    ["BlendColor"] = Color3.new(0, 0, 0),
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(0.10980392, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.new(0, 0.6, 1))
                    }),
                    ["Rotation"] = 90,
                    ["Transparency"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1, 0),
                        NumberSequenceKeypoint.new(0.35, 0, 0),
                        NumberSequenceKeypoint.new(0.65, 0, 0),
                        NumberSequenceKeypoint.new(1, 1, 0)
                    })
                },
                ["ImageRectOffset"] = Vector2.new(0, 0),
                ["ImageRectSize"] = Vector2.new(0, 0),
                ["Lifetime"] = 8,
                ["LifetimeMode"] = "Hold",
                ["MaxParticles"] = 5,
                ["Origin"] = UDim2.new(0.1, 0, 0.8, 0),
                ["Preallocate"] = 2,
                ["Rate"] = 0,
                ["Rotation"] = -240,
                ["Scroll"] = {
                    ["RandomStart"] = true,
                    ["TileSize"] = Vector2.new(1, 6),
                    ["Velocity"] = Vector2.new(0, 0.05)
                },
                ["Seed"] = 183,
                ["Size"] = UDim2.new(0.25, 0, 1, 0),
                ["Space"] = "Scale",
                ["Texture"] = "rbxassetid://1277456789",
                ["Transparency"] = 0
            },
            ["Enabled"] = true,
            ["Id"] = "43e2731e-2b6f-4226-9dcc-fbe10a7b4b73",
            ["Name"] = "Left Trail"
        },
        [5] = {
            ["Config"] = {
                ["BurstCount"] = 2,
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Burst",
                ["Gradient"] = {
                    ["BlendColor"] = Color3.new(0, 0, 0),
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(0.10980392, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.new(0, 0.6, 1))
                    }),
                    ["Rotation"] = 90,
                    ["Transparency"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1, 0),
                        NumberSequenceKeypoint.new(0.35, 0, 0),
                        NumberSequenceKeypoint.new(0.65, 0, 0),
                        NumberSequenceKeypoint.new(1, 1, 0)
                    })
                },
                ["ImageRectOffset"] = Vector2.new(0, 0),
                ["ImageRectSize"] = Vector2.new(0, 0),
                ["Lifetime"] = 8,
                ["LifetimeMode"] = "Hold",
                ["MaxParticles"] = 5,
                ["Origin"] = UDim2.new(0.1, 0, 0.8, 0),
                ["Preallocate"] = 2,
                ["Rate"] = 0,
                ["Rotation"] = -240,
                ["Scroll"] = {
                    ["RandomStart"] = true,
                    ["TileSize"] = Vector2.new(1, 6),
                    ["Velocity"] = Vector2.new(0, 0.1)
                },
                ["Seed"] = 183,
                ["Size"] = UDim2.new(0.1, 0, 1, 0),
                ["Space"] = "Scale",
                ["Texture"] = "rbxassetid://96775955783383",
                ["Transparency"] = 0
            },
            ["Enabled"] = true,
            ["Id"] = "26bcc7c5-8ffc-4ad7-ac88-f73f803fcb51",
            ["Name"] = "Left Trail copy"
        },
        [6] = {
            ["Config"] = {
                ["BurstCount"] = 0,
                ["Color"] = Color3.new(1, 1, 1),
                ["Direction"] = 0,
                ["Drag"] = 0,
                ["Flipbook"] = {
                    ["Columns"] = 4,
                    ["FPS"] = 0,
                    ["FrameSize"] = Vector2.new(256, 256),
                    ["Frames"] = 16,
                    ["Loop"] = true,
                    ["RandomStart"] = true
                },
                ["Flutter"] = {
                    ["Frequency"] = 2,
                    ["MinWidth"] = 0.5
                },
                ["Gradient"] = {
                    ["Color"] = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, Color3.new(0.10980392, 1, 1)),
                        ColorSequenceKeypoint.new(1, Color3.new(0, 0.6, 1))
                    }),
                    ["Enabled"] = true,
                    ["Offset"] = Vector2.new(0, 0),
                    ["Rotation"] = 0,
                    ["Transparency"] = 0
                },
                ["ImageRectOffset"] = Vector2.new(0, 0),
                ["ImageRectSize"] = Vector2.new(0, 0),
                ["Lifetime"] = NumberRange.new(1, 2),
                ["MaxParticles"] = 32,
                ["Origin"] = UDim2.new(0.5, 0, 0.8, 0),
                ["Path"] = {
                    ["Kind"] = "Bezier",
                    ["Points"] = {
                        [1] = Vector2.new(-0.2, 0.2),
                        [2] = Vector2.new(-0.5, 0.2),
                        [3] = Vector2.new(-0.5, -0.3)
                    }
                },
                ["Preallocate"] = 16,
                ["Rate"] = 4,
                ["Rotation"] = 0,
                ["Scale"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0, 0),
                    NumberSequenceKeypoint.new(0.2, 1, 0),
                    NumberSequenceKeypoint.new(0.8, 1, 0),
                    NumberSequenceKeypoint.new(1, 0, 0)
                }),
                ["Seed"] = 100,
                ["Size"] = UDim2.new(0, 24, 0, 24),
                ["SizeVariation"] = NumberRange.new(0.5, 1.5),
                ["Space"] = "Scale",
                ["SpawnShape"] = "Ellipse",
                ["Speed"] = 0,
                ["Spin"] = 0,
                ["Spread"] = Vector2.new(0.2, 0.25),
                ["StartTime"] = 4,
                ["Texture"] = "rbxassetid://122736820304816",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.2, 0, 0),
                    NumberSequenceKeypoint.new(0.8, 0, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                })
            },
            ["Enabled"] = true,
            ["Id"] = "02ca024d-7b9c-4180-9f6f-de5f2b58065a",
            ["Name"] = "Left Sparkles"
        },
        [7] = {
            ["Config"] = {
                ["BackgroundTransparency"] = 0,
                ["BurstCount"] = 1,
                ["Color"] = Color3.new(0, 0, 0),
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Burst",
                ["Gradient"] = {
                    ["OffsetYOverLife"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0.1, 0),
                        NumberSequenceKeypoint.new(0.13476562, -0.13455339, 0),
                        NumberSequenceKeypoint.new(0.27929688, -0.3595322, 0),
                        NumberSequenceKeypoint.new(0.41992188, -0.5539836, 0),
                        NumberSequenceKeypoint.new(0.5546875, -0.71548927, 0),
                        NumberSequenceKeypoint.new(0.6796875, -0.8398959, 0),
                        NumberSequenceKeypoint.new(0.7949219, -0.9282699, 0),
                        NumberSequenceKeypoint.new(0.90234375, -0.98209804, 0),
                        NumberSequenceKeypoint.new(0.953125, -0.9956598, 0),
                        NumberSequenceKeypoint.new(1, -1, 0)
                    }),
                    ["Rotation"] = -90,
                    ["Transparency"] = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1, 0),
                        NumberSequenceKeypoint.new(0.1, 0, 0),
                        NumberSequenceKeypoint.new(1, 0, 0)
                    })
                },
                ["Lifetime"] = 1,
                ["LifetimeMode"] = "Expire",
                ["MaxParticles"] = 5,
                ["Origin"] = UDim2.new(0.5, 0, 0.5, 0),
                ["Preallocate"] = 2,
                ["Rate"] = 0,
                ["Rotation"] = 0,
                ["Scroll"] = {
                    ["RandomStart"] = true,
                    ["TileSize"] = Vector2.new(1, 1),
                    ["Velocity"] = Vector2.new(0, 0)
                },
                ["Seed"] = 183,
                ["Size"] = UDim2.new(1, 0, 1, 0),
                ["Space"] = "Scale",
                ["Texture"] = ""
            },
            ["Enabled"] = true,
            ["Id"] = "b6890711-645c-4132-b020-dd27107af5bc",
            ["Name"] = "Black Cover"
        }
    },
    ["Version"] = 2
}
