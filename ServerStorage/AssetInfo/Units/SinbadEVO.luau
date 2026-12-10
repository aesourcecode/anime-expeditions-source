local Info = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.15 + 1 + 0.5 + 0.15 + 0.25,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    ["Skill2"] = {
        DelayBeforeAttack = 0.05 + 0.3 + 0.3,
        DelayBetweenTicks = 1,
        Ticks = 2,
        DelayAfterAttack = 0.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 0.25 + 0.1 + 1.25 + 0.25,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    ["Skill4"] = {
        DelayBeforeAttack = 0.35,
        DelayBetweenTicks = 0.3125,
        Ticks = 4,
        DelayAfterAttack = 0.5
    }
}

return Info
