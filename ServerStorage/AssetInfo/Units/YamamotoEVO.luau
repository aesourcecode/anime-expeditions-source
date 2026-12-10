local Info = {}

-- Info.ViewportOffset = CFrame.new(0, 0.75, 0)
Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.6 + 0.2,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1.4
    },
    ["Skill2"] = {
        DelayBeforeAttack = 0.7 + 0.3 + 0.15 + 0.2,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 2
    },
    ["Skill3"] = {
        DelayBeforeAttack = 0.1 + 0.3 + 0.2 + 0.6 + 0.5,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1
    },
    ["Skill4"] = {
        DelayBeforeAttack = 0.800,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 2
    }
}

return Info
