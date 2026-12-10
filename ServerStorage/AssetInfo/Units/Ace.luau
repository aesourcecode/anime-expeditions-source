local Info = {}

-- Only SkillInfo is read from here; everything else (hitboxes included) comes from the
-- sheet. Timings are taken from each UnitVisualEffects/Ace/<Skill> module so each tick
-- lands under its visual hit. Flame Fist (Skill2) has no entry until its VFX exists, so
-- it runs on the default timings
Info.SkillInfo = {
    -- Fireflies: five launched from 0.5s, 0.08s apart, each landing 0.55s later. One tick
    -- per landing
    ["Skill1"] = {
        DelayBeforeAttack = 0.5 + 0.55,
        DelayBetweenTicks = { 0.08, 0.08, 0.08, 0.08, 0 },
        Ticks = 5,

        DelayAfterAttack = 0.5
    },

    -- Fire Pillar: slash at 1.15s, the pillar at 2s. One tick under the pillar, which the
    -- module leaves on screen as it returns: the next attack clears it when it starts
    ["Skill3"] = {
        DelayBeforeAttack = 2,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1
    }
}

return Info
