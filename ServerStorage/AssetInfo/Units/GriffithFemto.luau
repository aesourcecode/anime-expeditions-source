local Info = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1.55,
        DelayBetweenTicks = { 0.45, 0.3, 0.55, 0.5, 0 },
        Ticks = 5,
        DelayAfterAttack = 1.8
    },
    ["Skill2"] = {
        DelayBeforeAttack = 1.35 + 0.35,
        DelayBetweenTicks = 0.75,
        Ticks = 4,
        DelayAfterAttack = 0.25
    }
}

return Info
