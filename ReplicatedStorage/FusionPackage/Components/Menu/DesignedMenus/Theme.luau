local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)

return table.freeze({
    Type = {
        Title = { 30, "FredokaOne" },
        Feature = { 26, "FredokaOne" },
        Heading = { 22, "FredokaOne" },
        Card = { 20, "FredokaOne" },
        Minor = { 18, "FredokaOne" },
        Section = { 22, "Montserrat", Enum.FontWeight.ExtraBold },
        Strong = { 18, "Montserrat", Enum.FontWeight.ExtraBold },
        Helper = { 16, "Montserrat", Enum.FontWeight.Medium },
        Body = { 18, "Montserrat", Enum.FontWeight.Medium },
        Label = { 16, "Montserrat", Enum.FontWeight.Bold },
        Meta = { 14, "Montserrat", Enum.FontWeight.Bold },
        Description = { 14, "Montserrat", Enum.FontWeight.Medium },
        Quantity = { 12, "Montserrat", Enum.FontWeight.ExtraBold }
    },
    Inset = 16,
    Gap = 12,
    Header = { Single = 40, Badged = 42, Paired = 56, Minor = 36, Neutral = 32 },
    ActionHeight = 56,
    Slot = 130,
    RewardSlot = 96,
    Panel = Color3.fromRGB(20, 20, 20),
    Black = Color3.fromRGB(7, 7, 7),
    Edge = Color3.fromRGB(43, 43, 43),
    Text = Color3.new(1, 1, 1),
    Muted = Color3.fromRGB(191, 191, 191),
    Gradients = Colors.Gradients
})
