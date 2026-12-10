local Info = {}

Info.DisplayName = "Starter Bundle"
Info.Description = "Jump-start your journey through Anime Expeditions!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://127345120309392"

Info.Gradient = ColorSequence.new(Color3.fromRGB(251, 255, 0), Color3.fromRGB(255, 94, 0))

Info.ProductId = 3541044395
Info.MaxPurchases = 1
Info.Rewards = {
    { Asset = "TraitReroll", Amount = 25 },
    { Asset = "Gem", Amount = 5000 }
}

--

return Info
