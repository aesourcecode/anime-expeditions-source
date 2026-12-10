local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InformationModule = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information")
local EventInfo = require(InformationModule:WaitForChild("Events"):WaitForChild("CthulhuEvent"))

local Rules = require(ReplicatedStorage.Shared.CthulhuRules)

local Map = {}

Map.MapType = "Event"
Map.ProgressionIndex = 1

Map.PreviewInfo = {
    GamemodeGradient = EventInfo.Gradient
}

Map.EnemyTypes = {
    ["Boss 1"] = {
        ModelName = "Cthulhu",
        DisplayName = "The Ancient One",
        Scale = Rules.World.BaselineScale * Rules.World.ScaleMultiplier,
        TargetBounds = {
            Radius = Rules.World.TargetRadius,
            Height = Rules.World.Height,
            ModelOffset = Vector3.new(0, Rules.World.GroundOffset, 0)
        },
        Mechanics = { CthulhuRoar = {} }
    }
}

Map.Difficulties = { "Hard" }
Map.Waves = require(script.Waves)

return Map
