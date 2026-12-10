local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = Shared:WaitForChild("Information"):WaitForChild("Maps")
local InfiniteMaps = Maps:WaitForChild("Infinite")

local goals = {
    10,
    25,
    50
}

return function(quests: {})
    for _, module in InfiniteMaps:QueryDescendants("ModuleScript") do
        local mapName = module.Name

        for star = 1, 3 do
            local questId = `Infinite{mapName}HardAct{1}Star{star}`
            quests[questId] = {
                DisplayName = `Star Mission #{star}`,
                Description = `Clear Wave $Wave`,

                Rewards = {
                    { Asset = "TraitReroll", Amount = 1 * star }
                },

                Objectives = {
                    questId = {
                        Type = "ClearWave",
                        Description = `Clear Wave {goals[star]}`,
                        Goal = 1,

                        Conditions = {
                            { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" },
                            { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                            { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" },
                            { CheckType = "Equals", Value = goals[star], ValueName = "Wave" }
                        }
                    }
                }
            }
        end
    end
end
