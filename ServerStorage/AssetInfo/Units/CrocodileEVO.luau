local Info = {}

-- Info.ViewportOffset = CFrame.new(0, 0.75, 0)
Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1.317,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1.76
    },
    ["Skill2"] = {
        DelayBeforeAttack = 1.3,
        DelayBetweenTicks = 0.5,
        Ticks = 2,
        DelayAfterAttack = 0.58
    },
    ["Skill3"] = {
        DelayBeforeAttack = 0.467,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.75 + 0.9
    },
    ["Tornado"] = {
        DelayBeforeAttack = 0,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 5
    },
    ["ToggleStart"] = {
        DelayBeforeAttack = 0.767,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.1 + 0.133 + 3
    },
    ["ToggleEnd"] = {
        DelayBeforeAttack = 0,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1
    }
}

return Info
