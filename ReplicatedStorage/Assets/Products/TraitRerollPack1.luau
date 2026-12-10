local Info = {}

Info.DisplayName = "1 Trait Crystals"
Info.Description = "Instantly receive +1 Trait Crystals!"
Info.ShortDescription = "More rerolls!"

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://112860527247753"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(78, 67, 225)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(252, 86, 255))
})

Info.ProductId = 3541044486
Info.Rewards = {
    { Asset = "TraitReroll", Amount = 1 }
}

--

return Info
