local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return {
    Unit = "Sugar",
    Gradient = Information.FusionConstants.GamemodeGradients.Tournament,
    SubText = "Tournament Shop",
    SubIcon = Information.Images.Icons_26px.Trophy
}
