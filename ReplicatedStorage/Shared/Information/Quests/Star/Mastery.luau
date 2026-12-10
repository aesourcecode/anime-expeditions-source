local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = Shared:WaitForChild("Information"):WaitForChild("Maps")
local MasteryMaps = Maps:WaitForChild("Mastery")

local function getObjective(mapName, star: number)
    local list = {
        [1] = {
            Type = "FinishMap",
            Description = `Win the stage`,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", Value = "Mastery", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" },
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" }
            }
        },
        [2] = {
            Type = "FinishMap",
            Description = `Win without losing any stocks`,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", Value = "Mastery", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" },
                { CheckType = "AtLeast", Value = 3, ValueName = "Stocks" },
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" }
            }
        },
        [3] = {
            Type = "FinishMap",
            Description = `Win after placing at most 5 units total (sold units still count)`,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", Value = "Mastery", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" },
                { CheckType = "AtMost", Value = 5, ValueName = "TotalUnitsPlaced" },
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" }
            }
        }
    }

    return list[star]
end

return function(quests: {})
    for _, module in MasteryMaps:QueryDescendants("ModuleScript") do
        local mapName = module.Name

        for star = 1, 3 do
            local questId = `Mastery{mapName}HardAct{1}Star{star}`
            quests[questId] = {
                DisplayName = `Star Mission #{star}`,

                Rewards = {
                    { Asset = "TraitReroll", Amount = 1 }
                },

                Objectives = {
                    ["Objective" .. star] = getObjective(mapName, star)
                }
            }
        end
    end
end
