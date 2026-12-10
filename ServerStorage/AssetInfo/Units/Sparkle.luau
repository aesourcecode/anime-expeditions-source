local Info = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.6 + 0.1,
        DelayBetweenTicks = 0.633,
        Ticks = 4,
        DelayAfterAttack = 0.1 + 1.15
    },
    ["Skill2"] = {
        DelayBeforeAttack = 0.45 + 0.25,
        DelayBetweenTicks = 1.45,
        Ticks = 3,
        DelayAfterAttack = 0.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 0.05 + 0.4 + 0.4 + 1.05,
        DelayBetweenTicks = 0.6,
        Ticks = 2,
        DelayAfterAttack = 0.5
    },
    ["Skill4"] = {
        DelayBeforeAttack = 2.9,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1
    }
}

return Info
