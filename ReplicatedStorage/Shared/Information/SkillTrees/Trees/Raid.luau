--[[

Raid

The Raid expedition skill tree. See SkillTrees for how the numbers work.

--]]

return {
    Id = "Raid",
    Name = "Raids",
    Gamemode = "Raid",
    Order = 2,

    Branches = {
        Banners = { Name = "Banners", Order = 1 },
        Gates = { Name = "Gates", Order = 2 },
        Nests = { Name = "Nests", Order = 3 }
    },

    Nodes = {
        -- Banners
        Banners = {
            Name = "Banners",
            Description = "Enemies have a chance to spawn holding a banner",
            Branch = "Banners",
            Parents = {},
            Levels = { { Cost = 100 } }
        },
        BannerAura = {
            Name = "Banner Aura",
            Description = "Dropped banners can be equipped on units, giving them a damage buff aura for {Duration}s",
            Branch = "Banners",
            Parents = { "Banners" },
            Levels = { { Cost = 250, Values = { Duration = 60 } } }
        },
        BannerShield = {
            Name = "Shielded Bearers",
            Description = "Banner holders spawn with a {Shield} shield",
            Branch = "Banners",
            Parents = { "BannerAura" },
            Levels = { { Cost = 500, Values = { Shield = 100 } } }
        },
        BannerStacking = {
            Name = "Banner Legion",
            Description = "{ExtraHolders} more banner holders can spawn at once, and banner effects stack",
            Branch = "Banners",
            Parents = { "BannerAura" },
            Levels = { { Cost = 500, Values = { ExtraHolders = 1 } } }
        },
        BannerChallenge = {
            Name = "Banner Challenge",
            Description = "Challenge dropped banners. A challenged banner attaches to a newly spawned enemy and makes it invulnerable for {Duration}s. Other enemies in range become elites with massive health, and killing them gives increased rewards",
            Branch = "Banners",
            Parents = { "BannerAura" },
            Levels = { { Cost = 500, Values = { Duration = 60 } } }
        },

        -- Gates
        Gates = {
            Name = "Gates",
            Description = "Gates have a chance to appear when a match is complete. Gate tiers scale with the act",
            Branch = "Gates",
            Parents = {},
            Levels = { { Cost = 100 } }
        },
        GateTotems = {
            Name = "Totem Gates",
            Description = "Gates increase the effectiveness of totems based on gate rank, but reduce rewards on the same scale",
            Branch = "Gates",
            Parents = { "Gates" },
            Levels = { { Cost = 250 } }
        },
        CorruptedGates = {
            Name = "Corrupted Gates",
            Description = "Gates have a {Chance}% chance to be corrupted. Corrupted gates halve the effectiveness of totems but give rewards based on gate rank",
            Branch = "Gates",
            Parents = { "Gates" },
            Levels = { { Cost = 250, Values = { Chance = 10 } } }
        },
        GateSpawnChance = {
            Name = "Gate Sightings",
            Description = "Increase the chance of a gate spawning on clear by {Percent}%",
            Branch = "Gates",
            Parents = { "GateTotems", "CorruptedGates" },
            Levels = {
                { Cost = 500, Values = { Percent = 20 } },
                { Cost = 750, Values = { Percent = 40 } },
                { Cost = 1000, Values = { Percent = 60 } }
            }
        },

        -- Nests
        Nests = {
            Name = "Enemy Nests",
            Description = "Enemy nests have a chance to appear during a match",
            Branch = "Nests",
            Parents = {},
            Levels = { { Cost = 100 } }
        },
        NestShockwave = {
            Name = "Nest Shockwave",
            Description = "Defeating a nest sends out a shock wave that slows all enemies and gives units in range {Relocations} relocation command",
            Branch = "Nests",
            Parents = { "Nests" },
            Levels = { { Cost = 250, Values = { Relocations = 1 } } }
        },
        NestWeakened = {
            Name = "Exhausted Nests",
            Description = "After spawning {EnemyCount} enemies, nests take increased damage and spawn debuffed enemies",
            Branch = "Nests",
            Parents = { "NestShockwave" },
            Levels = { { Cost = 500, Values = { EnemyCount = 20 } } }
        },
        NestEmpowered = {
            Name = "Swelling Nests",
            Description = "After spawning {EnemyCount} enemies, nests gain HP and buff their spawns. Each time this happens, {RewardPercent}% more rewards drop",
            Branch = "Nests",
            Parents = { "NestShockwave" },
            Levels = { { Cost = 500, Values = { EnemyCount = 20, RewardPercent = 10 } } }
        },
        SecondNest = {
            Name = "Elite Nest",
            Description = "After spawning {EnemyCount} enemies, a second nest appears that spawns fewer but elite enemies",
            Branch = "Nests",
            Parents = { "NestShockwave" },
            Levels = { { Cost = 500, Values = { EnemyCount = 20 } } }
        }
    },

    Choices = {
        GateType = { "GateTotems", "CorruptedGates" }
    }
}
