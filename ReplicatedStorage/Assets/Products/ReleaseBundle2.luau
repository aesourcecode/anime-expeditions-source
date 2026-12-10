local Info = {}

Info.DisplayName = "Release Bundle #2"
Info.Description = "Limited-time offer to kick off the release of Anime Expeditions!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://127345120309392"

Info.Gradient = ColorSequence.new(Color3.fromRGB(143, 255, 180), Color3.fromRGB(0, 186, 170))

Info.ProductId = 3541044330
Info.MaxPurchases = 2
Info.Rewards = {
    { Asset = "TraitReroll", Amount = 100 },
    { Asset = "StatReroll", Amount = 10 },
    { Asset = "StatLock", Amount = 10 },
    { Asset = "Gem", Amount = 10000 }
}

--

return Info
