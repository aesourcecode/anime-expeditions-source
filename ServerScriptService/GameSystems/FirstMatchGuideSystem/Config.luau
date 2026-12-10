-- Match-scoped onboarding. Access controls the current Studio rollout separately.
return table.freeze({
    Enabled = true,
    AllowedGamemodes = { Story = true },
    InitialPlacementDelay = 8,
    CheckInterval = 0.1,
    ThreatSeconds = 12,
    ThreatRemainingFraction = 0.3,
    RecoveryCooldown = 8, -- Real seconds after a prompt closes; unaffected by game speed.
    LeakAreaRadius = 14, -- Horizontal studs; suppress shown leak areas for this match attempt.
    ClientHeartbeatTimeout = 15,
    PlacementAttempts = 80,
    PlacementSearchRadius = 14,
    ReplanInterval = 0.5,
    -- Repeat the last lesson for every later recovery.
    PlacementLessons = {
        { UpgradeCount = 2, ReserveUpgradeYen = true },
        { UpgradeCount = 1, ReserveUpgradeYen = false }
    }
})
