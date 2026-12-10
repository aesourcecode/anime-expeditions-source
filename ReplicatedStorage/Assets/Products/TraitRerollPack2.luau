local Info = {}

Info.DisplayName = "10 Trait Crystals"
Info.Description = "Instantly receive +10 Trait Crystals!"
Info.ShortDescription = "More rerolls!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://112860527247753"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(78, 67, 225)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(252, 86, 255))
})

Info.ProductId = 3541044546
Info.Rewards = {
    { Asset = "TraitReroll", Amount = 10 }
}

--

return Info
