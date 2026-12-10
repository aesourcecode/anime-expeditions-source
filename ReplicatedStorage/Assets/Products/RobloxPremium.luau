local Info = {}

Info.Effects = {
    AFKChamberBoost = 25
}
Info.DisplayName = "Roblox Premium"
Info.Description = "Unlock exclusive Premium benefits while you own Roblox Premium!"
Info.ShortDescription = "AFK Chamber Boost!"
Info.Information = {
    `+{Info.Effects.AFKChamberBoost}% Faster AFK Rewards`
}

Info.Type = "Product"
Info.Rarity = "Mythic"
Info.Icon = "rbxassetid://103423500697587"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromHex("#DBECED")),
    ColorSequenceKeypoint.new(1, Color3.fromHex("#6EC1C4"))
})

Info.Rewards = {}
Info.Unobtainable = true

--

return Info
