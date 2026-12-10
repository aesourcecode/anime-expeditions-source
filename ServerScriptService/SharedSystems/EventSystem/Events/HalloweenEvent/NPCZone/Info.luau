local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

return {
    Unit = "Brook",
    Gradient = Information.Gradients.HalloweenTrick,

    SubText = "Halloween Event",
    SubIcon = Information.Images.Icons_26px.Quests,
    SubGradient = Colors.Gradients.HalloweenTrick
}
