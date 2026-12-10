local Info = {}

Info.Effects = {
    GameShinyChanceBoost = 200,
    BannerShinyChanceBoost = 200
}

Info.DisplayName = "Shiny Hunter"
Info.Description = "Permanently increases your odds of getting Shiny units!"
Info.ShortDescription = "More Shiny Units!"
Info.Information = {
    `Increase Summon Shiny Chance by +{Info.Effects.GameShinyChanceBoost}%`,
    `Increase Stage Drop Shiny Chance by +{Info.Effects.BannerShinyChanceBoost}%`,
    "Exclusive [Shiny Hunter] Title"
}

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://108758253320790"
Info.IconShine = "rbxassetid://129411590945540"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(187, 159, 255)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(187, 242, 254)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(81, 156, 255))
})

Info.ProductId = 1627588979
Info.GiftingProductId = 3555096292
Info.IsGamepass = true
Info.Rewards = {
    { Asset = "ShinyHunterTitle" }
}

--

return Info
