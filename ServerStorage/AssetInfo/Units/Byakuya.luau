local Info = {}

-- Only SkillInfo is read from here; everything else comes from the sheet. Timings are
-- summed from the task.wait chain in each UnitVisualEffects/Byakuya/<Skill> module so
-- each tick lands under its visual hit. Both sides scale by attack speed. Skill1/Skill2
-- teleport to the enemy (0.05s), attack, then teleport home (0.05s); the last tick delay
-- / after delay covers the trip home so the attack ends as he lands back. Skill3 stays in
-- place.
Info.SkillInfo = {
    -- Four slashes: Slash at 0.3s, Slash1 at 0.65s, Slash2 at 0.95s, Tp1/Tp2 flashes,
    -- Slash3 at 2.1s, back home at 2.65s
    ["Skill1"] = {
        DelayBeforeAttack = 0.05 + 0.25,
        DelayBetweenTicks = { 0.35, 0.3, 0.35 + 0.5 + 0.3, 0.5 + 0.05 },
        Ticks = 4,

        DelayAfterAttack = 0
    },

    -- Petal Execution spin: Spin at 0.25s, back home at 1.9s. Also the follow-up for
    -- $ByakuyaPassive1 and $ByakuyaAbility2
    ["Skill2"] = {
        DelayBeforeAttack = 0.05 + 0.2,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1.6 + 0.05
    },

    -- Blossoming Slash, from his own spot: Slashs at 1.05s, Slashs1 at 1.55s, ends at
    -- 1.95s. No sheet row lists Skill3, so its hitbox comes from here (Cone size is the
    -- angle in degrees)
    ["Skill3"] = {
        DisplayName = "Blossoming Slash",
        HitboxType = "Cone",
        HitboxSize = 200,
        DelayBeforeAttack = 1.05,
        DelayBetweenTicks = { 0.5, 0.4 },
        Ticks = 2,

        DelayAfterAttack = 0
    }
}

return Info
