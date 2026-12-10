local Info = {}

Info.ViewportOffset = CFrame.fromOrientation(0, 0.2, 0)
Info.SkillInfo = {
    -- Energy bomb: orb launched at 1.897 (0.217 + 0.33 + 1.35), ~0.45s flight at speed
    -- 80; return tween ends ~2.9 + linger
    ["Skill1"] = {
        DelayBeforeAttack = 2.35,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1.05
    },
    -- Energy bullets: 16 orbs launched 1.0 - 2.517 (~0.2s flight each), first hit ~1.2,
    -- last ~2.72, tp ends ~3.1 + linger
    ["Skill2"] = {
        DelayBeforeAttack = 1.2,
        DelayBetweenTicks = 0.5,
        Ticks = 4,
        DelayAfterAttack = 0.8
    },
    -- Big Ball impact: orb launhed at 2.667, ~.3 second flight speed.
    ["Skill3"] = {
        DelayBeforeAttack = 3,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0.5
    },
    -- Follow up beam: beam emit at 0.667, beam runs to ~1.55 + linger
    ["Skill4"] = {
        DelayBeforeAttack = 0.67,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 1.8
    },
    -- Transformation (no damage): burst emit at 0.433, effect lingers past module end
    ["Skill5"] = {
        DelayBeforeAttack = 0.43,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 2
    }
}

return Info
