local Info = {}

Info.ViewportOffset = CFrame.new(0, 0.75, 0)
Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.65,
        DelayBetweenTicks = 0.47,
        Ticks = 4,
        DelayAfterAttack = 0.75
    },
    ["Skill2"] = {
        DelayBeforeAttack = 1.32,
        DelayBetweenTicks = 0.59,
        Ticks = 3,
        DelayAfterAttack = 1.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 2.0,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 2.9
    },
    ["Skill4"] = {
        DelayBeforeAttack = 0.53,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 2
    }
}

return Info
