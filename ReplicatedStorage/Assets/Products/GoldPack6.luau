local Info = {}

Info.DisplayName = "150,000 Gold"
Info.Description = "Instantly receive +150,000 Gold!"
Info.ShortDescription = "More gold!"

Info.Type = "Product"
Info.Rarity = "Legendary"
Info.Icon = "rbxassetid://135239612382433"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 25)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 158, 2))
})

Info.ProductId = 3555092143
Info.Rewards = {
    { Asset = "Gold", Amount = 150000 }
}

--

return Info
