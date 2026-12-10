--[[

Story

The Story expedition skill tree. See SkillTrees for how the numbers work.

--]]

return {
    Id = "Story",
    Name = "Story",
    Gamemode = "Story",
    Order = 1,

    Branches = {
        Hordes = { Name = "Hordes", Order = 1 },
        UnitPools = { Name = "Unit Pools", Order = 2 },
        HazardZones = { Name = "Hazard Zones", Order = 3 }
    },

    Nodes = {
        -- Hordes
        HordeWaves = {
            Name = "Horde Waves",
            Description = "Every {WaveInterval} waves a horde wave spawns",
            Branch = "Hordes",
            Parents = {},
            Levels = { { Cost = 100, Values = { WaveInterval = 5 } } }
        },
        GorgedGhouls = {
            Name = "Gorged Ghouls",
            Description = "Hordes have a chance to spawn gorged ghouls, elites that move slowly, stun in one hit and drop runes",
            Branch = "Hordes",
            Parents = { "HordeWaves" },
            Levels = { { Cost = 250 } }
        },
        ChaosRunes = {
            Name = "Chaos Runes",
            Description = "Massively increase the chance for Chaos runes",
            Branch = "Hordes",
            Parents = { "GorgedGhouls" },
            Levels = { { Cost = 500 } }
        },
        SealingRunes = {
            Name = "Sealing Runes",
            Description = "Massively increase the chance for Sealing runes",
            Branch = "Hordes",
            Parents = { "GorgedGhouls" },
            Levels = { { Cost = 500 } }
        },
        HordeRewards = {
            Name = "Ghoul Bounty",
            Description = "Increase horde rewards based on the number of ghouls killed",
            Branch = "Hordes",
            Parents = { "GorgedGhouls" },
            Levels = { { Cost = 500 } }
        },
        GrandLich = {
            Name = "Grand Lich",
            Description = "The Grand Lich has a chance to spawn at any time once the wave is above {MinWave}",
            Branch = "Hordes",
            Parents = { "HordeRewards" },
            Levels = { { Cost = 1000, Values = { MinWave = 5 } } }
        },

        -- Unit pools
        UnitPools = {
            Name = "Unit Pools",
            Description = "Replaces your hotbar with unit pools you draw from during the match. Increases base rewards",
            Branch = "UnitPools",
            Parents = {},
            Levels = { { Cost = 100 } }
        },
        PoolCategoryChance = {
            Name = "Category Focus",
            Description = "Increase the chance of pulling from the selected category",
            Branch = "UnitPools",
            Parents = { "UnitPools" },
            Levels = { { Cost = 250 } }
        },
        PoolUpdateChance = {
            Name = "Update Focus",
            Description = "Increase the chance of pulling from the selected update",
            Branch = "UnitPools",
            Parents = { "UnitPools" },
            Levels = { { Cost = 250 } }
        },
        PoolRerolls = {
            Name = "Slot Rerolls",
            Description = "Every {KillsPerReroll} kills gain a slot reroll for a new unit. Start matches with {StartingRerolls}",
            Branch = "UnitPools",
            Parents = { "UnitPools", "PoolCategoryChance", "PoolUpdateChance" },
            Levels = { { Cost = 500, Values = { KillsPerReroll = 25, StartingRerolls = 3 } } }
        },
        OlderUpdateDamage = {
            Name = "Veteran Units",
            Description = "Units from older updates gain a DMG buff based on how old their update is",
            Branch = "UnitPools",
            Parents = { "PoolRerolls" },
            Levels = { { Cost = 750 } }
        },
        CategoryDamage = {
            Name = "Squad Bonus",
            Description = "Units gain a DMG buff based on how many other units from the same category are placed",
            Branch = "UnitPools",
            Parents = { "PoolRerolls" },
            Levels = { { Cost = 750 } }
        },
        PoolLoadouts = {
            Name = "Kitted Out",
            Description = "Units from the pool have a chance to spawn with both equipment and a trait",
            Branch = "UnitPools",
            Parents = { "PoolRerolls", "OlderUpdateDamage", "CategoryDamage" },
            Levels = { { Cost = 1000 } }
        },

        -- Hazard zones
        HazardZones = {
            Name = "Hazard Zones",
            Description = "Every {WaveInterval} waves a hazard zone appears. Gain access to the move unit command",
            Branch = "HazardZones",
            Parents = {},
            Levels = { { Cost = 100, Values = { WaveInterval = 3 } } }
        },
        ExtraZones = {
            Name = "Spreading Zones",
            Description = "Spawn an additional zone every {WaveInterval} waves. Increase rewards based on how many enemies die inside zones",
            Branch = "HazardZones",
            Parents = { "HazardZones" },
            Levels = { { Cost = 250, Values = { WaveInterval = 3 } } }
        },
        SmallerZones = {
            Name = "Compact Zones",
            Description = "Zones are smaller",
            Branch = "HazardZones",
            Parents = { "ExtraZones" },
            Levels = { { Cost = 500 } }
        },
        LargerZones = {
            Name = "Sprawling Zones",
            Description = "Zones are larger",
            Branch = "HazardZones",
            Parents = { "ExtraZones" },
            Levels = { { Cost = 500 } }
        },
        ZoneEscapeBuff = {
            Name = "Narrow Escape",
            Description = "Moving a unit out of a hazard zone gives it a temporary DMG and RNG buff, once per cycle",
            Branch = "HazardZones",
            Parents = { "ExtraZones" },
            Levels = { { Cost = 500 } }
        },
        MarkedEnemies = {
            Name = "Marked Enemies",
            Description = "Enemies inside zones have a chance to be marked, massively increasing their HP. The zone debuff grows stronger per marked enemy, and defeated marked enemies give increased rewards",
            Branch = "HazardZones",
            Parents = { "ZoneEscapeBuff" },
            Levels = { { Cost = 1000 } }
        }
    },

    Choices = {
        RuneFocus = { "ChaosRunes", "SealingRunes" },
        PoolFocus = { "PoolCategoryChance", "PoolUpdateChance" },
        ZoneSize = { "SmallerZones", "LargerZones" }
    }
}
