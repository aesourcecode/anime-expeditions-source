local Info = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1.26,
        DelayBetweenTicks = { 0.5, 0 },
        Ticks = 2,
        DelayAfterAttack = 0.8 + 0.5
    },
    ["Skill2"] = {
        DelayBeforeAttack = 1.5,
        DelayBetweenTicks = { 0.45, 1.3, 0 },
        Ticks = 3,
        DelayAfterAttack = 0.75 + 0.25 + 0.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 1.08,
        DelayBetweenTicks = { 1.6, 0 },
        Ticks = 2,
        DelayAfterAttack = 0.6 + 0.5
    }
}

return Info
