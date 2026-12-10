local Category = {}

Category.CategoryInfo = {
    DisplayName = "Beginner's Path",
    RequiredEvent = "NewPlayerEvent",
    HideFromMenu = true
}

Category.Quests = {
    Quest1 = { --
        DisplayName = "Quest #1",
        Repeatable = false,
        LayoutOrder = 1,

        Objectives = {
            Summon = {
                Type = "Summon",
                Description = "Summon $Goal unit from any banner",

                Goal = 1
            }
        },
        Guide = {
            Action = "ToggleMenu",
            Arguments = { "Summon" }
        },

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 10 }
        }
    },

    Quest2 = { --
        DisplayName = "Quest #2",
        Repeatable = false,
        Prerequisites = { "Quest1" },
        LayoutOrder = 2,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete Act 1 of $StorySchoolGrounds",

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
            Action = "ViewGamemode",
            Arguments = { "Story", "SchoolGrounds", "Act 1" }
        },

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 10 },
            { Asset = "Kunai", Amount = 1 }
        }
    },

    Quest3 = { --
        DisplayName = "Quest #3",
        Repeatable = false,
        Prerequisites = { "Quest2" },
        LayoutOrder = 3,

        Objectives = {
            EquipEquipment = {
                Type = "EquipEquipment",
                Description = "Equip any piece of Equipment",

                Goal = 1
            }
        },
        Guide = {
            Action = "ToggleMenu",
            Arguments = { "UnitInventory" }
        },

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 10 },
            { Asset = "Gem", Amount = 500 }
        }
    },

    Quest4 = { --
        DisplayName = "Quest #4",
        Repeatable = false,
        Prerequisites = { "Quest3" },
        LayoutOrder = 4,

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

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 10 },
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "StatReroll", Amount = 5 }
        }
    },

    Quest5 = { --
        DisplayName = "Quest #5",
        Repeatable = false,
        Prerequisites = { "Quest4" },
        LayoutOrder = 5,

        Objectives = {
            PlaceUnit = {
                Type = "PlaceUnit",
                Description = "Enter the $Area_Showcase and place $Goal unit",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "Gamemode", Value = "Lobby" }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Showcase" }
        },

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 10 },
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "StatReroll", Amount = 5 },
            { Asset = "StatLock", Amount = 5 }
        }
    },

    Quest6 = { --
        DisplayName = "Quest #6",
        Repeatable = false,
        Prerequisites = { "Quest5" },
        LayoutOrder = 6,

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

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 5 }
        }
    },

    Quest7 = { --
        DisplayName = "Quest #7",
        Repeatable = false,
        Prerequisites = { "Quest6" },
        LayoutOrder = 7,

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

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 5 }
        }
    },

    Quest8 = { --
        DisplayName = "Quest #8",
        Repeatable = false,
        Prerequisites = { "Quest7" },
        LayoutOrder = 8,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete Act 5 of $StorySchoolGrounds",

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
            Action = "ViewGamemode",
            Arguments = { "Story", "SchoolGrounds", "Act 5" }
        },

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 10 },
            { Asset = "Gem", Amount = 500 }
        }
    },

    Quest9 = { --
        DisplayName = "Quest #9",
        Repeatable = false,
        Prerequisites = { "Quest8" },
        LayoutOrder = 9,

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
            { Asset = "BeginnerTicket", Amount = 10 },
            { Asset = "PlayerEXP", Amount = 670 }
        }
    },

    Quest10 = { --
        DisplayName = "Quest #10",
        Repeatable = false,
        Prerequisites = { "Quest9" },
        LayoutOrder = 10,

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

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 10 },
            { Asset = "Gold", Amount = 100 }
        }
    },

    Quest11 = { --
        DisplayName = "Quest #11",
        Repeatable = false,
        Prerequisites = { "Quest10" },
        LayoutOrder = 11,

        Objectives = {
            BuildExpeditionBuilding = {
                Type = "BuildExpeditionBuilding",
                Description = "Construct the $ExpeditionBuilding_ExpeditionCenter inside the $Area_Expedition",

                Goal = 1,

                Conditions = {
                    { CheckType = "Equals", ValueName = "BuildingName", Value = "ExpeditionCenter" }
                }
            }
        },
        Guide = {
            Action = "TeleportToArea",
            Arguments = { "Expeditions" }
        },

        Rewards = {
            { Asset = "BeginnerTicket", Amount = 20 },
            { Asset = "Gem", Amount = 1500 }
        }
    }
}

return Category
