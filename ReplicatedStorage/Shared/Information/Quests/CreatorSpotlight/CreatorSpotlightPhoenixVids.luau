-- Archived 2026-10-28: PhoenixVids spotlight quests (4.x), replaced by Duckiez in 5.0.
local Category = {}

Category.CategoryInfo = {
    DisplayName = "Creator Spotlight",
    RequiredEvent = "CreatorSpotlight",
    HideFromMenu = true,
    DataRequired = true
}

Category.Quests = {}

-- Generate Quests
local Parameters = {
    Goals = { 15, 30, 45 },
    Rewards = {
        -- { { Asset = "EventCoin", Amount = 20} },
        { { Asset = "EventCoin", Amount = 40 } },
        { { Asset = "EventCoin", Amount = 100 } },
        { { Asset = "EventCoin", Amount = 200 }, { Asset = "PhoenixVidsTitle", Amount = 1 } } -- 45
    }
}
for index, goal in Parameters.Goals do
    local suffix = if goal == 1 then "" else "s"

    Category.Quests[`Quest{index}`] = {
        LayoutOrder = index,
        DisplayName = `Creator Spotlight Challenge #{index}`,
        Description = `Reach Wave {goal} in the limited-time event stage hand-picked by the featured creator!`,
        Rewards = Parameters.Rewards[index],

        Objectives = {
            FinishMap = {
                Type = "ClearWave",
                Description = `Clear Wave $Wave.`,
                Goal = 1,

                Conditions = {
                    { CheckType = "AtLeast", Value = goal, ValueName = "Wave" },
                    { CheckType = "Equals", Value = "Event", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = "CreatorSpotlight", ValueName = "EventId" }
                }
            }
        }
    }
end

local SubParameters = {
    Goals = { 100, 300, 500, 1000 },
    Rewards = {
        { { Asset = "TraitReroll", Amount = 5 }, { Asset = "EventCoin", Amount = 5 } },
        { { Asset = "TraitReroll", Amount = 15 }, { Asset = "EventCoin", Amount = 15 } },
        { { Asset = "TraitReroll", Amount = 25 }, { Asset = "EventCoin", Amount = 25 } },
        { { Asset = "TraitReroll", Amount = 30 }, { Asset = "EventCoin", Amount = 30 } }
    }
}

for index, goal in SubParameters.Goals do
    Category.Quests[`Quest{index}_Sub`] = {
        LayoutOrder = index * 10,
        DisplayName = `Creator Spotlight Sub-Challenge #{index}`,
        Description = `Clear {goal} waves in Creator Spotlight mode`,
        Rewards = SubParameters.Rewards[index],

        Objectives = {
            FinishMap = {
                Type = "ClearWave",
                Description = `Clear {goal} Creator Spotlight waves`,
                Goal = goal,

                Conditions = {
                    { CheckType = "Equals", Value = "Event", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = "CreatorSpotlight", ValueName = "EventId" }
                }
            }
        }
    }
end

return Category
