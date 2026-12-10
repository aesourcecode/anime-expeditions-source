return {
    ["BurstCount"] = 0,
    ["EmissionDuration"] = 1,
    ["EmissionMode"] = "Continuous",
    ["Lifetime"] = 4,
    ["Preallocate"] = 4,
    ["Rate"] = 1,
    ["Rotation"] = NumberRange.new(0, 360),
    ["RotationOverLife"] = 0,
    ["Scale"] = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.5, 0),
        NumberSequenceKeypoint.new(1, 1, 0)
    }),
    ["Size"] = UDim2.new(1, 0, 1, 0),
    ["SizeVariation"] = NumberRange.new(1, 1.5),
    ["Space"] = "Scale",
    ["Spin"] = 0,
    ["StartTime"] = 4,
    ["Texture"] = "rbxassetid://14813420032",
    ["Transparency"] = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1, 0),
        NumberSequenceKeypoint.new(0.25, 0, 0),
        NumberSequenceKeypoint.new(0.75, 0, 0),
        NumberSequenceKeypoint.new(1, 1, 0)
    })
}
