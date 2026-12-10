local Map = {}

Map.MapType = "VillainInvasion"
Map.ProgressionIndex = 1

Map.Information = require(script.Information)
Map.PreviewInfo = {
    GamemodeDisplayName = "Villain Invasion"
}

Map.OrderedFactions = {
    "Death",
    "Tartaros",
    "Sword",
    "Dawn"
}

Map.EnemyTypes = {
    ["Basic 1"] = {},
    ["Basic 2"] = {},
    ["Elite 1"] = {},
    ["Elite 2"] = {},
    ["Boss 1"] = {
        -- ModelName = "Dark Mage (Boss)",
    },
    ["Boss 2"] = {
        -- ModelName = "School Curse",
    },
    ["Boss 3"] = {
        -- ModelName = "Razorjaw (Boss)",
    },
    ["Boss 4"] = {
        -- ModelName = "Crow (Boss)",
    }
}

Map.FactionEnemyTypes = {
    ["Death"] = {
        ["Basic 1"] = {
            ModelName = "Imperial Warrior"
        },
        ["Basic 2"] = {
            ModelName = "Imperial Council"
        },
        ["Elite 1"] = {
            ModelName = "Dynablade (Elite)"
        },
        ["Elite 2"] = {
            ModelName = "Flame Emperor (Elite)"
        },
        ["Boss 1"] = {
            ModelName = "Dark Mage (Boss)"
        }
    },
    ["Tartaros"] = {
        ["Basic 1"] = {
            ModelName = "Adventurer"
        },
        ["Basic 2"] = {
            ModelName = "Bandit"
        },
        ["Elite 1"] = {
            ModelName = "Autumn (Elite)"
        },
        ["Elite 2"] = {
            ModelName = "Jelly (Elite)"
        },
        ["Boss 1"] = {
            ModelName = "Cursed Immortal (Boss)"
        }
    },
    ["Sword"] = {
        ["Basic 1"] = {
            ModelName = "Skull Troop"
        },
        ["Basic 2"] = {
            ModelName = "Skull Trooper"
        },
        ["Elite 1"] = {
            ModelName = "Edrad Liones (Elite)"
        },
        ["Elite 2"] = {
            ModelName = "Shawlong Kufang (Elite)"
        },
        ["Boss 1"] = {
            ModelName = "Razorjaw (Boss)"
        }
    },
    ["Dawn"] = {
        ["Basic 1"] = {
            ModelName = "Spiral Clone"
        },
        ["Basic 2"] = {
            ModelName = "Battle Clone"
        },
        ["Elite 1"] = {
            ModelName = "Serpent Sage (Elite)"
        },
        ["Elite 2"] = {
            ModelName = "Serpent Medic (Elite)"
        },
        ["Boss 1"] = {
            ModelName = "Dark Mage (Boss)"
        },
        ["Boss 2"] = {
            ModelName = "Cursed Immortal (Boss)"
        },
        ["Boss 3"] = {
            ModelName = "Razorjaw (Boss)"
        },
        ["Boss 4"] = {
            ModelName = "Crow (Boss)"
        }
    }
}

Map.Difficulties = { "Hard" }

-- Unit/Skin Buffs
Map.AssetBuffs = {}

local AssetBuffs = {
    -- Unevo Units
    Grimmjow = 0.25,
    Judar = 0.25,
    Zeref = 0.25,
    Itachi = 0.25,

    -- Evo Units
    GrimmjowEVO = 0.50,
    JudarEVO = 0.50,
    ZerefEVO = 0.50,
    ItachiEVO = 0.50,

    -- Rare Skins
    SenkuVillain = 0.20,

    -- Epic Skins
    UtahimeVillain = 0.30,

    -- Legendary Skins
    GabimaruVillain = 0.40,
    GowtherVillain = 0.40,
    DoflamingoVillain = 0.40,

    -- Exclusive Skins
    KenpachiAztecSkin = 0.15,
    GrimmjowVillain = 0.15,
    ItachiVillain = 0.25
}

for assetName, value in AssetBuffs do
    Map.AssetBuffs[assetName] = {
        {
            Stat = "StageDropChance",
            Value = value,
            MaxValue = 1.00,
            Type = "Multiply"
        },
        {
            Stat = "Asset_VillainCurrencyAmount",
            Value = value,
            MaxValue = 1.00,
            Type = "Multiply"
        }
    }
end

Map.Acts = {}
Map.ActProgression = {}

for _, actModule in script:GetChildren() do
    local act = require(actModule)
    if not act.Waves then
        continue
    end

    Map.Acts[actModule.Name] = act
    if act.ProgressionIndex then
        Map.ActProgression[act.ProgressionIndex] = actModule.Name
    end
end

return Map
