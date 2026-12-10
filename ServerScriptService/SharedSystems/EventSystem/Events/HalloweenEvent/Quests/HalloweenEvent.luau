local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventInfo = require(ReplicatedStorage:WaitForChild("Shared")
    :WaitForChild("Information")
    :WaitForChild("Events")
    :WaitForChild("HalloweenEvent"))

local questCount = 0

-- Soul Furnace has no acts or victories, so Villain Invasion's four acts became wave
-- tiers reached in a run. Placeholder copies of VI's numbers for the team to retune.
const WAVE_TIERS = { 10, 20, 30, 50 }
local WAVE_QUESTS = {
    [1] = { { [1] = 250 }, { [5] = 500 }, { [10] = 1000 } },
    [2] = { { [1] = 500 }, { [5] = 750 }, { [10] = 1500 } },
    [3] = { { [1] = 750 }, { [5] = 1000 }, { [10] = 2000 } },
    [4] = { { [1] = 1750 }, { [5] = 3000 } }
}

local Category = {}

Category.CategoryInfo = {
    DisplayName = EventInfo.DisplayName,
    RequiredEvent = "HalloweenEvent",
    HideFromMenu = true,

    BattlepassEXP = "HalloweenBattlepassEXP"
}

Category.Quests = {}

for tierIndex, quests in WAVE_QUESTS do
    local wave = WAVE_TIERS[tierIndex]

    for questIndex, parameters in quests do
        local goal, rewardAmount = next(parameters)
        local suffix = if goal == 1 then "" else "s"

        questCount += 1
        Category.Quests[`ReachWave{tierIndex}{questIndex}`] = {
            DisplayName = `Wave {wave} Conqueror #{questIndex}`,
            LayoutOrder = questIndex * 10 + tierIndex,

            Rewards = {
                { Asset = "CandyCorn", Amount = rewardAmount },
                { Asset = "HalloweenBattlepassEXP", Amount = 400 * questIndex }
            },

            Objectives = {
                FinishMap = {
                    Type = "FinishMap",
                    Description = `Reach wave {wave} in Soul Furnace $Goal time{suffix}`,
                    Goal = goal,

                    Conditions = {
                        { CheckType = "Equals", ValueName = "Gamemode", Value = "SoulFurnace" },
                        { CheckType = "Equals", ValueName = "MapName", Value = "SoulFurnace" },
                        { CheckType = "AtLeast", ValueName = "Wave", Value = wave }
                    }
                }
            }
        }
    end
end

Category.Quests.CompleteAll = {
    DisplayName = `Complete {EventInfo.DisplayName}`,
    Special = true,
    LayoutOrder = 1000,

    Objectives = {
        ClaimQuest = {
            Type = "ClaimQuest",
            Description = `Complete $Goal non-daily {EventInfo.DisplayName} quests`,

            Goal = questCount,

            Conditions = {
                { CheckType = "Equals", Value = "HalloweenEvent", ValueName = "QuestCategory" }
            }
        }
    },

    Rewards = {
        { Asset = "CandyCorn", Amount = 2000 },
        { Asset = "HalloweenBattlepassEXP", Amount = 1600 }
    }
}

return Category
