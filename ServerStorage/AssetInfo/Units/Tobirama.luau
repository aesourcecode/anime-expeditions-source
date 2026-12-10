local Info = {}

Info.ViewportOffset = CFrame.new(0, 0.5, -1.2)

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1.9,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.75 + 0.5
    },
    ["Skill2"] = {
        DelayBeforeAttack = 0.8,
        DelayBetweenTicks = { 0.6, 0.25, 0 },
        Ticks = 3,
        DelayAfterAttack = 0.25
    },
    ["Skill3"] = {
        DelayBeforeAttack = 1.4,
        DelayBetweenTicks = { 0.2, 0.2, 0 },
        Ticks = 3,
        DelayAfterAttack = 0.95 + 0.5
    }
}

return Info
