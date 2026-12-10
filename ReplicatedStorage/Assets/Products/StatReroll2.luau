local Info = {}

Info.DisplayName = "10 Stat Reroll"
Info.Description = "Instantly receive +10 Stat Reroll!"

Info.Type = "Product"
Info.Rarity = "Legendary"
Info.Icon = "rbxassetid://135239612382433"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(187, 159, 255)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(187, 242, 254)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(81, 156, 255))
})

Info.ProductId = 3555092634
Info.Rewards = {
    { Asset = "StatReroll", Amount = 10 }
}

--

return Info
