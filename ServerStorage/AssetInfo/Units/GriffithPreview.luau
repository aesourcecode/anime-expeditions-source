local Info = {}

Info.ViewportOffset = CFrame.new(0, 1, 0)

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.25 + 0.5 + 1.55,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    ["Skill2"] = {
        DelayBeforeAttack = 1.9,
        DelayBetweenTicks = 0.233,
        Ticks = 4,
        DelayAfterAttack = 0.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 0.25 + 0.9 + 0.2 + 0.8 + 0.2 + 0.45 + 0.75 + 0.1 + 0.1,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    ["LightningStrike"] = {
        DelayBeforeAttack = 0,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1
    }
}

return Info
