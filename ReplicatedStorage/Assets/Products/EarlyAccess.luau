local Info = {}

Info.DisplayName = "Early Access"
Info.Description = "Unlock Early Access!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://87390226589345"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(136, 255, 56)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 220, 65))
})

Info.ProductId = 3609852253
Info.Rewards = {
    { Asset = "EarlyAccessTitle" }
}

--

return Info
