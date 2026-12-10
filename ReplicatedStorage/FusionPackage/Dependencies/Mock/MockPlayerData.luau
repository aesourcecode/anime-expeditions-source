local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local _scope = Fusion.scoped(Fusion, State)

local skins = {}
for i = 1, 100 do
    skins[tostring(i)] = {
        Asset = "TestSkin",
        Equipped = if i == 1 then "1" else nil
    }
end

return {
    UnitData = {},
    HotbarData = {
        ["1"] = "a",
        ["2"] = "2"
    },
    SkinData = skins,
    EmoteData = {},
    ItemData = {
        VillainChest = {
            Amount = 100
        },
        AOEColorRed = {
            Amount = 1
        },
        Gem = {
            Amount = 2000
        },
        Gold = {
            Amount = 20000
        },
        Katana = {
            Amount = 1
        },
        Shurikens = {
            Amount = 1
        },
        FoodItem1 = {
            Amount = 1000
        },
        EquipmentReroll = {
            Amount = 100
        },
        EquipmentLock = {
            Amount = 100
        },
        SpriteGrey = {
            Amount = 124
        },
        SpriteRed = {
            Amount = 10
        },
        SpriteRainbow = {
            Amount = 10
        },
        -- CrowRelic = { Amount = 4, },
        Stamp = {
            Amount = 5
        }
    },
    TeamData = {
        ["1"] = {
            Name = "Test Name",
            Units = {
                ["1"] = "1",
                ["2"] = "2"
            }
        }
    },
    EquipmentData = {
        ["ABCD"] = {
            Asset = "Sword",
            Passives = {
                [1] = {
                    Type = 1,
                    Values = {
                        [1] = 1
                    }
                }
            }
        }
    },
    MountData = {
        ["1"] = {
            Asset = "AEBike"
        },
        ["2"] = {
            Asset = "TwoTails"
        },
        ["3"] = {
            Asset = "NimbusCloud"
        },
        ["4"] = {
            Asset = "DemonWings"
        }
    },

    Level = 1,
    Exp = 100,

    BattlepassData = {
        Season1 = {
            Level = 1,
            EXP = 821,
            Premium = false,

            Claimed = {
                Free = {},
                Premium = {}
            }
        }
    },
    CompletedMaps = {
        Expedition = {
            SchoolGroundsExpedition = {}
        },
        VillainInvasion = {
            VillainInvasion = {
                ["Act 1"] = {
                    Hard = {}
                },
                ["Act 2"] = {
                    Hard = {}
                },
                ["Act 3"] = {
                    Hard = {}
                }
            }
        }
    },
    Settings = {
        FavoriteAreas = {
            Crafting = os.time()
        }
    },
    Products = {
        GemPack1 = {
            Count = 5
        },
        VipGamepass = {
            Count = 1
        }
    },
    FishingRodData = {
        NormalRod = {
            Asset = "NormalRod",
            Equipped = true
        },
        NormalRod2 = {
            Asset = "NormalRod"
        },
        NormalRod3 = {
            Asset = "NormalRod"
        },
        NormalRod4 = {
            Asset = "NormalRod"
        },
        NormalRod5 = {
            Asset = "NormalRod"
        }
    },

    PortalData = {},

    LootboxData = {
        SummerCapsule = {
            Pity = {
                MinerSkin = {
                    Pity = 5
                }
            }
        }
    }
}
