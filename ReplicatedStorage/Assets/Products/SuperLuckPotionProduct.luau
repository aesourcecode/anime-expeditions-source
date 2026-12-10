local Info = {}

Info.DisplayName = "1 Super Luck Potion"
Info.Description = "Instantly receive +1 Super Luck Potion!"

Info.Type = "Product"
Info.Rarity = "Legendary"
Info.Icon = "rbxassetid://135239612382433"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 234, 41)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 234, 41)),
    ColorSequenceKeypoint.new(0.7, Color3.fromRGB(255, 163, 26)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 163, 26))
})

Info.ProductId = 3555092932
Info.Rewards = {
    { Asset = "SuperLuckPotion", Amount = 1 }
}

--

return Info
