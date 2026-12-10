local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return {
    Unit = Information.Events.NewPlayerEvent.Unit,
    Gradient = Information.Events.NewPlayerEvent.Gradient,
    SubText = Information.Events.NewPlayerEvent.DisplayName .. " Event",
    SubIcon = Information.Images.Icons_26px.Compass
}
