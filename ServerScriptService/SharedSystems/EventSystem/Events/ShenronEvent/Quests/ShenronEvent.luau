local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"):WaitForChild("Table"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Dragon's Wish",
    RequiredEvent = script.Name,
    HideFromMenu = true,

    Repeatable = false,
    DataRequired = true,

    MinorRewards = {
        [1] = {
            { Asset = "EventCoin", Amount = 10 },
            { Asset = "TraitReroll", Amount = 1 }
        },
        [2] = {
            { Asset = "EventCoin", Amount = 10 },
            { Asset = "EquipmentReroll", Amount = 1 }
        }
    }
}

Category.Quests = {
    -- Chapter 1
    C1Q1 = {
        DisplayName = "Quest #1",
        Chapter = 1,
        LayoutOrder = 11,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $Goal Daily $Challenge",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Challenge" }
                }
            }
        }
    },
    C1Q2 = {
        DisplayName = "Quest #2",
        Chapter = 1,
        LayoutOrder = 12,

        Objectives = {
            ScavengerHunt = {
                Type = "ScavengerHunt",
                Description = "Find Wish Orb I in $StoryWestCity",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "WishOrb1" },
                    { CheckType = "Equals", ValueName = "MapName", Value = "WestCity" }
                }
            }
        }
    },
    C1Q3 = {
        DisplayName = "Quest #3",
        Chapter = 1,
        LayoutOrder = 13,

        Objectives = {
            OwnAsset = {
                Type = "OwnAsset",
                Description = `Obtain any $Category_DBZCategory unit`,
                AssetType = "Unit",
                Goal = 1,

                Conditions = {
                    { CheckType = "AnyOf", ValueName = "Tags", Value = "DBZCategory" }
                }
            }
        }
    },
    C1Q4 = {
        DisplayName = "Quest #4",
        Chapter = 1,
        LayoutOrder = 14,

        Objectives = {
            GuessThatUnit = {
                Type = "GuessThatUnit",
                Description = "Win $Goal game of $Event_GuessUnitEvent",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true }
                }
            }
        }
    },
    C1Q5 = {
        DisplayName = "Quest #5",
        Chapter = 1,
        LayoutOrder = 15,

        Objectives = {
            ObtainAsset = {
                Type = "ObtainAsset",
                Description = "Obtain $Goal Equipment",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetType", Value = "Equipment" }
                }
            }
        }
    },
    C1Q6 = {
        DisplayName = "Quest #6",
        Chapter = 1,
        LayoutOrder = 16,

        Objectives = {
            ClaimQuest = {
                Type = "ClaimQuest",
                Description = "Complete and claim $Goal quests (any)",

                Goal = 3
            }
        }
    },
    C1Q7 = {
        DisplayName = "Quest #7",
        Chapter = 1,
        LayoutOrder = 17,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any act of $StoryWestCity on Hard mode",

                Goal = 5,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "MapName", Value = "WestCity" },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Story" },
                    { CheckType = "Equals", ValueName = "Difficulty", Value = "Hard" }
                }
            }
        }
    },

    -- Chapter 2
    C2Q1 = {
        DisplayName = "Quest #1",
        Chapter = 2,
        LayoutOrder = 21,

        Objectives = {
            Summon = {
                Type = "Summon",
                Description = "Summon $Goal times on any banner",

                Goal = 50
            }
        }
    },
    C2Q2 = {
        DisplayName = "Quest #2",
        Chapter = 2,
        LayoutOrder = 22,

        Objectives = {
            ExpeditionNodeCompleted = {
                Type = "ExpeditionNodeCompleted",
                Description = "Complete $Goal $NodeType nodes ($Gamemode_Expedition)",

                Goal = 3,

                Conditions = {
                    { CheckType = "Equals", ValueName = "NodeType", Value = "Encounter" }
                }
            }
        }
    },
    C2Q3 = {
        DisplayName = "Quest #3",
        Chapter = 2,
        LayoutOrder = 23,

        Objectives = {
            ClaimQuest = {
                Type = "ClaimQuest",
                Description = `Complete and claim $DailyCompleteAll $Goal time`,
                AssetType = "Unit",
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "QuestName", Value = "CompleteAll" }
                }
            }
        }
    },
    C2Q4 = {
        DisplayName = "Quest #4",
        Chapter = 2,
        LayoutOrder = 24,

        Objectives = {
            ClearWave = {
                Type = "ClearWave",
                Description = "Clear Wave $Wave of any $Infinite",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = 50, ValueName = "Wave" }
                }
            }
        }
    },
    C2Q5 = {
        DisplayName = "Quest #5",
        Chapter = 2,
        LayoutOrder = 25,

        Objectives = {
            ObtainAsset = {
                Type = "ObtainAsset",
                Description = "Obtain $Goal $SubType Equipment",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetType", Value = "Equipment" },
                    { CheckType = "Equals", ValueName = "SubType", Value = "Unit" }
                }
            }
        }
    },
    C2Q6 = {
        DisplayName = "Quest #6",
        Chapter = 2,
        LayoutOrder = 26,

        Objectives = {
            GuessThatUnit = {
                Type = "GuessThatUnit",
                Description = "Win $Goal game of $Event_GuessUnitEvent",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true }
                }
            }
        }
    },
    C2Q7 = {
        DisplayName = "Quest #7",
        Chapter = 2,
        LayoutOrder = 27,

        Objectives = {
            UnitAttack = {
                Type = "UnitAttack",
                Description = "Have any unit $FollowUpAttack $Goal times",

                Goal = 100,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AttackType", Value = "FollowUp" }
                }
            }
        }
    },

    -- Chapter 3
    C3Q1 = {
        DisplayName = "Quest #1",
        Chapter = 3,
        LayoutOrder = 31,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $Goal stages with any $Category_DBZCategory unit equipped",

                Goal = 3,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "AnyOf", ValueName = "UnitTags", Value = "DBZCategory" }
                }
            }
        }
    },
    C3Q2 = {
        DisplayName = "Quest #2",
        Chapter = 3,
        LayoutOrder = 32,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any $Challenge $Goal times",

                Goal = 3,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Challenge" }
                }
            }
        }
    },
    C3Q3 = {
        DisplayName = "Quest #3",
        Chapter = 3,
        LayoutOrder = 33,

        Objectives = {
            RollEquipmentStat = {
                Type = "RollEquipmentStat",
                Description = "Reroll any equipment $Goal times",

                Goal = 3
            }
        }
    },
    C3Q4 = {
        DisplayName = "Quest #4",
        Chapter = 3,
        LayoutOrder = 34,

        Objectives = {
            SpendAsset = {
                Type = "SpendAsset",
                Description = "Spend $Goal $Gold",

                Goal = 50_000,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "Gold" }
                }
            }
        }
    },
    C3Q5 = {
        DisplayName = "Quest #5",
        Chapter = 3,
        LayoutOrder = 35,

        Objectives = {
            GuessThatUnit = {
                Type = "GuessThatUnit",
                Description = "Win $Goal game of $Event_GuessUnitEvent",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true }
                }
            }
        }
    },
    C3Q6 = {
        DisplayName = "Quest #6",
        Chapter = 3,
        LayoutOrder = 36,

        Objectives = {
            ScavengerHunt = {
                Type = "ScavengerHunt",
                Description = "Find Wish Orb III in $WestCity",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "WishOrb3" },
                    { CheckType = "Equals", ValueName = "MapName", Value = "WestCity" }
                }
            }
        }
    },
    C3Q7 = {
        DisplayName = "Quest #7",
        Chapter = 3,
        LayoutOrder = 37,

        Objectives = {
            OwnAsset = {
                Type = "OwnAsset",
                Description = `Obtain any $Category_DBZCategoryEquipment equipment`,
                AssetType = "Equipment",
                Goal = 1,

                Conditions = {
                    { CheckType = "AnyOf", ValueName = "Tags", Value = "DBZCategory" }
                }
            }
        }
    },

    -- Chapter 4
    C4Q1 = {
        DisplayName = "Quest #1",
        Chapter = 4,
        LayoutOrder = 41,

        Objectives = {
            GuessThatUnit = {
                Type = "GuessThatUnit",
                Description = "Win $Goal game of $Event_GuessUnitEvent on Hard mode",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Difficulty", Value = "Hard" }
                }
            }
        }
    },
    C4Q2 = {
        DisplayName = "Quest #2",
        Chapter = 4,
        LayoutOrder = 42,

        Objectives = {
            SpendAsset = {
                Type = "SpendAsset",
                Description = "Spend $Goal gems",

                Goal = 5_000,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "Gem" }
                }
            }
        }
    },
    C4Q3 = {
        DisplayName = "Quest #3",
        Chapter = 4,
        LayoutOrder = 43,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any regular $Challenge $Goal times",

                Goal = 5,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Challenge" },
                    { CheckType = "Equals", ValueName = "ChallengeType", Value = "Regular" }
                }
            }
        }
    },
    C4Q4 = {
        DisplayName = "Quest #4",
        Chapter = 4,
        LayoutOrder = 44,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any $WestCity stage $Goal times",

                Goal = 5,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "MapName", Value = "WestCity" }
                }
            }
        }
    },
    C4Q5 = {
        DisplayName = "Quest #5",
        Chapter = 4,
        LayoutOrder = 45,

        Objectives = {
            ExpeditionNodeCompleted = {
                Type = "ExpeditionNodeCompleted",
                Description = "Complete $Goal $NodeType nodes ($Gamemode_Expedition)",

                Goal = 3,

                Conditions = {
                    { CheckType = "Equals", ValueName = "NodeType", Value = "Encounter" }
                }
            }
        }
    },
    C4Q6 = {
        DisplayName = "Quest #6",
        Chapter = 4,
        LayoutOrder = 46,

        Objectives = {
            UnitAttack = {
                Type = "UnitAttack",
                Description = "Have any unit $FollowUpAttack $Goal times",

                Goal = 200,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AttackType", Value = "FollowUp" }
                }
            }
        }
    },
    C4Q7 = {
        DisplayName = "Quest #7",
        Chapter = 4,
        LayoutOrder = 47,

        Objectives = {
            ClearWave = {
                Type = "ClearWave",
                Description = "Complete $Goal total waves in any $Infinite",

                Goal = 250,

                Conditions = {
                    { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" }
                }
            }
        }
    },

    -- Chapter 5
    C5Q1 = {
        DisplayName = "Quest #1",
        Chapter = 5,
        LayoutOrder = 51,

        Objectives = {
            GuessThatUnit = {
                Type = "GuessThatUnit",
                Description = "Win $Goal game of $Event_GuessUnitEvent on Hard mode",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Difficulty", Value = "Hard" }
                }
            }
        }
    },
    C5Q2 = {
        DisplayName = "Quest #2",
        Chapter = 5,
        LayoutOrder = 52,

        Objectives = {
            ExpeditionNodeCompleted = {
                Type = "ExpeditionNodeCompleted",
                Description = "Complete the $WestCityExpedition $NodeType node ($Gamemode_Expedition)",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "MapName", Value = "WestCityExpedition" },
                    { CheckType = "Equals", ValueName = "NodeType", Value = "Boss" }
                }
            }
        }
    },
    C5Q3 = {
        DisplayName = "Quest #3",
        Chapter = 5,
        LayoutOrder = 53,

        Objectives = {
            RollTrait = {
                Type = "RollTrait",
                Description = "Roll $Goal traits",

                Goal = 10
            }
        }
    },
    C5Q4 = {
        DisplayName = "Quest #4",
        Chapter = 5,
        LayoutOrder = 54,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $Goal Daily $Challenge",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Challenge" }
                }
            }
        }
    },
    C5Q5 = {
        DisplayName = "Quest #5",
        Chapter = 5,
        LayoutOrder = 55,

        Objectives = {
            ExpeditionNodeCompleted = {
                Type = "ExpeditionNodeCompleted",
                Description = "Complete $Goal $NodeType nodes ($Gamemode_Expedition)",

                Goal = 3,

                Conditions = {
                    { CheckType = "Equals", ValueName = "NodeType", Value = "Encounter" }
                }
            }
        }
    },
    C5Q6 = {
        DisplayName = "Quest #6",
        Chapter = 5,
        LayoutOrder = 56,

        Objectives = {
            OwnAsset = {
                Type = "OwnAsset",
                Description = `Evolve any $Category_DBZCategory unit`,
                AssetType = "Unit",
                Goal = 1,

                Conditions = {
                    { CheckType = "AnyOf", ValueName = "Tags", Value = "DBZCategory" },
                    { CheckType = "Equals", ValueName = "IsEvolved", Value = true }
                }
            }
        }
    },
    C5Q7 = {
        DisplayName = "Quest #7",
        Chapter = 5,
        LayoutOrder = 57,

        Objectives = {
            ExpeditionEncounter = {
                Type = "ExpeditionEncounter",
                Description = `Encounter $Trunks in $WestCityExpedition Encounter nodes`,
                AssetType = "Unit",
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Encounter", Value = "Trunks" }
                }
            }
        }
    },

    -- Chapter 6
    C6Q1 = {
        DisplayName = "Quest #1",
        Chapter = 6,
        LayoutOrder = 61,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $MasteryWestCity $Goal times",

                Goal = 5,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "MapName", Value = "WestCity" }
                }
            }
        }
    },
    C6Q2 = {
        DisplayName = "Quest #2",
        Chapter = 6,
        LayoutOrder = 62,

        Objectives = {
            BossBountyClear = {
                Type = "BossBountyClear",
                Description = "Complete $Goal boss bounties ($Event_BossBountyEvent)",

                Goal = 3
            }
        }
    },
    C6Q3 = {
        DisplayName = "Quest #3",
        Chapter = 6,
        LayoutOrder = 63,

        Objectives = {
            OwnAsset = {
                Type = "OwnAsset",
                Description = `Obtain $Trunks from the $WestCityExpedition Encounter node`,
                AssetType = "Unit",
                Goal = 1,

                Conditions = {
                    { CheckType = "AnyOf", ValueName = "Asset", Value = { "Trunks", "TrunksEVO" } }
                }
            }
        }
    },
    C6Q4 = {
        DisplayName = "Quest #4",
        Chapter = 6,
        LayoutOrder = 64,

        Objectives = {
            ScavengerHunt = {
                Type = "ScavengerHunt",
                Description = "Find Wish Orb VI in $WestCity",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "WishOrb6" },
                    { CheckType = "Equals", ValueName = "MapName", Value = "WestCity" }
                }
            }
        }
    },
    C6Q5 = {
        DisplayName = "Quest #5",
        Chapter = 6,
        LayoutOrder = 65,

        Objectives = {
            GuessThatUnit = {
                Type = "GuessThatUnit",
                Description = "Win $Goal game of $Event_GuessUnitEvent on Hard mode",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Difficulty", Value = "Hard" }
                }
            }
        }
    },
    C6Q6 = {
        DisplayName = "Quest #6",
        Chapter = 6,
        LayoutOrder = 66,

        Objectives = {
            SpendAsset = {
                Type = "SpendAsset",
                Description = "Spend $Goal $Gold",

                Goal = 10_000,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "Gold" }
                }
            }
        }
    },
    C6Q7 = {
        DisplayName = "Quest #7",
        Chapter = 6,
        LayoutOrder = 67,

        Objectives = {
            ObtainAsset = {
                Type = "ObtainAsset",
                Description = "Obtain $Goal Equipment",

                Goal = 3,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetType", Value = "Equipment" }
                }
            }
        }
    },

    -- Chapter 7
    C7Q1 = {
        DisplayName = "Quest #1",
        Chapter = 7,
        LayoutOrder = 71,

        Objectives = {
            SpendAsset = {
                Type = "SpendAsset",
                Description = "Spend $Goal gems",

                Goal = 5_000,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "Gem" }
                }
            }
        }
    },
    C7Q2 = {
        DisplayName = "Quest #2",
        Chapter = 7,
        LayoutOrder = 72,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete Floor $Floor of $TowerOfGod",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "TowerOfGod" },
                    { CheckType = "AtLeast", ValueName = "Floor", Value = 50 }
                }
            }
        }
    },
    C7Q3 = {
        DisplayName = "Quest #3",
        Chapter = 7,
        LayoutOrder = 73,

        Objectives = {
            OwnAsset = {
                Type = "OwnAsset",
                Description = `Obtain $Goal $Category_DBZCategoryEquipment equipment`,
                AssetType = "Equipment",
                Goal = 5,

                Conditions = {
                    { CheckType = "AnyOf", ValueName = "Tags", Value = "DBZCategory" }
                }
            }
        }
    },
    C7Q4 = {
        DisplayName = "Quest #4",
        Chapter = 7,
        LayoutOrder = 74,

        Objectives = {
            OwnExpeditionBuilding = {
                Type = "OwnExpeditionBuilding",
                Description = "Own $Goal Level $Upgrade buildings at the $Area_Expedition",

                Goal = 3,

                Conditions = {
                    { CheckType = "AtLeast", ValueName = "Upgrade", Value = 3 }
                }
            }
        }
    },
    C7Q5 = {
        DisplayName = "Quest #5",
        Chapter = 7,
        LayoutOrder = 75,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any regular $Challenge $Goal times",

                Goal = 6,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Challenge" },
                    { CheckType = "Equals", ValueName = "ChallengeType", Value = "Regular" }
                }
            }
        }
    },
    C7Q6 = {
        DisplayName = "Quest #6",
        Chapter = 7,
        LayoutOrder = 76,

        Objectives = {
            OwnAsset = {
                Type = "OwnAsset",
                Description = `Obtain $Gohan from the $ExpeditionWestCityExpedition questline`,
                AssetType = "Unit",
                Goal = 1,

                Conditions = {
                    { CheckType = "AnyOf", ValueName = "Asset", Value = { "Gohan", "GohanEVO" } }
                }
            }
        }
    },
    C7Q7 = {
        DisplayName = "Quest #7",
        Chapter = 7,
        LayoutOrder = 77,

        Objectives = {
            OwnAsset = {
                Type = "OwnAsset",
                Description = `Obtain $GohanEVO by evolving $Gohan`,
                AssetType = "Unit",
                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Asset", Value = "GohanEVO" }
                }
            }
        }
    }
}

function Category.UpdateQuests()
    local chapterQuests = {}
    local minorRewardIndex = 1

    for questId, questInfo in Category.Quests do
        local chapter = questInfo.Chapter
        assert(chapter, `Quest {questId} is missing a chapter value`)

        chapterQuests[chapter] = chapterQuests[chapter] or {}
        table.insert(chapterQuests[chapter], questId)
    end

    for chapter, questIds in chapterQuests do
        table.sort(questIds)

        for index, questId in questIds do
            local questInfo = Category.Quests[questId]
            -- Add Display Name
            questInfo.DisplayName = `Chapter #{chapter} Quest #{index}`
            -- Add Minor Rewards
            questInfo.Rewards =
                TableUtils.Extend(Category.CategoryInfo.MinorRewards[minorRewardIndex], questInfo.Rewards or {})
            minorRewardIndex = minorRewardIndex % 2 + 1
        end
    end
end
task.spawn(Category.UpdateQuests)

return Category
