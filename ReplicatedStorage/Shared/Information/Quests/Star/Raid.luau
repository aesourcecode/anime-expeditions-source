local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = Shared:WaitForChild("Information"):WaitForChild("Maps")
local RaidMaps = Maps:WaitForChild("Raid")

return function(quests: {})
    for _, module in RaidMaps:QueryDescendants("ModuleScript") do
        local mapName = module.Name
        local actCount = if module:FindFirstChild("Act 4") then 4 else 3

        for star = 1, actCount do
            local questId = `Raid{mapName}HardAct{star}Star1`
            quests[questId] = {
                DisplayName = `Star Mission #{star}`,

                Rewards = {
                    { Asset = "TraitReroll", Amount = 1 * star }
                },

                Objectives = {
                    questId = {
                        Type = "FinishMap",
                        Description = `Win Act {star}`,
                        Goal = 1,

                        Conditions = {
                            { CheckType = "Equals", Value = "Raid", ValueName = "Gamemode" },
                            { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                            { CheckType = "Equals", Value = `Act {star}`, ValueName = "ActName" },
                            { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" },
                            { CheckType = "Equals", Value = true, ValueName = "IsVictory" }
                        }
                    }
                }
            }
        end
    end
end
