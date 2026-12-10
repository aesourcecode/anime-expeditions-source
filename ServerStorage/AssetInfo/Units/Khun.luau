local Info = {}

Info.SkillInfo = {
    -- Chocolate bar sweep: bar spawns at 0.8, tweens 25 studs over 0.4s; connects
    -- mid-sweep ~1.05, fade ends ~1.85
    ["Skill1"] = {
        DelayBeforeAttack = 1.05,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.8
    },
    -- Knife barrage: 6 knives, impacts at 1.3 - 2.8; 4 ticks spread over the same window;
    -- return tween ends ~3.45 + linger
    ["Skill2"] = {
        DelayBeforeAttack = 1.3,
        DelayBetweenTicks = 0.5,
        Ticks = 4,
        DelayAfterAttack = 1.3
    },
    -- Cube lasers: 4 cubes (0.2s stagger), 2 shots each, impacts spread 0.95 - 2.45; end
    -- explosions at ~2.75 + linger
    ["Skill3"] = {
        DelayBeforeAttack = 0.95,
        DelayBetweenTicks = 0.5,
        Ticks = 4,
        DelayAfterAttack = 1.35
    },
    -- Big cube laser: shoot at 1.75 (0.25 + 0.4 + 0.25 + 0.25 + 0.6), cube despawn at
    -- 2.35 + linger
    ["Skill4"] = {
        DelayBeforeAttack = 1.75,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1.2
    }
}

return Info
