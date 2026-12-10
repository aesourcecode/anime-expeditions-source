local Info = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.6 + 0.04 + 0.01 + 0.7,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1 + 0.6
    },
    ["Skill2"] = {
        DelayBeforeAttack = 0.3 + 0.9 + 0.9 + 0.9 + 0.1 + 0.27,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 0.35 + 1.75 + 0.7,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    }
}

return Info
