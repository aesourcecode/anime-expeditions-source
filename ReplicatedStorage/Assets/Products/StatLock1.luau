local Info = {}

Info.DisplayName = "1 Stat Lock"
Info.Description = "Instantly receive +1 Stat Locks!"

Info.Type = "Product"
Info.Rarity = "Legendary"
Info.Icon = "rbxassetid://135239612382433"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(187, 159, 255)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(187, 242, 254)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(81, 156, 255))
})

Info.ProductId = 3566933994
Info.Rewards = {
    { Asset = "StatLock", Amount = 1 }
}

--

return Info
