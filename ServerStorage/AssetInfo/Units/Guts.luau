local Info = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.25 + 0.2,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1
    },
    ["Skill2"] = {
        DelayBeforeAttack = 1.2 + 0.1 + 0.45,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1
    },
    ["Skill3"] = {
        DelayBeforeAttack = 0.65 + 1.05 + 0.4,
        DelayBetweenTicks = 1 / 6,
        Ticks = 6,
        DelayAfterAttack = 1
    }
}

return Info
