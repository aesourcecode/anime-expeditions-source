local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maps = require(ReplicatedStorage.Shared.Information.Maps)

local StampReward = {
    { Asset = "SparkleBingoStamp", Amount = 1 }
}

local BingoMaps = {
    "SchoolGrounds",
    "FlowerForest",
    "Dressrosa",
    "FairyKingForest",
    "KingsTomb",
    "WestCity"
}

local Templates = {}

-- raids
for actIndex = 1, 3 do
    local actName = `Act {actIndex}`
    local templateName = `ClearRaid{string.gsub(actName, " ", "")}`
    local displayName = `Clear Raid {string.lower(actName)}`

    Templates[templateName] = {
        DisplayName = displayName,
        Objectives = {
            Finish = {
                Type = "FinishMap",
                Description = displayName,
                Goal = 1,
                Conditions = {
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                    { CheckType = "Equals", Value = "Raid", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = actName, ValueName = "ActName" }
                }
            }
        },
        Rewards = StampReward
    }
end

-- regular challenges
Templates.Clear3RegularChallenges = {
    DisplayName = "Clear 3 regular challenges",
    Objectives = {
        Finish = {
            Type = "FinishMap",
            Description = "Clear 3 regular challenges",
            Goal = 3,
            Conditions = {
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                { CheckType = "Equals", Value = "Challenge", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = "Regular", ValueName = "ChallengeType" }
            }
        }
    },
    Rewards = StampReward
}
Templates.Clear5RegularChallenges = {
    DisplayName = "Clear 5 regular challenges",
    Objectives = {
        Finish = {
            Type = "FinishMap",
            Description = "Clear 5 regular challenges",
            Goal = 5,
            Conditions = {
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                { CheckType = "Equals", Value = "Challenge", ValueName = "Gamemode" },
                { CheckType = "Equals", Value = "Regular", ValueName = "ChallengeType" }
            }
        }
    },
    Rewards = StampReward
}

-- infinite waves (any map, cumulative)
Templates.Defeat100InfiniteWaves = {
    DisplayName = "Defeat 100 infinite waves",
    Objectives = {
        ClearWave = {
            Type = "ClearWave",
            Description = "Defeat 100 infinite waves",
            Goal = 100,
            Conditions = {
                { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" }
            }
        }
    },
    Rewards = StampReward
}
Templates.Defeat200InfiniteWaves = {
    DisplayName = "Defeat 200 infinite waves",
    Objectives = {
        ClearWave = {
            Type = "ClearWave",
            Description = "Defeat 200 infinite waves",
            Goal = 200,
            Conditions = {
                { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" }
            }
        }
    },
    Rewards = StampReward
}

-- mastery (any map, cumulative)
Templates.ClearMastery3Times = {
    DisplayName = "Clear Mastery stages 3 times",
    Objectives = {
        Finish = {
            Type = "FinishMap",
            Description = "Clear Mastery stages 3 times",
            Goal = 3,
            Conditions = {
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                { CheckType = "Equals", Value = "Mastery", ValueName = "Gamemode" }
            }
        }
    },
    Rewards = StampReward
}
Templates.ClearMastery5Times = {
    DisplayName = "Clear Mastery stages 5 times",
    Objectives = {
        Finish = {
            Type = "FinishMap",
            Description = "Clear Mastery stages 5 times",
            Goal = 5,
            Conditions = {
                { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                { CheckType = "Equals", Value = "Mastery", ValueName = "Gamemode" }
            }
        }
    },
    Rewards = StampReward
}

-- summons
Templates.Summon100Units = {
    DisplayName = "Summon 100 units on banner",
    Objectives = {
        Summon = {
            Type = "Summon",
            Description = "Summon 100 units on banner",
            Goal = 100,
            Conditions = {}
        }
    },
    Rewards = StampReward
}
Templates.Summon200Units = {
    DisplayName = "Summon 200 units on banner",
    Objectives = {
        Summon = {
            Type = "Summon",
            Description = "Summon 200 units on banner",
            Goal = 200,
            Conditions = {}
        }
    },
    Rewards = StampReward
}

-- per-map mastery + infinite
for _, mapName in BingoMaps do
    local mapInfo = Maps.PreviewInfo[mapName]
    local mapDisplayName = mapInfo and mapInfo.DisplayName or mapName
    local compactMapName = string.gsub(mapName, " ", "")

    local masteryTemplateName = `Clear{compactMapName}Mastery`
    local masteryDisplayName = `Clear {mapDisplayName} mastery Stage`
    Templates[masteryTemplateName] = {
        DisplayName = masteryDisplayName,
        Objectives = {
            Finish = {
                Type = "FinishMap",
                Description = masteryDisplayName,
                Goal = 1,
                Conditions = {
                    { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                    { CheckType = "Equals", Value = "Mastery", ValueName = "Gamemode" },
                    { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                    { CheckType = "Equals", Value = "Hard", ValueName = "Difficulty" }
                }
            }
        },
        Rewards = StampReward
    }

    for _, wave in { 25, 50 } do
        local infiniteTemplateName = `Clear{compactMapName}Infinite{wave}`
        local infiniteDisplayName = `Clear {wave} waves of {mapDisplayName} infinite`
        Templates[infiniteTemplateName] = {
            DisplayName = infiniteDisplayName,
            Objectives = {
                ClearWave = {
                    Type = "ClearWave",
                    Description = infiniteDisplayName,
                    Goal = 1,
                    Conditions = {
                        { CheckType = "Equals", Value = "Infinite", ValueName = "Gamemode" },
                        { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                        { CheckType = "Equals", Value = wave, ValueName = "Wave" }
                    }
                }
            },
            Rewards = StampReward
        }
    end
end

-- expeditions
Templates.DefeatExpeditionBossNode = {
    DisplayName = "Defeat one boss node in expeditions",
    Objectives = {
        ExpeditionNodeCompleted = {
            Type = "ExpeditionNodeCompleted",
            Description = "Defeat one boss node in expeditions",
            Goal = 1,
            Conditions = {
                { CheckType = "Equals", Value = "Boss", ValueName = "NodeType" }
            }
        }
    },
    Rewards = StampReward
}
Templates.Hire3ExpeditionUnits = {
    DisplayName = "Hire 3 units in expeditions",
    Objectives = {
        HireExpeditionUnit = {
            Type = "HireExpeditionUnit",
            Description = "Hire 3 units in expeditions",
            Goal = 3,
            Conditions = {}
        }
    },
    Rewards = StampReward
}
Templates.Interact3ExpeditionEncounters = {
    DisplayName = "Interact with 3 encounter nodes in expeditions",
    Objectives = {
        ExpeditionEncounter = {
            Type = "ExpeditionEncounter",
            Description = "Interact with 3 encounter nodes in expeditions",
            Goal = 3,
            Conditions = {}
        }
    },
    Rewards = StampReward
}

-- training grounds
Templates.PlaceTrainingGroundsUnit = {
    DisplayName = "Place a Unit in the Training Grounds",
    Objectives = {
        AddUnitToTrainingGrounds = {
            Type = "AddUnitToTrainingGrounds",
            Description = "Place a Unit in the Training Grounds",
            Goal = 1,
            Conditions = {}
        }
    },
    Rewards = StampReward
}

-- trait / stat / equipment rolls
for _, goal in { 1, 3, 5 } do
    Templates[`Roll{goal}Traits`] = {
        DisplayName = `Roll {goal} traits`,
        Objectives = {
            RollTrait = {
                Type = "RollTrait",
                Description = `Roll {goal} traits`,
                Goal = goal,
                Conditions = {}
            }
        },
        Rewards = StampReward
    }
    Templates[`Roll{goal}Stats`] = {
        DisplayName = `Roll {goal} stats`,
        Objectives = {
            RollStat = {
                Type = "RollStat",
                Description = `Roll {goal} stats`,
                Goal = goal,
                Conditions = {}
            }
        },
        Rewards = StampReward
    }
    Templates[`Roll{goal}EquipmentStats`] = {
        DisplayName = `Roll {goal} equipment stats`,
        Objectives = {
            RollEquipmentStat = {
                Type = "RollEquipmentStat",
                Description = `Roll {goal} equipment stats`,
                Goal = goal,
                Conditions = {}
            }
        },
        Rewards = StampReward
    }
end

return Templates
