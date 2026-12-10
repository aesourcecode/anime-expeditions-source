local Info = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1 + 0.15,
        DelayBetweenTicks = 0.22,
        Ticks = 4,
        DelayAfterAttack = 0.5
    },
    ["Skill2"] = {
        DelayBeforeAttack = 0.9 + 0.5 + 0.5 + 0.35,
        DelayBetweenTicks = 1.3,
        Ticks = 3,
        DelayAfterAttack = 0.35
    },
    ["Skill3"] = {
        DelayBeforeAttack = 1.7 + 1.5 + 0.15,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    ["IceWall"] = {
        DelayBeforeAttack = 0,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 2 + 0.3
    }
}

return Info
