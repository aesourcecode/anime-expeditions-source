local Info = {}

Info.ViewportOffset = CFrame.new(0, 0.75, -1) * CFrame.fromOrientation(0, -0.5, 0)
-- Gates 3 & 4 swap to this model, which needs the opposite turn and no height/depth
-- offset
Info.TransformationViewportOffsets = {
    RockLeeTransformation = CFrame.new(0, 0.75, -1) * CFrame.fromOrientation(0, -0.5, 0)
}
-- The shiny transformed model sits differently from the normal one, so it takes its own
-- turn
Info.ShinyTransformationViewportOffsets = {
    RockLeeTransformation = CFrame.new(0, 0.75, -1) * CFrame.fromOrientation(0, -0.5, 0)
}

-- Timings are summed from the task.wait chain in each UnitVisualEffects/RockLee/<Skill>
-- module so each tick lands under its visual hit. Both sides scale by attack speed. Every
-- skill dashes to the target and snaps back home at the end; the last tick delay covers
-- the rest of the animation so the attack ends as he lands back. Skill2/Skill3 have no
-- sheet row, so their hitbox lives here (PassiveUtils:GetSkillHitbox reads it); with no
-- HitboxSize they use the unit's own
Info.SkillInfo = {
    -- Kick at 1.6s, Impact at 2.7s, ends at 3.3s
    ["Skill1"] = {
        DelayBeforeAttack = 1.6,
        DelayBetweenTicks = { 0.7 + 0.4, 0.6 },
        Ticks = 2,

        DelayAfterAttack = 0
    },

    -- One-Man Lotus, from $RockLeePassive2's first gate: MainSpin at 2.0s, EmitEndSpin at
    -- 3.2s, Punch at 4.0s, back home at 5.0s
    ["Skill2"] = {
        DisplayName = "One-Man Lotus",
        HitboxType = "Circle",
        DelayBeforeAttack = 1.5 + 0.5,
        DelayBetweenTicks = { 1.2, 0.8, 1 },
        Ticks = 3,

        DelayAfterAttack = 0
    },

    -- Release of Pain, used while Gates 3 & 4 are released: lands at 1.65s (the jump
    -- starts at 0.35s and takes 1.3s), Boom at 1.75s, back home at 2.75s. Officially a
    -- Circle (what the indicator shows); $RockLeePassive2 adds a Full hitbox on top, so
    -- it also hits every enemy in range
    ["Skill3"] = {
        DisplayName = "Release of Pain",
        HitboxType = "Circle",
        DelayBeforeAttack = 0.35 + 1.3,
        DelayBetweenTicks = { 0.1, 1 },
        Ticks = 2,

        DelayAfterAttack = 0
    }
}

return Info
