--[[

Portal

The Portal expedition skill tree. See SkillTrees for how the numbers work.

--]]

return {
    Id = "Portal",
    Name = "Portals",
    Gamemode = "Portal",
    Order = 5,

    Branches = {
        ChronoVoid = { Name = "ChronoVoid", Order = 1 },
        FactionBounties = { Name = "Faction Bounties", Order = 2 },
        Wisps = { Name = "Wisps", Order = 3 }
    },

    Nodes = {
        -- ChronoVoid
        ChronoVoid = {
            Name = "ChronoVoid",
            Description = "Between waves {FirstWave} and {LastWave} you can activate a ChronoVoid",
            Branch = "ChronoVoid",
            Parents = {},
            Levels = { { Cost = 100, Values = { FirstWave = 5, LastWave = 13 } } }
        },
        ChronoResistance = {
            Name = "Unravel",
            Description = "Killing a ChronoVoid enemy reduces later enemy resistances by {Reduction}x, up to {MaxStacks} times",
            Branch = "ChronoVoid",
            Parents = { "ChronoVoid" },
            Levels = { { Cost = 250, Values = { Reduction = 0.1, MaxStacks = 3 } } }
        },
        ChronoMoves = {
            Name = "Time Step",
            Description = "Move up to {MaxMoves} units during the ChronoVoid",
            Branch = "ChronoVoid",
            Parents = { "ChronoResistance" },
            Levels = { { Cost = 500, Values = { MaxMoves = 2 } } }
        },
        ChronoWeakness = {
            Name = "Exposed",
            Description = "Enemies also gain an elemental weakness",
            Branch = "ChronoVoid",
            Parents = { "ChronoResistance" },
            Levels = { { Cost = 500 } }
        },
        ChronoKillCount = {
            Name = "High Stakes",
            Description = "Killing fewer than {KillThreshold} enemies reduces overall stage drops, and killing more increases them",
            Branch = "ChronoVoid",
            Parents = { "ChronoMoves" },
            Levels = { { Cost = 1000, Values = { KillThreshold = 4 } } }
        },
        ChronoResistBoth = {
            Name = "Hardened Foes",
            Description = "Enemies resist both an element ({ElementResist}x) and an archetype ({ArchetypeResist}x) and drop additional rewards",
            Branch = "ChronoVoid",
            Parents = { "ChronoWeakness" },
            Levels = { { Cost = 1000, Values = { ElementResist = 0.85, ArchetypeResist = 0.15 } } }
        },

        -- Faction bounties
        FactionBounties = {
            Name = "Faction Bounties",
            Description = "Gain access to faction bounties",
            Branch = "FactionBounties",
            Parents = {},
            Levels = { { Cost = 100 } }
        },
        GuildQuests = {
            Name = "Guild Quests",
            Description = "Gain access to guild quests",
            Branch = "FactionBounties",
            Parents = { "FactionBounties" },
            Levels = { { Cost = 250 } }
        },
        BountySpawnChance = {
            Name = "Bounty Sightings",
            Description = "Increase the chance of the faction bounty monster spawning",
            Branch = "FactionBounties",
            Parents = { "FactionBounties" },
            Levels = { { Cost = 250 } }
        },
        SoloHunts = {
            Name = "Solo Hunts",
            Description = "Gain access to solo hunts",
            Branch = "FactionBounties",
            Parents = { "FactionBounties" },
            Levels = { { Cost = 250 } }
        },
        GuildQuestBuff = {
            Name = "Guild Morale",
            Description = "Completing milestone progress towards a guild quest gives all units a temporary DMG and SPA buff",
            Branch = "FactionBounties",
            Parents = { "GuildQuests" },
            Levels = { { Cost = 500 } }
        },
        CorruptedBounty = {
            Name = "Corrupted Bounty",
            Description = "The faction bounty monster can spawn corrupted with more HP and modifiers. Killing it gives rewards as if the bounty were {RankBonus} ranks higher",
            Branch = "FactionBounties",
            Parents = { "BountySpawnChance" },
            Levels = { { Cost = 500, Values = { RankBonus = 2 } } }
        },
        SoloHuntBuff = {
            Name = "Hunter's Focus",
            Description = "Completing milestone progress towards a hunt gives all units a temporary DMG and SPA buff",
            Branch = "FactionBounties",
            Parents = { "SoloHunts" },
            Levels = { { Cost = 500 } }
        },

        -- Wisps
        GreaterWisps = {
            Name = "Greater Wisps",
            Description = "Greater wisps have a chance to spawn every {WaveInterval} waves",
            Branch = "Wisps",
            Parents = {},
            Levels = { { Cost = 100, Values = { WaveInterval = 5 } } }
        },
        WispBlessings = {
            Name = "Lasting Blessings",
            Description = "Blessings last longer, and curses can be cleansed with {Takedowns} takedowns on the cursed unit",
            Branch = "Wisps",
            Parents = { "GreaterWisps" },
            Levels = { { Cost = 250, Values = { Takedowns = 50 } } }
        },
        WispBlessingOdds = {
            Name = "Blessed Odds",
            Description = "Increase the chance of greater wisps spawning and the odds of blessings over curses",
            Branch = "Wisps",
            Parents = { "WispBlessings" },
            Levels = { { Cost = 500 } }
        },
        WispCurseOdds = {
            Name = "Cursed Odds",
            Description = "Increase the chance of greater wisps spawning and the odds of curses over blessings",
            Branch = "Wisps",
            Parents = { "WispBlessings" },
            Levels = { { Cost = 500 } }
        },
        MinorWisps = {
            Name = "Minor Wisps",
            Description = "While a greater wisp is alive, minor wisps spawn and apply weaker effects",
            Branch = "Wisps",
            Parents = { "WispCurseOdds" },
            Levels = { { Cost = 1000 } }
        },
        CurseResistance = {
            Name = "Curse Ward",
            Description = "After being affected by a wisp {Times} times, units resist curses, increasing the chance and strength of blessings",
            Branch = "Wisps",
            Parents = { "WispBlessingOdds" },
            Levels = { { Cost = 1000, Values = { Times = 3 } } }
        }
    },

    Choices = {
        ChronoEdge = { "ChronoMoves", "ChronoWeakness" },
        FactionPath = { "GuildQuests", "SoloHunts" },
        FactionBuff = { "GuildQuestBuff", "SoloHuntBuff" },
        WispOdds = { "WispBlessingOdds", "WispCurseOdds" }
    }
}
