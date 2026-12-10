local Info = {}

Info.DisplayName = "Count Dracula"
Info.Description = "Title for obtaining Alucard"

Info.Type = "Title"
Info.Rarity = "Mythic"

Info.Icon = "rbxassetid://127345120309392"

Info.TitleText = "Count Dracula"
Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 40, 50)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 0, 20))
})
-- background behind the text, matches the exported gradient
-- (rbxassetid://114176576373130)
Info.FillGradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(15, 17, 20)),
    ColorSequenceKeypoint.new(0.45, Color3.fromRGB(20, 18, 21)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(43, 23, 26)),
    ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 26, 30)),
    ColorSequenceKeypoint.new(0.9, Color3.fromRGB(122, 34, 40)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 40, 48))
})

Info.FillType = "AlucardTitle"
Info.TextType = "Glow"

Info.BadgeImage = "rbxassetid://105056934971675"

--

return Info
