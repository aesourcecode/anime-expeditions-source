local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maps = require(Shared:WaitForChild("Information"):WaitForChild("Maps"))

local BountyBoard = {}

BountyBoard.CategoryInfo = {
    DisplayName = "Bounty Board",
    RequiredEvent = "BountyBoard",
    HideFromMenu = true,

    Repeatable = false,
    DataRequired = true,

    MaxQuests = 5,
    ResetTime = 60 * 60 * 24,
    ResetTimeCompletionLimit = 10,
    Fill = true,

    Rarities = {
        Rare = {
            Weight = 40
        },
        Epic = {
            Weight = 30
        },
        Legendary = {
            Weight = 20
        },
        Mythic = {
            Weight = 10
        }
    }
}

BountyBoard.Quests = {}

local orderedStoryMaps = Maps:GetOrderedMaps("Story")
local orderedRaidMaps = Maps:GetOrderedMaps("Raid")
local _orderedMasteryMaps = Maps:GetOrderedMaps("Mastery")
local orderedRarities = {
    "Rare",
    "Epic",
    "Legendary",
    "Mythic"
}

-- Store all possible objectives to be put into quests, MinRarity meaning bounty's rarity
-- will have to be atleast this rarity, so it increases difficulty Quests are
-- automatically built out, assigned x random objectives according to the bounty's rarity
local objectives = {}

-- // Story / Infinite / Mastery
for mapIndex, mapName in orderedStoryMaps do
    table.insert(objectives, {
        Objective = {
            Type = "FinishMap",
            Description = `Complete $Story{mapName} on Hard difficulty`,
            Goal = 1,

            Conditions = {
                { CheckType = "Equals", Value = "Story", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" },
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" }
            }
        }
    })

    for index, wave in { 15, 30, 45, 60 } do
        local rarity = orderedRarities[index]
        table.insert(objectives, {
            MinRarity = rarity,
            Objective = {
                Type = "ClearWave",
                Description = `Clear Wave $Wave of $Infinite{mapName}`,
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                    { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" },
                    { CheckType = "Equals", Value = wave, ValueName = "Wave" }
                }
            }
        })
    end
end

-- // Raid
for mapIndex, mapName in orderedRaidMaps do
    local orderedActs = Maps:GetOrderedActs("Raid", mapName)
    for act = #orderedActs, 1, -1 do
        local actName = orderedActs[act]
        local rarity = orderedRarities[#orderedRarities - (#orderedActs - act)]
        table.insert(objectives, {
            MinRarity = rarity,
            Objective = {
                Type = "FinishMap",
                Description = `Complete {actName} of $Raid{mapName}`,
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", Value = "Raid", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                    { CheckType = "Equals", Value = actName, ValueName = "ActName" },
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" }
                }
            }
        })
    end
end

-- // Challenges
for index, goal in { 1, 2, 3, 5 } do -- Changed to Regular only
    table.insert(objectives, {
        MinRarity = orderedRarities[index],
        Objective = {
            Type = "FinishMap",
            Description = "Complete any Regular $Challenge $Goal times",

            Goal = goal,

            Conditions = {
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                { CheckType = "Equals", Value = "Challenge", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = "Regular", ValueName = "ChallengeType" }
            }
        }
    })
end

-- // Basic Goal Objectives
for index, goal in { 100, 250, 500, 1000 } do
    table.insert(objectives, {
        MinRarity = orderedRarities[index],
        Objective = {
            Type = "Summon",
            Description = "Summon $Goal times",

            Goal = goal,

            Conditions = {}
        }
    })
end

-- // Build Quest tables
local rand = Random.new(6767)
local objectiveCountRange = {
    Rare = NumberRange.new(1, 1),
    Epic = NumberRange.new(1, 2),
    Legendary = NumberRange.new(2, 2),
    Mythic = NumberRange.new(2, 3)
}
local questsPerRarity = 10

local rarityRewards = {
    Rare = {
        { Asset = "EventCoin", Amount = 10 }
    },
    Epic = {
        { Asset = "EventCoin", Amount = 30 }
    },
    Legendary = {
        { Asset = "EventCoin", Amount = 50 }
    },
    Mythic = {
        { Asset = "EventCoin", Amount = 70 }
    }
}

local function checkEligible(entry: {}, rarity: string): boolean
    if not entry.MinRarity then
        return true
    end
    return table.find(orderedRarities, rarity) >= table.find(orderedRarities, entry.MinRarity)
end

local function pickObjectives(eligible: {}, count: number): {}
    local pool = table.clone(eligible)
    local chosen = {}
    for _ = 1, math.min(count, #pool) do
        local index = rand:NextInteger(1, #pool)
        table.insert(chosen, table.remove(pool, index))
    end
    return chosen
end

local function getCombinations(chosen: {}): string
    local ids = {}
    for _, entry in chosen do
        table.insert(ids, tostring(entry))
    end
    table.sort(ids)
    return table.concat(ids, `|`)
end

for _, rarity in orderedRarities do
    local eligible = {}
    for _, entry in objectives do
        if checkEligible(entry, rarity) then
            table.insert(eligible, entry)
        end
    end

    local range = objectiveCountRange[rarity] or NumberRange.new(1, 1)
    local combinations = {}
    local questCount = 0
    local attempts = 0
    local maxAttempts = questsPerRarity * 2

    while questCount < questsPerRarity and attempts < maxAttempts do
        attempts += 1

        local count = rand:NextInteger(range.Min, range.Max)
        local chosen = pickObjectives(eligible, count)
        if #chosen == 0 then
            continue
        end

        -- Attempt to cancel if objectives combination is already used
        local combo = getCombinations(chosen)
        if combinations[combo] then
            continue
        end
        combinations[combo] = true

        questCount += 1
        local questObjectives = {}
        for objIndex, entry in chosen do
            questObjectives[`Objective{objIndex}`] = entry.Objective
        end

        BountyBoard.Quests[`{rarity}{questCount}`] = {
            DisplayName = `{rarity} Bounty #{questCount}`,
            Rarity = rarity,
            Objectives = questObjectives,
            Rewards = rarityRewards[rarity] or {}
        }
    end
end

return BountyBoard
