local Info = {}

Info.ViewportOffset = CFrame.new(0, 0.25, 0)
Info.SkillInfo = {
    -- Rush combo: Attack1/2/3 emit at 0.20, 0.567, 1.067; tp return at 1.617 + linger to
    -- ~2.3
    ["Skill1"] = {
        DelayBeforeAttack = 0.2,
        DelayBetweenTicks = 0.43,
        Ticks = 3,
        DelayAfterAttack = 1.25
    },
    -- Sky beam: beam + ground hit at 1.317, explosion at 2.217; tp return at 2.55 +
    -- linger
    ["Skill2"] = {
        DelayBeforeAttack = 1.32,
        DelayBetweenTicks = 0.9,
        Ticks = 2,
        DelayAfterAttack = 0.85
    },
    -- Orb barrage: orbs fire from 2.967 over 1.25s window (~0.35s flight at speed 110),
    -- ExplosionEnd at 4.4 + linger to ~5.6
    ["Skill3"] = {
        DelayBeforeAttack = 3.3,
        DelayBetweenTicks = 0.37,
        Ticks = 4,
        DelayAfterAttack = 1.2
    },
    -- Transformation (no damage): Start 0, Middle burst 0.833, End emit 2.317 + linger to
    -- ~4.3
    ["Skill4"] = {
        DelayBeforeAttack = 0.83,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 3.5
    },
    ["Skill5"] = {
        DelayBeforeAttack = 1.5,
        DelayBetweenTicks = 1,
        Ticks = 10,
        DelayAfterAttack = 1.7
    }
}

return Info
