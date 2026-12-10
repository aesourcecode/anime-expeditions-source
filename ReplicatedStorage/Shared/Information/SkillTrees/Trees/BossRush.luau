--[[

BossRush

The BossRush expedition skill tree. See SkillTrees for how the numbers work.

--]]

return {
    Id = "BossRush",
    Name = "Boss Rush",
    Gamemode = "BossRush",
    Order = 4,

    Branches = {
        AutoClear = { Name = "Auto Clear", Order = 1 },
        Contracts = { Name = "Contracts", Order = 2 },
        Hordes = { Name = "Hordes", Order = 3 },
        Shrines = { Name = "Shrines", Order = 4 }
    },

    Nodes = {
        AutoClear = {
            Name = "Auto Clear",
            Description = "Send units from your hotbar into a gate to clear it automatically. Auto clear unlocks after {ManualClears} manual clear, and up to {MaxUnits} units can be sent at once",
            Branch = "AutoClear",
            Parents = {},
            Levels = { { Cost = 100, Values = { ManualClears = 1, MaxUnits = 5 } } }
        },

        -- Contracts
        Contracts = {
            Name = "Contracts",
            Description = "At the start of a boss rush, players can choose a contract",
            Branch = "Contracts",
            Parents = { "AutoClear" },
            Levels = { { Cost = 250 } }
        },
        ContractModifier = {
            Name = "Double Modifier",
            Description = "Contracts add a second modifier but give increased rewards",
            Branch = "Contracts",
            Parents = { "Contracts" },
            Levels = { { Cost = 500 } }
        },
        SecondContract = {
            Name = "Second Contract",
            Description = "Players can choose a second contract",
            Branch = "Contracts",
            Parents = { "ContractModifier" },
            Levels = { { Cost = 750 } }
        },
        ContractObjectives = {
            Name = "Contract Objectives",
            Description = "Contracts now have objectives",
            Branch = "Contracts",
            Parents = { "SecondContract" },
            Levels = { { Cost = 1000 } }
        },
        ObjectiveFailPenalty = {
            Name = "Safe Contracts",
            Description = "Contracts give diminished rewards when an objective fails",
            Branch = "Contracts",
            Parents = { "ContractObjectives" },
            Levels = { { Cost = 1000 } }
        },
        ObjectiveBonus = {
            Name = "Risky Contracts",
            Description = "Contracts give increased rewards when an objective is completed, but debuff your units",
            Branch = "Contracts",
            Parents = { "ContractObjectives" },
            Levels = { { Cost = 1000 } }
        },

        -- Hordes
        Hordes = {
            Name = "Hordes",
            Description = "Between waves {FirstWave} and {LastWave} there is a random chance for a horde to spawn each wave, up to {MaxPerMatch} times per match",
            Branch = "Hordes",
            Parents = { "AutoClear" },
            Levels = { { Cost = 250, Values = { FirstWave = 3, LastWave = 15, MaxPerMatch = 3 } } }
        },
        MergedBossBuff = {
            Name = "Merged Bounty",
            Description = "Killing the merged boss gives all units a DMG buff for the rest of the stage",
            Branch = "Hordes",
            Parents = { "Hordes" },
            Levels = { { Cost = 500 } }
        },
        PreMergeBuff = {
            Name = "Early Bounty",
            Description = "Killing the horde before it merges gives all units a DMG buff for the rest of the stage",
            Branch = "Hordes",
            Parents = { "Hordes" },
            Levels = { { Cost = 500 } }
        },
        HordeTougher = {
            Name = "Hardened Horde",
            Description = "Hordes take reduced damage before they merge",
            Branch = "Hordes",
            Parents = { "MergedBossBuff" },
            Levels = { { Cost = 750 } }
        },
        HordeWeaker = {
            Name = "Brittle Horde",
            Description = "Hordes take more damage before they merge",
            Branch = "Hordes",
            Parents = { "PreMergeBuff" },
            Levels = { { Cost = 750 } }
        },
        HordeGuaranteed = {
            Name = "Guaranteed Hordes",
            Description = "Hordes are guaranteed to spawn on waves {Waves}",
            Branch = "Hordes",
            Parents = { "HordeTougher", "HordeWeaker" },
            Levels = { { Cost = 1000, Values = { Waves = { 6, 9, 12 } } } }
        },

        -- Shrines
        Shrines = {
            Name = "Shrines",
            Description = "At the start of a boss rush there is a chance for a shrine to spawn that players can interact with",
            Branch = "Shrines",
            Parents = { "AutoClear" },
            Levels = { { Cost = 250 } }
        },
        ShrineSpawnChance = {
            Name = "Shrine Sightings",
            Description = "Increase the shrine spawn chance",
            Branch = "Shrines",
            Parents = { "Shrines" },
            Levels = { { Cost = 500 } }
        },
        ShrineDeposit = {
            Name = "Yen Offering",
            Description = "Deposit yen into shrines to deal damage to enemies",
            Branch = "Shrines",
            Parents = { "ShrineSpawnChance" },
            Levels = { { Cost = 750 } }
        },
        SecondShrine = {
            Name = "Twin Shrines",
            Description = "When a shrine spawns, there is a small chance for a second one to spawn as well",
            Branch = "Shrines",
            Parents = { "ShrineDeposit" },
            Levels = { { Cost = 1000 } }
        },
        ShrineBlessings = {
            Name = "Overflowing Shrines",
            Description = "Shrines overflow with blessings, increasing the rewards they give",
            Branch = "Shrines",
            Parents = { "SecondShrine" },
            Levels = { { Cost = 1000 } }
        },
        ShrineCurses = {
            Name = "Cursed Shrines",
            Description = "Shrines can become cursed, risking negative effects for extra rewards on stage completion",
            Branch = "Shrines",
            Parents = { "SecondShrine" },
            Levels = { { Cost = 1000 } }
        }
    },

    Choices = {
        ContractRisk = { "ObjectiveFailPenalty", "ObjectiveBonus" },
        HordeBounty = { "MergedBossBuff", "PreMergeBuff" },
        ShrineFate = { "ShrineBlessings", "ShrineCurses" }
    }
}
