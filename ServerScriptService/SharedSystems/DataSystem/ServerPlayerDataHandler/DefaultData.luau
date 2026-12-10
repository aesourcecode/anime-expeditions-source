return {
    NewPlayer = true,
    UpdateVersion = 0,
    ViewedTrials = {},
    LastLogin = nil,
    LastLogout = nil,

    --
    Level = 1,
    Exp = 0,
    GuildId = nil,

    UnitInventoryLimit = 100,
    InventoryExpansions = {},
    --[[
    InventoryExpansions: { Unit: number, Skin: number, Equipment: number, }
    ]]
    --

    --
    TournamentData = {
        ActiveBrackets = {},
        History = {}
        --[[
        ActiveBrackets = { [Identifier]: string = { [Season]: string = { BracketName:
        string, HighestScore: number, Team = {plr1UserId, plr2UserId} } } ... },

        History = { [Identifier] = { [Season] = { BracketName, HighestScore, } } }
        ]]
    },

    ChallengeData = {
        ClearHistory = { --[[
            [Type: "Regular" | "Daily" | "Weekly"] = ClearTime: number --> os.time() - clearTime >= duration
        ]]
        }
    },

    PotionData = {
        --[[
        [PotionName]: {
            LastSessionTime: number?, RemainingTime: number?,

            Stacks: number?
        }
        ]]
    },
    HotbarData = {}, --[[
        ex:
        ["1"] = UnitID,
    ]]
    AutoPlayData = {
        SelectedPresetIndex = 1,
        Presets = {
            {
                Name = "Preset1",
                DefaultName = true,

                NonFarmUnitRange = 9,
                FarmUnitRange = 28,
                UpgradeMode = "Sequential",

                Slots = {
                    ["1"] = {
                        Enabled = true,
                        AutoUpgrade = false,
                        AutoAbilities = false,
                        AutoUpgradePriority = 1,
                        Targeting = "First"
                    },
                    ["2"] = {
                        Enabled = true,
                        AutoUpgrade = false,
                        AutoAbilities = false,
                        AutoUpgradePriority = 2,
                        Targeting = "First"
                    },
                    ["3"] = {
                        Enabled = true,
                        AutoUpgrade = false,
                        AutoAbilities = false,
                        AutoUpgradePriority = 3,
                        Targeting = "First"
                    },
                    ["4"] = {
                        Enabled = true,
                        AutoUpgrade = false,
                        AutoAbilities = false,
                        AutoUpgradePriority = 4,
                        Targeting = "First"
                    },
                    ["5"] = {
                        Enabled = true,
                        AutoUpgrade = false,
                        AutoAbilities = false,
                        AutoUpgradePriority = 5,
                        Targeting = "First"
                    },
                    ["6"] = {
                        Enabled = true,
                        AutoUpgrade = false,
                        AutoAbilities = false,
                        AutoUpgradePriority = 6,
                        Targeting = "First"
                    }
                },
                MapAnchors = {}
            }
        }
    },
    BannerData = {},--[[
        [BannerID]: {
            Pity: number?,
            SummonCount: number?,
        },
    ]]

    LevelMilestones = {
        Claimed = {}
    },

    ShopData = {
        ResetKeys = {},
        PurchaseHistory = {}
    },

    CalendarData = {--[[
            CalendarName: {
                LastTime: number,
                Rewards: {
                    [rewardIndex: string] = isClaimed: boolean,
                },
            }
        ]]
    },
    BattlepassData = {--[[
            DataKey: {
                Level: number,
                EXP: number,
                Premium: boolean,

                Claimed: {
                    Free: {
                        [rewardIndex: string] = true,
                    },
                    Premium: {
                        [rewardIndex: string] = true,
                    },
                },
            }
        ]]
    },
    LootboxData = {}, --[[
        [LootboxName] = {
            Daily = {
                ResetKey: number, -- UTC day; stale counts read as zero until the next award
                Counts = { ["RewardIndex:RewardAsset"] = number }, -- successful drops, not quantity
            },
            Pity = {
                [RewardAsset] = {
                    Pity: number,
                    Claimed: boolean?,
                }
            }
        }
    ]]
    CustomWaypoints = {}, -- Up to eight personal lobby destinations, with serializable coordinates.
    TeamData = {},
    ItemData = {}, -- do NOT add starting resources here
    PortalData = {},
    EquipmentData = {
        --[[
            ["Asset"] = string,
            ["Equipped"] = UnitID?,
            ["Abilities"] = {
                [1] = {
                    ["Type"] = 1,
                    ["Values"] = {
                        [1] = 0.85,
                        [2] = 0.06,
                        [3] = 0.83,
                        [4] = 0.73
                    }
                }
            },
            ["Passives"] = {
                [1] = {
                    ["Type"] = 1,
                    ["Values"] = {
                        [1] = 0.85,
                        [2] = 0.06,
                        [3] = 0.83,
                        [4] = 0.73
                    }
                }
            },
            ["Stats"] = {
                [1] = {
                    ["Type"] = 1,
                    ["Value"] = 0.85,
                }
            },
        ]]
    },

    AccessoryData = {},--[[
        [uuid] = {
            Asset = "CrownAccessory",
            ObtainedAt = time,
            OwnerId = number,
            Equipped = nil, -- unit UUID when on tower, nil on player,
            PlayerEquipped = boolean?,
        }
    ]]
    SkinData = {},
    FishingRodData = {},
    PayloadData = {},
    EmoteData = {},
    MountData = {},

    EquippedMounts = {}, -- ["1"] = "MountName"
    EquippedEmotes = {}, -- ["1"] = "EmoteName"
    PinnedRecipes = {}, -- Server-validated crafting/evolution objectives.
    QuestData = {}, --[[
        ["CategoryName"] = {
            Completed = false,
            Claimed = false,

            Quests = {
                ["QuestName"] = {
                    Completed = false,
                    Claimed = false,

                    ObjectiveProgress = {
                        ["ObjectiveName"] = 0-inf,
                        ...
                    }
                },
                ...
            }
        },
        ...
    ]]

    CosmeticData = {
        Animation = nil,
        VFX = nil,
        Model = nil
    },

    UnitData = {}, --[[
        ex:
        ["Naruto#Unit#10ADG20-AO41GH-1205AMSDO"] = {
            Asset = "Naruto",
            Equipped = true,

            StatRolls = {
                Damage = 0,
                Range = 0,
                SPA = 0,
            },
        },
    ]]

    UnlockedActs = {},
    CrumblingFragmentAttempts = 0,
    CompletedMaps = {},--[[
        [Gamemode or "Any"] = {
            [MapName or "Any"] = {
                [ActName or "Any"] = {
                    [Difficulty or "Any"] = {
                        Pity = {
                            [ItemName] = {
                                Pity = 0,
                                Pool = 0
                            }
                        },

                        FastestTime = 0,
                        HighestWave = 0,
                        ClearCount = 0,
                    }
                }
            }
        }
    ]]

    CompletedTutorials = {},
    FirstMatchGuideReplayPending = false,

    ClaimedCodes = {},

    ExpeditionData = {
        Buildings = {--[[
            [BaseBuilding] = {
                Upgrade: number,
            },
            [ResourceBuilding] = BaseBuilding & {
                Rewards: { RewardEntry }?,
                Fuel: number?,
                LastRewardTime: number?,
            },
            TrainingGrounds = BaseBuilding & {
                Units: {
                    [UnitID] = StartTime: number,
                },
            },

        ]]
        },
        Upgrades = {},
        Projects = {},

        PurchaseHistory = {},
        ResetKey = nil
    },

    -- [TreeId] = { Exp, Spent, Nodes = { [NodeId] = level }, DisabledNodes, Disabled }.
    -- Trees are created on first write; see Shared/Information/SkillTrees/Rules.
    SkillTreeData = {},

    Index = {
        Unit = {},
        Equipment = {},
        Enemy = {}
    },

    ProfileData = {
        EquippedBanner = "DefaultBanner",
        EquippedTitle = nil,
        EquippedEmote = nil,

        UnitShowcase = {}, -- { ["1"] = unitID }
        TitleBadges = {}
    },
    TitleData = {}, -- { ["TitleId"] = { Asset = titleName, Amount = 1, CustomTitleArg = 1 } }
    ProfileBannerData = {}, -- { ["DefaultBanner"] = { Asset = "DefaultBanner", Amount = 1 } }
    MusicData = {},
    TrackCounter = {},

    AFKChamberData = {},
    EventData = {}, --eventdata is very fluid in structure :: { [eventKey]] = { [any]: any }

    --
    Stats = {
        TotalPlaytime = 0,
        TotalTakedowns = 0,
        GamesPlayed = 0,
        GamesWon = 0,
        TraitsRerolled = 0,
        GemsSpent = 0,
        HighestInfWave = 0
    },

    LeaderboardScores = {
        --
    },

    FunnelEventLog = {},

    --
    ClaimedLikeReward = false,

    Products = {},
    GiftedProducts = {},
    Settings = {
        FavoriteShops = {},
        AutoSell = {},
        LootboxAutoSell = {},
        DisabledVFX = {},
        HotbarCurrencies = { "Gem", "Gold" }, -- { string }
        LobbyMusic = {},

        TraitFiltering = {},
        StatFiltering = {},
        EquipmentStatFiltering = {}
    },
    Keybinds = {},

    DataRepairs = {}
}
