-- Kaiju Hunt: one hunt per merged monster rarity in Monster Clash. Everyone always has
-- all 4, a claimed hunt stays claimed until the board resets. Progress comes from the
-- KaijuEvent gamemode ("KaijuHunt" objective, fired when a merged monster is killed)
local Category = {}

local REWARD = "KaijuEventCurrency"

Category.CategoryInfo = {
    DisplayName = "Monster Hunt",
    RequiredEvent = "KaijuHunt",
    HideFromMenu = true,

    MaxQuests = 4, -- board slots shown on the Bounty Board page
    ResetTime = 60 * 60 * 6
}

local HUNTS = {
    { Rarity = "Rare", Goal = 4, Reward = 200 },
    { Rarity = "Epic", Goal = 3, Reward = 400 },
    { Rarity = "Legendary", Goal = 2, Reward = 600 },
    { Rarity = "Mythic", Goal = 1, Reward = 800 }
}

Category.Quests = {}

for index, hunt in HUNTS do
    Category.Quests[`{hunt.Rarity}Hunt`] = {
        DisplayName = `{hunt.Rarity} Monster Hunt`,
        Rarity = hunt.Rarity,
        LayoutOrder = index,
        Rewards = { { Asset = REWARD, Amount = hunt.Reward } },

        Objectives = {
            KaijuHunt = {
                Type = "KaijuHunt",
                Description = `Defeat $Goal {hunt.Rarity} merged monsters in $Event_KaijuEvent`,
                Goal = hunt.Goal,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Rarity", Value = hunt.Rarity }
                }
            }
        }
    }
end

return Category
