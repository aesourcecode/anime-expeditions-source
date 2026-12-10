local Info = {}

Info.DisplayName = "12,500 Gold"
Info.Description = "Instantly receive +12,500 Gold!"
Info.ShortDescription = "More gold!"

Info.Type = "Product"
Info.Rarity = "Legendary"
Info.Icon = "rbxassetid://135239612382433"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 25)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 158, 2))
})

Info.ProductId = 3541045191
Info.Rewards = {
    { Asset = "Gold", Amount = 12500 } -- Bonus
}

--

return Info
