local Info = {}

Info.DisplayName = "100 Trait Crystals"
Info.Description = "Instantly receive +100 Trait Crystals!"
Info.ShortDescription = "More rerolls!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://112860527247753"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(78, 67, 225)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(252, 86, 255))
})

Info.ProductId = 3555093335
Info.Rewards = {
    { Asset = "TraitReroll", Amount = 100 }
}

--

return Info
