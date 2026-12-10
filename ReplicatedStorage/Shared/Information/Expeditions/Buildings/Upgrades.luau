local Upgrades = {

    ExpeditionCenter = {
        [1] = {
            -- AutoConstruct = { "ExpeditionShop" },
            Cost = {
                { Asset = "Gold", Amount = 5000 }
            }
        },
        [2] = {
            Cost = {
                { Asset = "Gold", Amount = 20000 },
                { Asset = "ExpeditionCoin", Amount = 500 },
                { Asset = "ExpeditionMaterial1", Amount = 50 }
            }
        },
        [3] = {
            Cost = {
                { Asset = "Gold", Amount = 40000 },
                { Asset = "ExpeditionCoin", Amount = 1000 },
                { Asset = "ExpeditionMaterial1", Amount = 75 },
                { Asset = "ExpeditionMaterial2", Amount = 50 }
            }
        }
    },

    GoldMine = {
        [1] = {
            RequiredBuildings = {
                ExpeditionCenter = 1
            },
            Cost = {
                { Asset = "Gold", Amount = 10000 },
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 25 }
            },
            SecondsPerFuel = 300,
            RewardsPerFuel = { { Asset = "Gold", Amount = { 2000, 2500 } } }
        },
        [2] = {
            RequiredBuildings = {
                ExpeditionCenter = 2
            },
            Cost = {
                { Asset = "Gold", Amount = 20000 },
                { Asset = "ExpeditionCoin", Amount = 500 },
                { Asset = "ExpeditionMaterial1", Amount = 50 },
                { Asset = "ExpeditionMaterial2", Amount = 25 }
            },
            SecondsPerFuel = 300,
            RewardsPerFuel = { { Asset = "Gold", Amount = { 4000, 5000 } } }
        }
    },

    ResourceDrill = {
        [1] = {
            RequiredBuildings = {
                ExpeditionCenter = 1
            },
            Cost = {
                { Asset = "Gold", Amount = 10000 },
                { Asset = "ExpeditionCoin", Amount = 750 },
                { Asset = "ExpeditionMaterial1", Amount = 150 }
            },
            SecondsPerFuel = 300,
            RewardsPerFuel = {
                { Asset = "ExpeditionGeode", Amount = 1, Chance = 50 }
            }
        },
        [2] = {
            RequiredBuildings = {
                ExpeditionCenter = 2
            },
            Cost = {
                { Asset = "Gold", Amount = 20000 },
                { Asset = "ExpeditionCoin", Amount = 1500 },
                { Asset = "ExpeditionMaterial1", Amount = 200 },
                { Asset = "ExpeditionMaterial2", Amount = 150 }
            },
            SecondsPerFuel = 300,
            RewardsPerFuel = {
                { Asset = "ExpeditionGeode", Amount = 1, Chance = 75 }
            }
        },
        [3] = {
            RequiredBuildings = {
                ExpeditionCenter = 3
            },
            Cost = {
                { Asset = "Gold", Amount = 40000 },
                { Asset = "ExpeditionCoin", Amount = 3000 },
                { Asset = "ExpeditionMaterial1", Amount = 250 },
                { Asset = "ExpeditionMaterial2", Amount = 200 },
                { Asset = "ExpeditionMaterial4", Amount = 75 }
            },
            SecondsPerFuel = 300,
            RewardsPerFuel = {
                { Asset = "ExpeditionGeode", Amount = 1, Chance = 90 },
                { Asset = "ExpeditionGeodeT2", Amount = 1, Chance = 20 }
            }
        }
    },

    ResearchLab = {
        [1] = {
            RequiredBuildings = {
                ExpeditionCenter = 1
            },
            Cost = {
                { Asset = "Gold", Amount = 10000 },
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 25 }
            },
            TreeUpgrades = {
                "MapUnlock1"
            }
        },
        [2] = {
            RequiredBuildings = {
                ExpeditionCenter = 2
            },
            Cost = {
                { Asset = "Gold", Amount = 20000 },
                { Asset = "ExpeditionCoin", Amount = 500 },
                { Asset = "ExpeditionMaterial1", Amount = 50 },
                { Asset = "ExpeditionMaterial2", Amount = 25 }
            }
        },
        [3] = {
            RequiredBuildings = {
                ExpeditionCenter = 3
            },
            Cost = {
                { Asset = "Gold", Amount = 40000 },
                { Asset = "ExpeditionCoin", Amount = 1000 },
                { Asset = "ExpeditionMaterial1", Amount = 75 },
                { Asset = "ExpeditionMaterial2", Amount = 50 },
                { Asset = "ExpeditionMaterial3", Amount = 25 }
            }
        }
    },

    TrainingGrounds = {
        [1] = {
            RequiredBuildings = {
                ExpeditionCenter = 1
            },
            Cost = {
                { Asset = "Gold", Amount = 5000 },
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 25 }
            },
            ExpRate = 1500,
            WorthinessRate = 1,
            MaxUnits = 1
        },
        [2] = {
            RequiredBuildings = {
                ExpeditionCenter = 2
            },
            Cost = {
                { Asset = "Gold", Amount = 10000 },
                { Asset = "ExpeditionCoin", Amount = 500 },
                { Asset = "ExpeditionMaterial1", Amount = 50 },
                { Asset = "ExpeditionMaterial2", Amount = 25 }
            },
            ExpRate = 3000,
            WorthinessRate = 2.5,
            MaxUnits = 2
        },
        [3] = {
            RequiredBuildings = {
                ExpeditionCenter = 3
            },
            Cost = {
                { Asset = "Gold", Amount = 25000 },
                { Asset = "ExpeditionCoin", Amount = 1000 },
                { Asset = "ExpeditionMaterial1", Amount = 75 },
                { Asset = "ExpeditionMaterial2", Amount = 50 },
                { Asset = "ExpeditionMaterial3", Amount = 25 }
            },
            ExpRate = 5000,
            WorthinessRate = 3.5,
            MaxUnits = 3
        }
    },

    ExpeditionShop = {
        [1] = {
            RequiredBuildings = {
                ExpeditionCenter = 1
            },
            Cost = {
                { Asset = "Gold", Amount = 10000 },
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 25 }
            }
        },
        [2] = {
            RequiredBuildings = {
                ExpeditionCenter = 2
            },
            Cost = {
                { Asset = "Gold", Amount = 20000 },
                { Asset = "ExpeditionCoin", Amount = 500 },
                { Asset = "ExpeditionMaterial1", Amount = 50 },
                { Asset = "ExpeditionMaterial2", Amount = 25 }
            }
        },
        [3] = {
            RequiredBuildings = {
                ExpeditionCenter = 3
            },
            Cost = {
                { Asset = "Gold", Amount = 30000 },
                { Asset = "ExpeditionCoin", Amount = 1000 },
                { Asset = "ExpeditionMaterial1", Amount = 75 },
                { Asset = "ExpeditionMaterial2", Amount = 50 },
                { Asset = "ExpeditionMaterial3", Amount = 25 }
            }
        }
    },

    Armory = {
        [1] = {
            RequiredBuildings = {
                ExpeditionCenter = 1
            },
            Cost = {
                { Asset = "Gold", Amount = 10000 },
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 25 }
            }
        },
        [2] = {
            RequiredBuildings = {
                ExpeditionCenter = 2
            },
            Cost = {
                { Asset = "Gold", Amount = 20000 },
                { Asset = "ExpeditionCoin", Amount = 500 },
                { Asset = "ExpeditionMaterial1", Amount = 50 },
                { Asset = "ExpeditionMaterial2", Amount = 25 }
            }
        },
        [3] = {
            RequiredBuildings = {
                ExpeditionCenter = 3
            },
            Cost = {
                { Asset = "Gold", Amount = 40000 },
                { Asset = "ExpeditionCoin", Amount = 1000 },
                { Asset = "ExpeditionMaterial1", Amount = 75 },
                { Asset = "ExpeditionMaterial2", Amount = 50 },
                { Asset = "ExpeditionMaterial3", Amount = 25 }
            }
        }
    },

    QuestBoard = {
        [1] = {
            RequiredBuildings = {
                ExpeditionCenter = 1
            },
            Cost = {
                { Asset = "Gold", Amount = 10000 },
                { Asset = "ExpeditionCoin", Amount = 250 },
                { Asset = "ExpeditionMaterial1", Amount = 25 }
            }
        },
        [2] = {
            RequiredBuildings = {
                ExpeditionCenter = 2
            },
            Cost = {
                { Asset = "Gold", Amount = 20000 },
                { Asset = "ExpeditionCoin", Amount = 500 },
                { Asset = "ExpeditionMaterial1", Amount = 50 },
                { Asset = "ExpeditionMaterial2", Amount = 25 }
            }
        }
        -- [3] = { RequiredBuildings = { ExpeditionCenter = 3, }, Cost = { { Asset =
        -- "Gold", Amount = 40000 }, { Asset = "ExpeditionCoin", Amount = 1000 }, { Asset =
        -- "ExpeditionMaterial1", Amount = 75 }, { Asset = "ExpeditionMaterial2", Amount =
        -- 50 }, { Asset = "ExpeditionMaterial3", Amount = 25 }, }, QuestRerollCost = {
        -- Asset = "Gold", Amount = 10000 }, RerollUnlocked = true, },
    }
}

return Upgrades
