local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TableUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"):WaitForChild("Table"))

local Category = {}

Category.CategoryInfo = {
    DisplayName = "Expedition Guide",
    RequiredEvent = "ExpeditionGuideEvent",
    HideFromMenu = true,

    ChapterRewards = {
        [1] = {
            { Asset = "ExpeditionFuel", Amount = 5 },
            { Asset = "ExpeditionCoin", Amount = 1000 },
            { Asset = "Gem", Amount = 1000 }
        },
        [2] = {
            { Asset = "ExpeditionGeode", Amount = 10 },
            { Asset = "ExpeditionCoin", Amount = 1000 },
            { Asset = "Gem", Amount = 1000 }
        },
        [3] = {
            { Asset = "EquipmentScrap", Amount = 5, IsSpecial = true },
            { Asset = "ExpeditionCoin", Amount = 1000 },
            { Asset = "Gem", Amount = 1000 }
        }
    },
    MinorRewards = {
        [1] = {
            { Asset = "ExpeditionCoin", Amount = 50 },
            { Asset = "EquipmentReroll", Amount = 1 }
        },
        [2] = {
            { Asset = "ExpeditionCoin", Amount = 50 },
            { Asset = "EquipmentLock", Amount = 1 }
        }
    }
}

Category.Quests = {
    -- Chapter 1
    C1Q1 = {
        Chapter = 1,

        Objectives = {
            BuildExpeditionBuilding = {
                Type = "BuildExpeditionBuilding",
                Description = "Build the $ExpeditionBuilding_$BuildingName",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "BuildingName", Value = "ExpeditionCenter" }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "ExpeditionCenter" }
        }
    },
    C1Q2 = {
        Chapter = 1,

        Objectives = {
            ObtainAsset = {
                Type = "ObtainAsset",
                Description = "Collect $Goal $ExpeditionMaterial1",

                Goal = 100,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "ExpeditionMaterial1" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Expedition", "SchoolGroundsExpedition" }
        }
    },
    C1Q3 = {
        Chapter = 1,

        Objectives = {
            RollEquipmentStat = {
                Type = "RollEquipmentStat",
                Description = "Reroll any equipment's stats $Goal time at the $ExpeditionBuilding_Armory",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Armory" }
        }
    },
    C1Q4 = {
        Chapter = 1,

        Objectives = {
            BuildExpeditionBuilding = {
                Type = "BuildExpeditionBuilding",
                Description = "Build $Goal Expedition Buildings",

                Goal = 8
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Expedition" }
        }
    },
    C1Q5 = {
        Chapter = 1,

        Objectives = {
            Takedowns = {
                Type = "Takedowns",
                Description = "Defeat $Goal boss in $$Gamemode$MapName",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "MapName", Value = "SchoolGroundsExpedition" },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Expedition" },
                    { CheckType = "Equals", ValueName = "IsBoss", Value = true }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Expedition", "SchoolGroundsExpedition" }
        }
    },

    -- Chapter 2
    C2Q1 = {
        Chapter = 2,

        Objectives = {
            UpgradeExpeditionBuilding = {
                Type = "UpgradeExpeditionBuilding",
                Description = "Upgrade the $ExpeditionBuilding_$BuildingName to Level $Level",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "BuildingName", Value = "ExpeditionCenter" },
                    { CheckType = "AtLeast", ValueName = "Level", Value = 2 }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "ExpeditionCenter" }
        }
    },
    C2Q2 = {
        Chapter = 2,

        Objectives = {
            UseExpeditionFuel = {
                Type = "UseExpeditionFuel",
                Description = "Add $Goal $ExpeditionFuel (into $ExpeditionBuilding_GoldMine or $ExpeditionBuilding_ResourceDrill)",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "ResourceDrill" }
        }
    },
    C2Q3 = {
        Chapter = 2,

        Objectives = {
            AddUnitToTrainingGrounds = {
                Type = "AddUnitToTrainingGrounds",
                Description = "Assign $Goal unit(s) into the $ExpeditionBuilding_TrainingGrounds",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "TrainingGrounds" }
        }
    },
    C2Q4 = {
        Chapter = 2,

        Objectives = {
            UnlockExpeditionTreeUpgrade = {
                Type = "UnlockExpeditionTreeUpgrade",
                Description = "Unlock $Goal Upgrade Tree Upgrade at the $ExpeditionBuilding_ResearchLab",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "ResearchLab" }
        }
    },
    C2Q5 = {
        Chapter = 2,

        Objectives = {
            CraftAsset = {
                Type = "CraftAsset",
                Description = "Forge $Goal equipment at the $ExpeditionBuilding_Armory (Level 2)",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "CraftingStation", Value = "Armory Forge" }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Armory" }
        }
    },
    C2Q6 = {
        Chapter = 2,

        Objectives = {
            CraftAsset = {
                Type = "CraftAsset",
                Description = "Forge $Goal equipment at the $ExpeditionBuilding_Armory (Forge Equipment)",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "CraftingStation", Value = "Armory Forge" }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Armory" }
        }
    },
    C2Q7 = {
        Chapter = 2,

        Objectives = {
            ObtainAsset = {
                Type = "ObtainAsset",
                Description = "Collect $Goal $ExpeditionMaterial2",

                Goal = 100,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "ExpeditionMaterial2" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Expedition", "DressrosaExpedition" }
        }
    },
    C2Q8 = {
        Chapter = 2,

        Objectives = {
            Takedowns = {
                Type = "Takedowns",
                Description = "Defeat $Goal boss in $$Gamemode$MapName",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "MapName", Value = "FlowerForestExpedition" },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Expedition" },
                    { CheckType = "Equals", ValueName = "IsBoss", Value = true }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Expedition", "FlowerForestExpedition" }
        }
    },

    -- Chapter 3
    C3Q1 = {
        Chapter = 3,

        Objectives = {
            UpgradeExpeditionBuilding = {
                Type = "UpgradeExpeditionBuilding",
                Description = "Upgrade the $ExpeditionBuilding_$BuildingName to Level $Level",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "BuildingName", Value = "ExpeditionCenter" },
                    { CheckType = "AtLeast", ValueName = "Level", Value = 3 }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "ExpeditionCenter" }
        }
    },
    C3Q2 = {
        Chapter = 3,

        Objectives = {
            OpenLootbox = {
                Type = "OpenLootbox",
                Description = "Open $Goal $ExpeditionGeode",

                Goal = 10,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "ExpeditionGeode" }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "ResourceDrill" }
        }
    },
    C3Q3 = {
        Chapter = 3,

        Objectives = {
            ScrapEquipment = {
                Type = "ScrapEquipment",
                Description = "Scrap $Goal equipment at the $ExpeditionBuilding_Armory (Scrap Equipment)",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Armory" }
        }
    },
    C3Q4 = {
        Chapter = 3,

        Objectives = {
            ClaimExpeditionQuestBoardMilestone = {
                Type = "ClaimExpeditionQuestBoardMilestone",
                Description = "Claim $Goal milestone reward(s) at the $ExpeditionBuilding_QuestBoard",

                Goal = 1
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "QuestBoard" }
        }
    },
    C3Q5 = {
        Chapter = 3,

        Objectives = {
            ObtainAsset = {
                Type = "ObtainAsset",
                Description = "Collect $Goal $ExpeditionMaterial3",

                Goal = 100,

                Conditions = {
                    { CheckType = "Equals", ValueName = "AssetName", Value = "ExpeditionMaterial3" }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Expedition", "FlowerForestExpedition" }
        }
    },
    C3Q6 = {
        Chapter = 3,

        Objectives = {
            Takedowns = {
                Type = "Takedowns",
                Description = "Defeat $Goal boss in $$Gamemode$MapName",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "MapName", Value = "DressrosaExpedition" },
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Expedition" },
                    { CheckType = "Equals", ValueName = "IsBoss", Value = true }
                }
            }
        },
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Expedition", "DressrosaExpedition" }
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
            -- Add Minor Rewards
            questInfo.DisplayName = `Quest #{index}`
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
