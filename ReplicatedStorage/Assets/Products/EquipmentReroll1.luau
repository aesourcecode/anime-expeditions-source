local Info = {}

Info.DisplayName = "1 Equipment Reroll"
Info.Description = "Instantly receive +1 Equipment Reroll!"

Info.Type = "Product"
Info.Rarity = "Legendary"
Info.Icon = "rbxassetid://135239612382433"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 25)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 158, 2))
})

Info.ProductId = 3566934232
Info.Rewards = {
    { Asset = "EquipmentReroll", Amount = 1 }
}

--

return Info
