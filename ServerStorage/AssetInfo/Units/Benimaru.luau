local Info = {}

Info.ViewportOffset = CFrame.new(0, -2, 0)

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.383,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    ["Skill2"] = {
        DelayBeforeAttack = 3.083,
        DelayBetweenTicks = { 0.5, 0.417, 0.3, 0 },
        Ticks = 4,
        DelayAfterAttack = 0.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 0.717,
        DelayBetweenTicks = { 1.833, 0 },
        Ticks = 2,
        DelayAfterAttack = 0.5
    }
}

return Info
