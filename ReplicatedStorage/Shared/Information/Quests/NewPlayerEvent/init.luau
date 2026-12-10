local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"):WaitForChild("Table"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Beginner's Path",
    RequiredEvent = "NewPlayerEvent",
    HideFromMenu = true,

    ChapterRewards = {
        [1] = {
            { Asset = "BeginnerTicket", Amount = 25 },
            { Asset = "SpriteGrey", Amount = 25 }
        },
        [2] = {
            { Asset = "BeginnerTicket", Amount = 25 },
            { Asset = "SpriteGrey", Amount = 25 }
        },
        [3] = {
            { Asset = "Gem", Amount = 1500 },
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "NimbusCloud", Amount = 1 }
        },
        [4] = {
            { Asset = "Gem", Amount = 1500 },
            { Asset = "TraitReroll", Amount = 5 }
        },
        [5] = {
            { Asset = "Gem", Amount = 2500 },
            { Asset = "TraitReroll", Amount = 10 }
        }
    },
    MinorRewards = {
        [1] = {
            { Asset = "Gold", Amount = 100 },
            { Asset = "Gem", Amount = 50 },
            { Asset = "StatReroll", Amount = 1 }
        },
        [2] = {
            { Asset = "Gold", Amount = 100 },
            { Asset = "Gem", Amount = 50 },
            { Asset = "StatLock", Amount = 1 }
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
            Summon = {
                Type = "Summon",
                Description = "Summon $Goal units from any banner",

                Goal = 10
            }
        },
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "SummonBanner" }
        },

        Rewards = {
            { Asset = "Senku", Amount = 1 }
        }
    },
    C1Q2 = {
        DisplayName = "Quest #2",
        Chapter = 1,
        LayoutOrder = 12,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $ActName of $StorySchoolGrounds",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Story" },
                    { CheckType = "Equals", ValueName = "MapName", Value = "SchoolGrounds" },
                    { CheckType = "Equals", ValueName = "ActName", Value = "Act 1" }
                }
            }
        },
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "EnterGamemode", "Story", "SchoolGrounds", "Act 1" }
        },

        Rewards = {}
    },
    C1Q3 = {
        DisplayName = "Quest #3",
        Chapter = 1,
        LayoutOrder = 13,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $ActName of $StorySchoolGrounds",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Story" },
                    { CheckType = "Equals", ValueName = "MapName", Value = "SchoolGrounds" },
                    { CheckType = "Equals", ValueName = "ActName", Value = "Act 5" }
                }
            }
        },
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "EnterGamemode", "Story", "SchoolGrounds", "Act 5" }
        },

        Rewards = {
            { Asset = "Kunai", Amount = 1 }
        }
    },
    C1Q4 = {
        DisplayName = "Quest #4",
        Chapter = 1,
        LayoutOrder = 14,

        Objectives = {
            EquipEquipment = {
                Type = "EquipEquipment",
                Description = "Equip any piece of Equipment",

                Goal = 1
            }
        },
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "EquipEquipment" }
        },

        Rewards = {}
    },
    C1Q5 = {
        DisplayName = "Quest #5",
        Chapter = 1,
        LayoutOrder = 15,

        Objectives = {
            FeedUnitXP = {
                Type = "FeedUnitXP",
                Description = "Feed $Goal XP to any unit",

                Goal = 100
            }
        },
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "FeedUnit" }
        },

        Rewards = {}
    },

    -- Chapter 2
    C2Q1 = {
        DisplayName = "Quest #1",
        Chapter = 2,
        LayoutOrder = 21,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $ActName of $StoryFlowerForest",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Story" },
                    { CheckType = "Equals", ValueName = "MapName", Value = "FlowerForest" },
                    { CheckType = "Equals", ValueName = "ActName", Value = "Act 5" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Story", "FlowerForest", "Act 5" }
        },

        Rewards = {}
    },
    C2Q2 = {
        DisplayName = "Quest #2",
        Chapter = 2,
        LayoutOrder = 22,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete any $Story stage on Hard mode",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Story" },
                    { CheckType = "Equals", ValueName = "Difficulty", Value = "Hard" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Story" }
        },

        Rewards = {}
    },
    C2Q3 = {
        DisplayName = "Quest #3",
        Chapter = 2,
        LayoutOrder = 23,

        Objectives = {
            RollTrait = {
                Type = "RollTrait",
                Description = "Roll $Goal trait at the $Area_TraitReroll area",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "TraitReroll" }
        },

        Rewards = {}
    },
    C2Q4 = {
        DisplayName = "Quest #4",
        Chapter = 2,
        LayoutOrder = 24,

        Objectives = {
            RollStat = {
                Type = "RollStat",
                Description = "Roll $Goal stat potential at the $Area_StatReroll area",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "StatReroll" }
        },

        Rewards = {}
    },
    C2Q5 = {
        DisplayName = "Quest #5",
        Chapter = 2,
        LayoutOrder = 25,

        Objectives = {
            ClaimIndexReward = {
                Type = "ClaimIndexReward",
                Description = "Claim any reward at the $Area_Index",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Index" }
        },

        Rewards = {}
    },
    C2Q6 = {
        DisplayName = "Quest #6",
        Chapter = 2,
        LayoutOrder = 26,

        Objectives = {
            ClaimQuest = {
                Type = "ClaimQuest",
                Description = "Claim any achievement",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsAchievement", Value = true }
                }
            }
        },
        Guide = {
            Action = "ToggleMenu",
            Arguments = { "Achievements" }
        },

        Rewards = {}
    },

    -- Chapter 3
    C3Q1 = {
        DisplayName = "Quest #1",
        Chapter = 3,
        LayoutOrder = 31,

        Objectives = {
            Summon = {
                Type = "Summon",
                Description = "Summon $Goal times on the $Banner_NewPlayerEvent",

                Goal = 10,

                Conditions = {
                    { CheckType = "Equals", ValueName = "BannerID", Value = "NewPlayerEvent" }
                }
            }
        },
        Guide = {
            Action = "ViewSummonBanner",
            Arguments = { "NewPlayerEvent", { "NewPlayerEvent" } }
        },

        Rewards = {}
    },
    C3Q2 = {
        DisplayName = "Quest #2",
        Chapter = 3,
        LayoutOrder = 32,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $ActName of $StoryDressrosa",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Story" },
                    { CheckType = "Equals", ValueName = "MapName", Value = "Dressrosa" },
                    { CheckType = "Equals", ValueName = "ActName", Value = "Act 1" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Story", "Dressrosa", "Act 1" }
        },

        Rewards = {}
    },
    C3Q3 = {
        DisplayName = "Quest #3",
        Chapter = 3,
        LayoutOrder = 33,

        Objectives = {
            ClaimQuest = {
                Type = "ClaimQuest",
                Description = "Complete $Goal Star Missions",

                Goal = 15,

                Conditions = {
                    { CheckType = "Equals", ValueName = "QuestCategory", Value = "Star" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Story" }
        },

        Rewards = {}
    },
    C3Q4 = {
        DisplayName = "Quest #4",
        Chapter = 3,
        LayoutOrder = 34,

        Objectives = {
            ClaimLevelMilestone = {
                Type = "ClaimLevelMilestone",
                Description = "Claim any level milestone reward at the $Area_LevelMilestones",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "LevelMilestones" }
        },

        Rewards = {}
    },
    C3Q5 = {
        DisplayName = "Quest #5",
        Chapter = 3,
        LayoutOrder = 35,

        Objectives = {
            LevelUnit = {
                Type = "LevelUnit",
                Description = "Level any unit to level $Level",

                Goal = 1,

                Conditions = {
                    { CheckType = "AtLeast", ValueName = "Level", Value = 10 }
                }
            }
        },
        Guide = {
            Action = "ToggleMenu",
            Arguments = { "UnitInventory" }
        },

        Rewards = {}
    },

    -- Chapter 4
    C4Q1 = {
        DisplayName = "Quest #1",
        Chapter = 4,
        LayoutOrder = 41,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Participate in $Goal $Tournament",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Tournament" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Tournament" }
        },

        Rewards = {}
    },
    C4Q2 = {
        DisplayName = "Quest #2",
        Chapter = 4,
        LayoutOrder = 42,

        Objectives = {
            RollStat = {
                Type = "RollStat",
                Description = "Roll $Goal A Grade or higher stat potential at the $Area_StatReroll area",

                Goal = 1,

                Conditions = {
                    { CheckType = "AtMost", ValueName = "GradeOrder", Value = 7 }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "StatReroll" }
        },

        Rewards = {}
    },
    C4Q3 = {
        DisplayName = "Quest #3",
        Chapter = 4,
        LayoutOrder = 43,

        Objectives = {
            ShopPurchase = {
                Type = "ShopPurchase",
                Description = "Purchase $Goal items from the Gold Shop",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "DataKey", Value = "GoldShop" }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "GoldShop" }
        },

        Rewards = {}
    },
    C4Q4 = {
        DisplayName = "Quest #4",
        Chapter = 4,
        LayoutOrder = 44,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $Goal $Challenge",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Challenge" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Challenge" }
        },

        Rewards = {}
    },
    C4Q5 = {
        DisplayName = "Quest #5",
        Chapter = 4,
        LayoutOrder = 45,

        Objectives = {
            LevelUnit = {
                Type = "LevelUnit",
                Description = "Level any unit to level $Level",

                Goal = 1,

                Conditions = {
                    { CheckType = "AtLeast", ValueName = "Level", Value = 25 }
                }
            }
        },
        Guide = {
            Action = "ToggleMenu",
            Arguments = { "UnitInventory" }
        },

        Rewards = {}
    },

    -- Chapter 5
    C5Q1 = {
        DisplayName = "Quest #1",
        Chapter = 5,
        LayoutOrder = 51,

        Objectives = {
            RollTrait = {
                Type = "RollTrait",
                Description = "Roll $Goal Legendary trait at the $Area_TraitReroll area",

                Goal = 1,

                Conditions = {
                    { CheckType = "AtLeast", ValueName = "RarityOrder", Value = 3 }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "TraitReroll" }
        },

        Rewards = {}
    },
    C5Q2 = {
        DisplayName = "Quest #2",
        Chapter = 5,
        LayoutOrder = 52,

        Objectives = {
            TransferStat = {
                Type = "TransferStat",
                Description = "Transfer $Goal stat potential at the $Area_StatReroll area",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "StatReroll" }
        },

        Rewards = {}
    },
    C5Q3 = {
        DisplayName = "Quest #3",
        Chapter = 5,
        LayoutOrder = 53,

        Objectives = {
            LevelUnit = {
                Type = "LevelUnit",
                Description = "Level any unit to level $Level",

                Goal = 1,

                Conditions = {
                    { CheckType = "AtLeast", ValueName = "Level", Value = 40 }
                }
            }
        },
        Guide = {
            Action = "ToggleMenu",
            Arguments = { "UnitInventory" }
        },

        Rewards = {}
    },
    C5Q4 = {
        DisplayName = "Quest #4",
        Chapter = 5,
        LayoutOrder = 54,

        Objectives = {
            EvolveUnit = {
                Type = "EvolveUnit",
                Description = "Evolve $Goal unit",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Evolve" }
        },

        Rewards = {}
    },
    C5Q5 = {
        DisplayName = "Quest #5",
        Chapter = 5,
        LayoutOrder = 55,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete $Goal $Raid",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "IsVictory", Value = true },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Raid" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Raid" }
        },

        Rewards = {}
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
            -- Add Minor Rewards
            questInfo.Rewards =
                TableUtils.Extend(Category.CategoryInfo.MinorRewards[minorRewardIndex], questInfo.Rewards or {})
            minorRewardIndex = minorRewardIndex % 2 + 1
        end

        -- Add chapter completion quest
        Category.Quests[`Chapter{chapter}`] = {
            DisplayName = `Chapter {chapter}`,
            Chapter = chapter,
            LayoutOrder = chapter * 10 + #questIds + 1,

            Objectives = {
                ClaimQuest = {
                    Type = "ClaimQuest",
                    Description = `Complete all $Goal Chapter {chapter} quests`,

                    Goal = #questIds,

                    Conditions = {
                        { CheckType = "AnyOf", ValueName = "QuestName", Value = questIds },
                        { CheckType = "Equals", ValueName = "QuestCategory", Value = script.Name }
                    }
                }
            },

            Rewards = Category.CategoryInfo.ChapterRewards[chapter]
        }
        table.insert(questIds, `Chapter{chapter}`)

        -- Add prerequisites
        if chapter ~= 1 then
            for index, questId in questIds do
                local questInfo = Category.Quests[questId]
                questInfo.Prerequisites = { `Chapter{chapter - 1}` }
            end
        end
    end
end
task.spawn(Category.UpdateQuests)

return Category
