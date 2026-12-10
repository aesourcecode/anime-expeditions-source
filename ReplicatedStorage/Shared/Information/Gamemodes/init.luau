local Gamemodes = {
    SoulFurnace = require(script.SoulFurnace),
    WinterGamemode = require(script.WinterGamemode),
    FourthGate = require(script.FourthGate),
    ["Story"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = true,
        -- CanSkipActProgression = true,

        RequiresActProgression = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        RequiredMapType = "Story",
        Config = { -- QueueData config the player can edit
            MapName = "FlowerForest",
            ActName = "Act 1",
            Difficulty = "Normal"
        }
    },
    ["Challenge"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        MatchmakingParseQueueId = function(player: Player, queueData: {}, queueId: string)
            return `{queueId}-{queueData.ChallengeType}-{queueData.ChallengeIndex}`
        end,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        RequiredMapType = "Challenge",
        Config = {
            MapName = "FlowerForest",
            ActName = "Act 1",
            Difficulty = "Normal",

            ChallengeType = "Regular",
            ChallengeIndex = "1"
        }
    },
    ["Infinite"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = false,
        RequiresMapProgression = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        RequiredMapType = "Infinite",
        Config = { -- QueueData config the player can edit
            MapName = "FlowerForest",
            Difficulty = "Normal"
        }
    },
    ["Tournament"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = false,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 1,

        RequiredMapType = "Tournament",
        Config = { -- QueueData config the player can edit
            MapName = "FlowerForest"
        }
    },
    ["TowerOfGod"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = false,
        NextAllowed = true,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 1,

        RequiredMapType = "TowerOfGod",
        Config = { -- QueueData config the player can edit
            MapName = "FlowerForest"
        },
        Update = 1
    },
    ["Raid"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = true,

        RequiresActProgression = true,
        FirstActEntryOnly = false,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 6,

        RequiredLevel = 25,

        RequiredMapType = "Raid",
        Config = {
            MapName = "FlowerForest",
            ActName = "Act 1",
            Difficulty = "Normal"
        }
    },
    ["Mastery"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = true,
        RequiresMapProgression = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        RequiredMapType = "Mastery",
        Config = {
            MapName = "FlowerForest",
            ActName = "Act 1",
            Difficulty = "Normal"
        }
    },
    ["Expedition"] = {
        ClientCanCreateQueue = false,
        MatchmakingEnabled = true,
        MatchmakingParseQueueId = function(player: Player, queueData: {}, queueId: string)
            return `{queueId}-{queueData.DifficultyLevel}`
        end,
        NextAllowed = false,
        RequiresMapProgression = true,

        DisableFriendJoining = true, -- Too many client-specific rendering cases, can solve later.

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        RequiredLevel = 20,
        RequiredMapType = "Expedition",

        Config = {
            MapName = "SchoolGroundsExpedition",
            ActName = "Act 1",
            Difficulty = "Normal",
            DifficultyLevel = 1
        }
    },
    ["Sandbox"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = false,
        NextAllowed = false,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        Config = {
            MapName = "FlowerForest",
            ActName = "Act 1",
            Difficulty = "Normal"
        }
    },
    ["Trial"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = false,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 1,

        Config = {
            TrialUnit = "Ichigo",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    },
    ["IchigoResurrection"] = {
        ClientCanCreateQueue = false,
        MatchmakingEnabled = false,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 1,
        Update = 4,

        Config = {
            TrialUnit = "IchigoResurrection",
            MapName = "HuecoMundo",
            Difficulty = "Hard"
        }
    },
    ["Portal"] = {
        ClientCanCreateQueue = false,
        MatchmakingEnabled = false,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        Config = {
            MapName = "EnelPortalMap",
            ActName = "1",
            Difficulty = "Hard"
        }
    },

    ["Rift"] = {
        ClientCanCreateQueue = false,
        MatchmakingEnabled = false,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        RequiredMapType = "Rift",
        Config = {
            MapName = "StarrkRift",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    },

    ["Event"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 1,

        Config = {
            MapName = "CreatorSpotlight",
            ActName = "Act 1",
            Difficulty = "Normal"
        }
    },
    ["VillainInvasion"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = true,
        MapLocked = true,

        RequiresActProgression = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        Config = {
            MapName = "VillainInvasion",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    },
    ["EclipseEvent"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        Config = {
            MapName = "SchoolGrounds",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    },
    ["GoldenHourEvent"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        RequiredMapType = "Story",
        Config = { -- QueueData config the player can edit
            MapName = "FlowerForest",
            ActName = "Act 1",
            Difficulty = "Normal"
        }
    },
    ["InfernalCult"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        Config = {
            MapName = "SchoolGrounds",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    },

    ["BossRush"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = false,
        MapLocked = true,
        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        RequiredLevel = 40,

        Config = {
            MapName = "BeniBossRush",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    },

    ["KaijuEvent"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = true,
        NextAllowed = false,
        MapLocked = true,
        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,

        Config = {
            MapName = "KaijuEvent",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    },

    ["CthulhuEvent"] = {
        ClientCanCreateQueue = true,
        MatchmakingEnabled = false,
        NextAllowed = false,
        MapLocked = true,
        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 4,
        RequiredLevel = 3,
        Config = {
            MapName = "CthulhuEvent",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    },

    ["HalloweenTrick"] = {
        ClientCanCreateQueue = false,
        -- Party create / SetQueueData from clients is rejected; HalloweenDoors starts
        -- server-side.
        IgnoreClientQueueData = true,
        MatchmakingEnabled = false,
        NextAllowed = false,
        MapLocked = true,

        QueueDurationBeforeDestroy = 60,
        MaxPlayers = 1,

        RequiredMapType = "Story",
        Config = {
            MapName = "SchoolGrounds",
            ActName = "Act 1",
            Difficulty = "Hard"
        }
    }
}

export type Gamemode = keyof<typeof(Gamemodes)>

return Gamemodes
