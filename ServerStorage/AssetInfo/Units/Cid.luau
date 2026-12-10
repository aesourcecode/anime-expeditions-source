local Info = {}

-- Only SkillInfo is read from here; everything else comes from the sheet. Timings are
-- summed from the task.wait chain in each UnitVisualEffects/Cid/<Skill> module so each
-- tick lands under its visual hit. Both sides scale by attack speed.
Info.SkillInfo = {
    -- Basic attack: Charge at 0.35s, leaps at 1.5s, Floor Expl as he lands at 2.25s, back
    -- home at 3.25s. The after-delay covers the wait before the trip home
    ["Skill1"] = {
        DelayBeforeAttack = 0.35 + 1.15 + 0.75,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1
    },

    -- Floor and the dash at 0.55s, Slash at 0.8s, back home at 1.5s
    ["Skill2"] = {
        DelayBeforeAttack = 0.55 + 0.25,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.7
    },

    -- Shadow teleport onto the target at 0.1s, SkyHover at 0.3s, Down at 0.8s,
    -- FloorImpact at 0.92s, back home at 1.62s
    ["Skill3"] = {
        DelayBeforeAttack = 0.1 + 0.02 + 0.18 + 0.5 + 0.12,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.7
    },

    -- Charge at 0.45s, Nuke at 2.3s, FloorImpact at 3.3s. The module returns right at the
    -- impact, so the after-delay is what keeps it on screen
    ["Skill4"] = {
        DelayBeforeAttack = 0.45 + 1.85 + 1,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    }
}

return Info
