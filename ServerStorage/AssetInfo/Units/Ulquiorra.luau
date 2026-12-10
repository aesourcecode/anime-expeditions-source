local Info = {}

-- Only SkillInfo (and ViewportOffset) are read from here; everything else comes from the
-- sheet. Timings are summed from the task.wait chain in each
-- UnitVisualEffects/Ulquiorra/<Skill> module so each tick lands under its visual hit.
-- Both sides scale by attack speed. Each module returns right at its hit, so the
-- after-delay is what keeps the impact on screen before the next VFX (e.g.
-- UlquiorraPassive2's follow-up) replaces it.
Info.SkillInfo = {
    -- Spear stab: Start FX at 0.7s, Stab at 3.0s, Explosion on the target at 3.4s
    ["Skill1"] = {
        DelayBeforeAttack = 0.7 + 2.3 + 0.4,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },

    -- Cero (Cone): arm charge at 0.5s, Cero fires at 1.0s
    ["Skill2"] = {
        DelayBeforeAttack = 0.5 + 0.5,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },

    -- Spear throw (Circle): Start FX at 0.7s, throw at 2.8s, 0.25s flight, Explosion on
    -- the target at 3.05s. Also UlquiorraPassive2's follow-up, which starts once the
    -- regular Skill3 ends
    ["Skill3"] = {
        DelayBeforeAttack = 0.7 + 2.1 + 0.25,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    }
}

return Info
