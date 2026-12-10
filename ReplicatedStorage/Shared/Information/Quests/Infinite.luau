local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Information"):WaitForChild("Maps"))

local Infinite = {}

Infinite.CategoryInfo = {
    DisplayName = "Infinite",
    Repeatable = false,

    DataRequired = true,
    MaxQuests = 3,
    Waves = { 25, 50, 75 },

    ResetTime = 60 * 60 * 24
}

local defaultRewards = {
    [1] = {
        { Asset = "Gem", Amount = 250 }
    },
    [2] = {
        { Asset = "Gem", Amount = 500 }
    },
    [3] = {
        { Asset = "Gem", Amount = 750 }
    }
}

Infinite.Quests = {}

for mapIndex, mapName in Maps:GetOrderedMaps("Story") do
    local mapInfo = Maps.PreviewInfo[mapName]
    if not mapInfo then
        continue
    end

    local mapDisplayName = mapInfo.DisplayName
    for index, waves in Infinite.CategoryInfo.Waves do
        Infinite.Quests[mapName .. index] = {
            DisplayName = `{mapDisplayName} Infinite #{index}`,
            Description = `Clear Wave $Wave of $Infinite{mapName}.`,

            Objectives = {
                ClearWave = {
                    Type = "ClearWave",
                    Description = `Clear Wave $Wave of $Infinite{mapName}.`,
                    Goal = 1,

                    Conditions = {
                        { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" },
                        { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                        { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" },
                        { CheckType = "Equals", Value = waves, ValueName = "Wave" }
                    }
                }
            },
            Rewards = defaultRewards[index]
        }
    end
end

return Infinite
