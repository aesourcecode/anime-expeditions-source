local Info = {}

Info.DisplayName = "Release Bundle #1"
Info.Description = "Limited-time offer to kick off the release of Anime Expeditions!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://127345120309392"

Info.Gradient = ColorSequence.new(Color3.fromRGB(175, 255, 126), Color3.fromRGB(121, 204, 70))

Info.ProductId = 3541044281
Info.MaxPurchases = 2
Info.Rewards = {
    { Asset = "TraitReroll", Amount = 25 },
    { Asset = "StatReroll", Amount = 10 },
    { Asset = "StatLock", Amount = 10 },
    { Asset = "Gem", Amount = 2500 }
}

--

return Info
