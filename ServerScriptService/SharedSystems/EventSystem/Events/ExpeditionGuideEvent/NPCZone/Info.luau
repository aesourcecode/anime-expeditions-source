local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return {
    Unit = Information.Events.ExpeditionGuideEvent.Unit,
    Gradient = Information.Events.ExpeditionGuideEvent.Gradient,
    SubText = "Expedition Guide",
    SubIcon = Information.Images.Icons_26px.Quests
}
