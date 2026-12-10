-- Tutorial quest line. The server adds and pins these by tier
-- (Information.TutorialSteps.QuestTiers); clicking one of these pins runs its Guide
-- directly.
local Category = {}

local function finishMap(description: string, conditions: { any })
    local allConditions = { { CheckType = "Equals", ValueName = "IsVictory", Value = true } }
    for _, condition in conditions do
        table.insert(allConditions, condition)
    end
    return {
        FinishMap = {
            Type = "FinishMap",
            Description = description,
            Goal = 1,
            Conditions = allConditions
        }
    }
end

local function storyAct(mapName: string, actName: string)
    return {
        { CheckType = "Equals", ValueName = "Gamemode", Value = "Story" },
        { CheckType = "Equals", ValueName = "MapName", Value = mapName },
        { CheckType = "Equals", ValueName = "ActName", Value = actName }
    }
end

Category.CategoryInfo = {
    DisplayName = "Getting Started",
    HideFromMenu = true,
    -- The server owns these pins; players can't unpin them.
    LockedPins = true
}

Category.Quests = {
    -- Tier 0
    Stage1 = {
        DisplayName = "Your First Stage",
        LayoutOrder = 1,
        Objectives = finishMap(
            "Beat $ActName of $StorySchoolGrounds with your new team",
            storyAct("SchoolGrounds", "Act 1")
        ),
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "EnterGamemode", "Story", "SchoolGrounds", "Act 1" }
        },
        Rewards = {
            { Asset = "Gem", Amount = 100 }
        }
    },

    -- Tier 1
    Stage2 = {
        DisplayName = "Keep Going",
        LayoutOrder = 11,
        Objectives = finishMap("Beat $ActName of $StorySchoolGrounds", storyAct("SchoolGrounds", "Act 2")),
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "EnterGamemode", "Story", "SchoolGrounds", "Act 2" }
        },
        Rewards = {
            { Asset = "Gem", Amount = 150 }
        }
    },
    FeedUnit = {
        DisplayName = "Level Up",
        LayoutOrder = 12,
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
        Rewards = {
            { Asset = "Gem", Amount = 150 }
        }
    },
    IndexReward = {
        DisplayName = "Collector",
        LayoutOrder = 13,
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
        Rewards = {
            { Asset = "Gem", Amount = 150 }
        }
    },

    -- Tier 2
    Stage3 = {
        DisplayName = "Getting Stronger",
        LayoutOrder = 21,
        Objectives = finishMap("Beat $ActName of $StorySchoolGrounds", storyAct("SchoolGrounds", "Act 3")),
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "EnterGamemode", "Story", "SchoolGrounds", "Act 3" }
        },
        Rewards = {
            { Asset = "Gem", Amount = 150 }
        }
    },
    Summon = {
        DisplayName = "Grow Your Team",
        LayoutOrder = 22,
        Objectives = {
            Summon = {
                Type = "Summon",
                Description = "Summon $Goal units from any banner",
                Goal = 10
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Summon" }
        },
        Rewards = {
            { Asset = "Gem", Amount = 150 }
        }
    },
    Achievement = {
        DisplayName = "Achiever",
        LayoutOrder = 23,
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
        Rewards = {
            { Asset = "Gem", Amount = 150 }
        }
    },

    -- Tier 3
    Stage5 = {
        DisplayName = "Map Clear",
        LayoutOrder = 31,
        Objectives = finishMap("Beat $ActName of $StorySchoolGrounds", storyAct("SchoolGrounds", "Act 5")),
        Guide = {
            Action = "StartUINavigation",
            Arguments = { "EnterGamemode", "Story", "SchoolGrounds", "Act 5" }
        },
        Rewards = {
            { Asset = "Gem", Amount = 200 }
        }
    },
    HardStage = {
        DisplayName = "Turn Up the Heat",
        LayoutOrder = 32,
        Objectives = finishMap("Beat any $Story stage on Hard mode", {
            { CheckType = "Equals", ValueName = "Gamemode", Value = "Story" },
            { CheckType = "Equals", ValueName = "Difficulty", Value = "Hard" }
        }),
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Story" }
        },
        Rewards = {
            { Asset = "Gem", Amount = 200 }
        }
    },
    NextMap = {
        DisplayName = "New World",
        LayoutOrder = 33,
        Objectives = finishMap("Beat $ActName of $StoryFlowerForest", storyAct("FlowerForest", "Act 1")),
        Guide = {
            Action = "ViewGamemode",
            Arguments = { "Story", "FlowerForest", "Act 1" }
        },
        Rewards = {
            { Asset = "Gem", Amount = 200 }
        }
    }
}

return Category
