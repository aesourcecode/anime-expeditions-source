local Info = {}

Info.DisplayName = "20,000 Gems"
Info.Description = "Instantly receive +20,000 Gems!"
Info.ShortDescription = "More summons!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://127345120309392"
Info.IconShine = "rbxassetid://116061710568937"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(187, 159, 255)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(187, 242, 254)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(81, 156, 255))
})

Info.ProductId = 3555091586
Info.Rewards = {
    { Asset = "Gem", Amount = 20000 }
}

--

return Info
