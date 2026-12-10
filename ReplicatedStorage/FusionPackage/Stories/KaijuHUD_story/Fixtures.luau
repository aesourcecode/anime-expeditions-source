-- Isolated UI Labs data. Never writes to the player's game replica.
return {
    Clear = { SessionTime = 100, LaneTimes = {}, KaijuHUD = {} },
    Approaching = { SessionTime = 100, LaneTimes = { Kaiju = 115, Homunculi = 118 }, MergeTime = 118, KaijuHUD = {} },
    Imminent = { SessionTime = 100, LaneTimes = { Kaiju = 102, Homunculi = 103 }, MergeTime = 103, KaijuHUD = {} },
    Waiting = { SessionTime = 100, LaneTimes = { Kaiju = 98 }, KaijuHUD = { RoarTimes = { Kaiju = 103 } } },
    Merging = {
        SessionTime = 100,
        LaneTimes = {},
        KaijuHUD = { Clash = { Status = "Merging", StartedAt = 99.5, EndsAt = 101, CooldownEnd = 104 } }
    },
    Roaring = {
        SessionTime = 100,
        LaneTimes = {},
        KaijuHUD = { Clash = { Status = "Roaring", StartedAt = 99, EndsAt = 101, CooldownEnd = 102 } }
    },
    Cooldown = {
        SessionTime = 102,
        LaneTimes = {},
        KaijuHUD = { Clash = { Status = "Merging", StartedAt = 99.5, EndsAt = 101, CooldownEnd = 104 } }
    },
    Envy = {
        SessionTime = 100,
        LaneTimes = { Kaiju = 112, Homunculi = 115 },
        MergeTime = 115,
        KaijuHUD = { Envy = { Status = "Hidden", StartedAt = 96, EndsAt = 106 } }
    },
    Found = {
        SessionTime = 100,
        LaneTimes = {},
        KaijuHUD = { Envy = { Status = "Found", ChangedAt = 99, FoundBy = "PlayerDisplayNameWithLongText" } }
    },
    Escaped = { SessionTime = 100, LaneTimes = {}, KaijuHUD = { Envy = { Status = "Escaped", ChangedAt = 99 } } },
    Expired = { SessionTime = 110, LaneTimes = {}, KaijuHUD = { Envy = { Status = "Escaped", ChangedAt = 99 } } }
}
