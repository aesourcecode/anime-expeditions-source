local Info = {}

Info.SkillInfo = {
    -- Special beam cannon: beam + impact emit at 0.983 (0.283 + 0.7), beam lingers past
    -- module end
    ["Skill1"] = {
        DelayBeforeAttack = 0.7,
        DelayBetweenTicks = 2 / 4,
        Ticks = 5,
        DelayAfterAttack = 0.5
    },
    -- Red ball: launched at 1.167, ~0.3s flight at speed 120; return tp + landing ends
    -- ~2.2 + linger
    ["Skill2"] = {
        DisplayName = "Rupture Orb",
        DelayBeforeAttack = 1.45,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1.5
    },
    -- Destructo disks: right disk connects ~1.95 (launch 1.297 + 0.25 arc + 0.4 travel),
    -- left ~2.42; disks vanish ~2.76
    ["Skill3"] = {
        DisplayName = "Twin Razors",
        DelayBeforeAttack = 1.95,
        DelayBetweenTicks = 0.47,
        Ticks = 2,
        DelayAfterAttack = 0.85
    },
    -- Kamehameha: beam fires at 1.97 (0.05 + 0.583 + 1.337), held until tp return +
    -- landing at ~4.39
    ["Skill4"] = {
        DelayBeforeAttack = 1.97,
        DelayBetweenTicks = 0.77,
        Ticks = 4,
        DelayAfterAttack = 0.6
    },

    ["Transformation1"] = {
        DelayBeforeAttack = 0.43,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 2
    },
    ["Transformation2"] = {
        DelayBeforeAttack = 0.83,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 3.5
    }
}

return Info
