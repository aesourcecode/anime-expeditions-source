local Info = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1.633 + 0.45,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    ["Skill2"] = {
        DelayBeforeAttack = 2,
        DelayBetweenTicks = { 0.2, 0.2, 0.2, 0 },
        Ticks = 4,
        DelayAfterAttack = 0.167 + 0.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 1.7,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.777 + 0.5
    }
}

return Info
