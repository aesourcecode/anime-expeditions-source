-- [Label] = replica sub-keys that no Fusion dependent reads; kept out of the imported
-- state entirely. If UI starts reading a key, remove it from here.
return {
    GameEnemies = {
        WaypointIndex = true,
        PathIndex = true,
        PathProgress = true,
        Speed = true,
        DefaultSpeed = true,
        ForcedCFrame = true,
        Reversed = true,
        WalkAnimationName = true,
        WalkAnimationSpeed = true,
        Finished = true,
        Untargetable = true,
        Debuffs = true
    },

    GameUnits = {
        IsAttacking = true,
        IsMoving = true,
        TargetID = true,
        IdleAnimationName = true,
        CurrentForm = true,
        StunImmune = true,
        PassivesDisabled = true,
        AbilitiesDisabled = true,
        ModelEffects = true,
        PlacedAt = true,
        TraitAuraHidden = true,
        TargetPriorityLocked = true,
        DefaultSpeed = true
    },

    GameSummons = {
        WaypointIndex = true,
        PathIndex = true,
        PathProgress = true,
        Speed = true,
        DefaultSpeed = true,
        ForcedCFrame = true,
        Reversed = true,
        WalkAnimationName = true,
        WalkAnimationSpeed = true,
        Finished = true,
        Untargetable = true,
        Debuffs = true
    }
}
