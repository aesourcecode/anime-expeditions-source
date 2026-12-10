local Info = {}

Info.DisplayName = "Release Bundle #3"
Info.Description = "Limited-time offer to kick off the release of Anime Expeditions!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://127345120309392"

Info.Gradient = ColorSequence.new(Color3.fromRGB(28, 255, 255), Color3.fromRGB(0, 153, 255))

Info.ProductId = 3564235382
Info.MaxPurchases = 2
Info.Rewards = {
    { Asset = "TraitReroll", Amount = 250 },
    { Asset = "StatReroll", Amount = 10 },
    { Asset = "StatLock", Amount = 10 },
    { Asset = "Gem", Amount = 20000 }
}

--

return Info
