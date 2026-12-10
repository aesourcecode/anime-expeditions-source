local Rules = {
    -- Fixed world dimensions preserve the recorded 30-stud baseline across installs.
    World = {
        BaselineScale = 1.1957731246948243,
        ScaleMultiplier = 2.5,
        Height = 75,
        GroundOffset = 31.765096187591552,
        TargetRadius = 50
    },
    Presentation = {
        Color = Color3.fromRGB(120, 244, 170),
        VisualDuration = 4.25,
        BurstMaxAge = 0.35,
        Profiles = {
            ["Cthulhu.Slam"] = {
                Animation = "Slam",
                Impact = 28 / 24,
                Length = 3.75,
                Effect = "SlamVFX",
                AreaEffect = "GolemStomp",
                AreaEffectRadius = 10.7,
                MaxAreaScale = 1.5
            },
            ["Cthulhu.Roar"] = {
                Animation = "Roar",
                Impact = 1.5,
                Length = 3.5,
                Effect = "RoarVFX"
            }
        }
    },
    StageDuration = 300,
    StartingYen = 100000,
    BreakthroughThresholds = { 0.75, 0.5, 0.25 },
    YenPerBreakthrough = 50000,
    SlamYenLoss = 25000,
    WeaknessBonus = 0.20,
    WeaknessRotationSeconds = 6 * 3600, -- preserves the existing six-hour rotation
    WeaknessPool = { "Summons", "Burn", "Bleed", "Crit", "FollowUp", "Physical", "Magical" },
    ArenaRadius = 180, -- horizontal studs from CthulhuSpawn for free placement
    -- Initial telegraph tuning; the spec provides no radius or warning duration.
    Slam = { Radius = 9, Height = 6, Windup = 2.5, Interval = 3.25 },
    -- Retain the existing roar interval and stun duration pending balance sign-off.
    Roar = { Interval = 30, Duration = 2, Windup = 1.5 },
    -- Provisional values authorized by Ricky on 2026-10-04; tune after playtesting.
    Gaze = {
        Enabled = true,
        Interval = 24,
        Windup = 5,
        DamageReduction = 0.25,
        SPAIncrease = 0.25,
        InteractionRange = 10
    }
}

function Rules.GetWeakness(now)
    local slot = math.floor(now / Rules.WeaknessRotationSeconds)
    return Rules.WeaknessPool[(slot % #Rules.WeaknessPool) + 1], (slot + 1) * Rules.WeaknessRotationSeconds
end

function Rules.IsGazeConfigured(config)
    return type(config) == "table"
        and config.Enabled == true
        and type(config.Interval) == "number"
        and config.Interval >= 1
        and config.Interval <= 3600
        and type(config.Windup) == "number"
        and config.Windup >= 0.5
        and config.Windup <= 60
        and type(config.DamageReduction) == "number"
        and config.DamageReduction > 0
        and config.DamageReduction < 1
        and type(config.SPAIncrease) == "number"
        and config.SPAIncrease > 0
        and config.SPAIncrease <= 5
        and type(config.InteractionRange) == "number"
        and config.InteractionRange >= 1
        and config.InteractionRange <= 30
end

return Rules
