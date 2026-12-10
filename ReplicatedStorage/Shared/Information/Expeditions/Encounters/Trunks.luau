local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

return {
    Unit = "TrunksEVO",
    Gradient = Colors.Gradients.Blue,
    SpawnMaps = { "WestCityExpedition" },

    Weight = 5,
    Dialogue = "I don't have much time. Take this before I go.",

    Speak = {
        Outcomes = {
            {
                Weight = 100,
                Description = "There's no time to explain. Just take this -- you'll need it more than I will.",

                Result = {
                    { Type = "GiveItem", Asset = "TrunksEVOItem" }
                }
            }
        }
    }
}
