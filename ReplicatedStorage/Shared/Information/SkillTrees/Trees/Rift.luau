--[[

Rift

The Rift expedition skill tree. See SkillTrees for how the numbers work.

Tuning at the bottom is for the stuff that isn't per level (timers, drop tables, the
goblin stand-in). Percents are whole numbers, so 25 is 25%. Reward Chance is out of 100,
leave it out to always drop.

--]]

return {
    Id = "Rift",
    Name = "Rift",
    Gamemode = "Rift",
    Order = 3,

    Branches = {
        Favored = { Name = "Favored Units", Order = 1 },
        Stats = { Name = "Stat Buffs", Order = 2 },
        TreasureGoblins = { Name = "Treasure Goblins", Order = 3 }
    },

    Nodes = {
        -- Favored units
        FavoredUnits = {
            Name = "Favored Units",
            Description = "Units at random become favored, gaining buffs to all stats and increased size",
            Branch = "Favored",
            Parents = {},
            Levels = { { Cost = 100 } }
        },
        FavoredStoredEnemies = {
            Name = "Stored Enemies",
            Description = "Enemies slain by favored units are stored. When the favored buff ends, every stored enemy respawns with a chance to drop rare rewards",
            Branch = "Favored",
            Parents = { "FavoredUnits" },
            Levels = { { Cost = 250 } }
        },
        FavoredElites = {
            Name = "Elite Conversion",
            Description = "Stored enemies convert into elites at a rate of {ConvertRate}:1. Elites have a higher reward chance on death",
            Branch = "Favored",
            Parents = { "FavoredStoredEnemies" },
            Levels = { { Cost = 500, Values = { ConvertRate = 5 } } }
        },
        FavoredAura = {
            Name = "Favored Aura",
            Description = "Favored units buff nearby units for a fraction of their own buff",
            Branch = "Favored",
            Parents = { "FavoredStoredEnemies" },
            Levels = { { Cost = 500 } }
        },
        FavoredPriority = {
            Name = "Favored Priority",
            Description = "Players can choose which units to prioritize for becoming favored",
            Branch = "Favored",
            Parents = { "FavoredStoredEnemies" },
            Levels = { { Cost = 500 } }
        },

        -- Stat buffs
        UnitDamage = {
            Name = "Unit DMG",
            Description = "Increase unit DMG by {Percent}%",
            Branch = "Stats",
            Parents = {},
            Levels = { { Cost = 100, Values = { Percent = 5 } } }
        },
        CritChance = {
            Name = "Crit Chance",
            Description = "Increase crit chance by {Percent}%",
            Branch = "Stats",
            Parents = { "UnitDamage" },
            Levels = { { Cost = 250, Values = { Percent = 5 } } }
        },
        DotDamage = {
            Name = "DOT DMG",
            Description = "Increase DOT damage by {Percent}%",
            Branch = "Stats",
            Parents = { "UnitDamage" },
            Levels = { { Cost = 250, Values = { Percent = 5 } } }
        },
        UnitSpa = {
            Name = "Unit SPA",
            Description = "Decrease unit SPA by {Percent}%",
            Branch = "Stats",
            Parents = { "CritChance", "DotDamage" },
            Levels = { { Cost = 500, Values = { Percent = 5 } } }
        },
        GaleDamage = {
            Name = "Gale DMG",
            Description = "Increase Gale DMG by {Percent}%",
            Branch = "Stats",
            Parents = { "UnitSpa" },
            Levels = { { Cost = 1000, Values = { Percent = 10 } } }
        },
        TerraDamage = {
            Name = "Terra DMG",
            Description = "Increase Terra DMG by {Percent}%",
            Branch = "Stats",
            Parents = { "UnitSpa" },
            Levels = { { Cost = 1000, Values = { Percent = 10 } } }
        },
        FlameDamage = {
            Name = "Flame DMG",
            Description = "Increase Flame DMG by {Percent}%",
            Branch = "Stats",
            Parents = { "UnitSpa" },
            Levels = { { Cost = 1000, Values = { Percent = 10 } } }
        },
        HydroDamage = {
            Name = "Hydro DMG",
            Description = "Increase Hydro DMG by {Percent}%",
            Branch = "Stats",
            Parents = { "UnitSpa" },
            Levels = { { Cost = 1000, Values = { Percent = 10 } } }
        },
        LightDamage = {
            Name = "Light DMG",
            Description = "Increase Light DMG by {Percent}%",
            Branch = "Stats",
            Parents = { "UnitSpa" },
            Levels = { { Cost = 1000, Values = { Percent = 10 } } }
        },
        DarkDamage = {
            Name = "Dark DMG",
            Description = "Increase Dark DMG by {Percent}%",
            Branch = "Stats",
            Parents = { "UnitSpa" },
            Levels = { { Cost = 1000, Values = { Percent = 10 } } }
        },

        -- Treasure goblins
        TreasureGoblin = {
            Name = "Treasure Goblin",
            Description = "A treasure goblin has a {SpawnChance}% chance to spawn every wave",
            Branch = "TreasureGoblins",
            Parents = {},
            Levels = { { Cost = 100, Values = { SpawnChance = 10 } } }
        },
        GoblinDecay = {
            Name = "Greedy Goblins",
            Description = "Treasure goblins drop {DropLossPercent}% less on death for every {LossInterval}s they live",
            Branch = "TreasureGoblins",
            Parents = { "TreasureGoblin" },
            Levels = { { Cost = 250, Values = { DropLossPercent = 5, LossInterval = 5 } } }
        },
        GoblinSpawnChance = {
            Name = "Goblin Sightings",
            Description = "Increase the treasure goblin spawn chance by {Percent}%",
            Branch = "TreasureGoblins",
            Parents = { "GoblinDecay" },
            Levels = { { Cost = 500, Values = { Percent = 5 } } }
        },
        GoblinExtraDrop = {
            Name = "Goblin Pockets",
            Description = "Treasure goblins have a {Chance}% chance to drop an additional {Amount} {Item}",
            Branch = "TreasureGoblins",
            Parents = { "GoblinDecay" },
            Levels = { { Cost = 500, Values = { Chance = 25, Item = "TraitReroll", Amount = 1 } } }
        },
        GoblinBossConvert = {
            Name = "Goblin King",
            Description = "Killing a treasure goblin has a {Chance}% chance to turn the final boss into a large treasure goblin",
            Branch = "TreasureGoblins",
            Parents = { "GoblinDecay" },
            Levels = { { Cost = 500, Values = { Chance = 10 } } }
        }
    },

    Choices = {
        StatFocus = { "CritChance", "DotDamage" },
        Element = { "GaleDamage", "TerraDamage", "FlameDamage", "HydroDamage", "LightDamage", "DarkDamage" }
    },

    Options = {
        -- Unit ids the player wants favored first (FavoredPriority)
        FavoredPriority = { Kind = "UnitList", Node = "FavoredPriority", MaxItems = 3 }
    },

    Tuning = {
        Favored = {
            FirstDelay = 20, -- seconds into the game before the first pick
            Interval = 45, -- seconds from one pick to the next
            Duration = 15,
            Count = 1, -- units favored at once
            Scale = 1.25,
            Buffs = { Damage = 25, SPA = -10, Range = 10, CritChance = 10 },

            AuraRange = 20, -- studs
            AuraFraction = 0.5, -- nearby units get this much of the favored buffs

            MaxStored = 30,
            StoreTypes = { "Basic", "Flying", "Elite" }, -- bosses never get stored
            RespawnSpacing = 0.25, -- seconds between respawns
            StoredRewards = {
                { Asset = "TraitReroll", Amount = 1, Chance = 2 },
                { Asset = "Gem", Amount = 5, Chance = 10 }
            },
            EliteRewards = {
                { Asset = "TraitReroll", Amount = 1, Chance = 15 },
                { Asset = "Gem", Amount = 25, Chance = 50 }
            }
        },

        Goblin = {
            -- Stand-in until we have a goblin model: uses this map's first enemy of this
            -- kind
            EnemyType = "Basic",
            ModelName = nil, -- set to the goblin model's name once it exists
            Name = "Treasure Goblin",
            HealthMultiplier = 3, -- times a normal enemy of the wave
            SpeedMultiplier = 1.5,
            Scale = 1.2,
            SpawnDelay = 3, -- seconds after the wave starts
            Rewards = {
                { Asset = "Gold", Amount = 500 },
                { Asset = "Gem", Amount = 25 }
            },
            BossScale = 1.5,
            BossRewardMultiplier = 5
        }
    }
}
