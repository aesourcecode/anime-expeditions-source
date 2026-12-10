local Info = {}

-- Tilted back so his face shows more (the EVO keeps only the raise)
Info.ViewportOffset = CFrame.new(0, 0.5, 0)

-- Only SkillInfo (and ViewportOffset) are read from here; everything else comes from the
-- sheet. Timings are summed from the task.wait chain in each
-- UnitVisualEffects/Alucard/<Skill> module so each tick lands under its visual hit. Both
-- sides scale by attack speed. Each module returns right at its last hit, so the
-- after-delay is what keeps it on screen
Info.SkillInfo = {
    -- Basic attack: Enable at 0.6s, then four shots: Shot at 1.5s, Shot2 at 1.8s, Shot at
    -- 2.2s, Shot2 at 2.6s
    ["Skill1"] = {
        DelayBeforeAttack = 0.6 + 0.9,
        DelayBetweenTicks = { 0.3, 0.4, 0.4, 0 },
        Ticks = 4,

        DelayAfterAttack = 0.5
    },

    -- Ready at 0.25s, Jump at 0.35s, Shot at 0.6s, Impact on the target at 0.75s
    ["Skill2"] = {
        DelayBeforeAttack = 0.25 + 0.1 + 0.25 + 0.15,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },

    -- Start at 0s, Shots.One at 1.0s, Shots.Two at 1.35s, Grab at 1.7s, Grab2 at 1.9s,
    -- FloodPillar at 2.1s, Emit at 2.3s and again at 3.1s. Ticks on the two shots and the
    -- two Emit bursts
    ["Skill3"] = {
        DelayBeforeAttack = 1,
        DelayBetweenTicks = { 0.35, 0.35 + 0.2 + 0.2 + 0.2, 0.8, 0 },
        Ticks = 4,

        DelayAfterAttack = 0.5
    },

    -- Restraint lvl 0 from AlucardAbility1. Same timeline as Skill3 for now; update these
    -- if its VFX changes
    ["AlucardAbility1"] = {
        DelayBeforeAttack = 1,
        DelayBetweenTicks = { 0.35, 0.35 + 0.2 + 0.2 + 0.2, 0.8, 0 },
        Ticks = 4,

        DelayAfterAttack = 0.5
    }
}

return Info
