local Info = {}

Info.SkillInfo = {
    -- Warrior Strike: First Impact at .8, ground impact at ~3.6s
    ["Skill1"] = {
        DelayBeforeAttack = 0.8,
        DelayBetweenTicks = 2.2,
        Ticks = 2,
        DelayAfterAttack = 1,
        AttackSpeed = 1.2
    },
    -- Final flash: beam fires at 2.3, held until beam fade at 4.3; return sequence ends
    -- ~5.04 + linger
    ["Skill2"] = {
        DelayBeforeAttack = 2.3,
        DelayBetweenTicks = 0.67,
        Ticks = 4,
        DelayAfterAttack = 1.55,
        AttackSpeed = 1.2
    },
    -- Dirty fireworks: punch at 1.233, orb impacts ~2.3 - 2.6, Dirty boom 4.05, firework
    -- impacts ~4.6 + linger
    ["Skill3"] = {
        DelayBeforeAttack = 1.23,
        DelayBetweenTicks = 1.12,
        Ticks = 4,
        DelayAfterAttack = 1.2,
        AttackSpeed = 1.5
    }
}

return Info
