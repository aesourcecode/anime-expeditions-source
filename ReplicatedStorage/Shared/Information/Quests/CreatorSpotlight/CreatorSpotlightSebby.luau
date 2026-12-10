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
        { { Asset = "EventCoin", Amount = 200 }, { Asset = "SebbysBanner", Amount = 1 } }
    }
}
for index, goal in Parameters.Goals do
    local suffix = if goal == 1 then "" else "s"

    Category.Quests[`Quest{index}`] = {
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

return Category
