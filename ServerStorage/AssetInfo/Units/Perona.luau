local Info = {}

-- Raised and tilted back so her face shows under the hat
Info.ViewportOffset = CFrame.new(0, 0.4, 0) * CFrame.Angles(math.rad(15), 0, 0)

-- Only SkillInfo (and ViewportOffset) are read from here; everything else comes from the
-- sheet. Timings are taken from the Timeline events in each
-- UnitVisualEffects/Perona/<Skill> module so each tick lands under its visual hit. Both
-- sides scale by attack speed. Each module returns at its last Timeline event, so the
-- after-delay is what keeps it on screen
Info.SkillInfo = {
    -- Basic attack: Spawn at 0.483s, then five ghosts burst in turn as they land: at
    -- 0.783s, 0.833s, 0.933s, 1.083s and 1.183s (0.483s plus each of their flight times)
    ["Skill1"] = {
        DelayBeforeAttack = 0.483 + 0.3,
        DelayBetweenTicks = { 0.05, 0.1, 0.15, 0.1, 0 },
        Ticks = 5,

        DelayAfterAttack = 0.5
    },

    -- Jump at 0.283s, 15 ghosts thrown out at 1.217s that burst over 0.5-0.9s (random),
    -- Landing at 2.183s. One tick in the middle of the bursts; the after-delay runs to
    -- the landing
    ["Skill2"] = {
        DelayBeforeAttack = 1.217 + 0.7,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 2.183 - (1.217 + 0.7) + 0.5
    },

    -- SpawnFX at 0s, the ghost at 0.3s, thrown at 0.683s and bursts on the target 0.5s
    -- later
    ["Skill3"] = {
        DelayBeforeAttack = 0.683 + 0.5,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    }
}

return Info
