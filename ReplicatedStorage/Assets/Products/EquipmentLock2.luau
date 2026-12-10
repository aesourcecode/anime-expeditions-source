local Info = {}

Info.DisplayName = "10 Equipment Lock"
Info.Description = "Instantly receive +10 Equipment Lock!"

Info.Type = "Product"
Info.Rarity = "Legendary"
Info.Icon = "rbxassetid://135239612382433"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 25)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 158, 2))
})

Info.ProductId = 3566934487
Info.Rewards = {
    { Asset = "EquipmentLock", Amount = 10 }
}

--

return Info
