return {
    ["Layers"] = {
        [1] = {
            ["Config"] = {
                ["BurstCount"] = 0,
                ["Color"] = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1))
                }),
                ["EmissionDuration"] = 1,
                ["EmissionMode"] = "Continuous",
                ["Lifetime"] = NumberRange.new(3, 3),
                ["MaxParticles"] = 24,
                ["Orbit"] = {
                    ["Phase"] = NumberRange.new(0, 360),
                    ["Radius"] = Vector2.new(0.5, 0.1),
                    ["Speed"] = 30
                },
                ["OrientToMotion"] = true,
                ["Origin"] = UDim2.new(0.5, 0, 0.5, 0),
                ["Preallocate"] = 12,
                ["Rate"] = 4,
                ["Rotation"] = NumberRange.new(15, 30),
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
                ["Size"] = UDim2.new(0, 42, 0, 18),
                ["SizeVariation"] = NumberRange.new(0.25, 1.25),
                ["Space"] = "Scale",
                ["SpawnShape"] = "Ellipse",
                ["Spread"] = Vector2.new(0.2, 0.2),
                ["Texture"] = "rbxassetid://119138149777987",
                ["Transparency"] = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1, 0),
                    NumberSequenceKeypoint.new(0.25, 0, 0),
                    NumberSequenceKeypoint.new(0.75, 0, 0),
                    NumberSequenceKeypoint.new(1, 1, 0)
                }),
                ["Wobble"] = {
                    ["Amplitude"] = Vector2.new(0.015, 0.015),
                    ["Frequency"] = Vector2.new(0.4999999, 0.4999999)
                }
            },
            ["Enabled"] = true,
            ["Id"] = "layer-1",
            ["Name"] = "Particles"
        }
    },
    ["Version"] = 2
}
