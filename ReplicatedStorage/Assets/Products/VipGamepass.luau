local Info = {}

Info.Effects = {
    BannerDiscount = 20,
    AFKChamberBoost = 25
}

Info.DisplayName = "VIP"
Info.Description = "Permanently unlock various exclusive VIP benefits!"
Info.ShortDescription = "Cheaper Summons!"
Info.Information = {
    `-{Info.Effects.BannerDiscount}% Summon Cost`,
    `+{Info.Effects.AFKChamberBoost}% Faster AFK Rewards`,
    "Exclusive [VIP] Title"
}

Info.Type = "Product"
Info.Rarity = "Legendary"
Info.Icon = "rbxassetid://100270686706911"
Info.IconShine = "rbxassetid://133332985341122"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 25)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 158, 2))
})

Info.ProductId = 1628104885
Info.GiftingProductId = 3555096117
Info.IsGamepass = true
Info.Rewards = {
    { Asset = "VipTitle" }
}

--

return Info
