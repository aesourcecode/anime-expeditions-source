local Info = {}

-- Only SkillInfo is read from here; everything else (hitboxes included) comes from the
-- sheet. Timings are taken from the Timeline events in each
-- UnitVisualEffects/Brook/<Skill> module so each tick lands under its visual hit. Each
-- module returns at its last Timeline event, so the after-delay is what keeps it on
-- screen before $BrookPassive3's Ice Hell follows it
Info.SkillInfo = {
    -- Strumming at 0.217s, then three strikes at 1.983s, 2.183s and 2.383s, one tick each
    ["Skill1"] = {
        DelayBeforeAttack = 1.983,
        DelayBetweenTicks = { 0.2, 0.2, 0 },
        Ticks = 3,

        DelayAfterAttack = 1
    },

    -- Ice Hell: orbs strummed out at 0.283s and 0.7s, launched at 1.2s, bursting on the
    -- target 0.45s later. One tick under the burst. Also $BrookPassive3's
    -- $FollowUpAttack, whose area appears on it
    ["Skill2"] = {
        DelayBeforeAttack = 1.2 + 0.45,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },

    -- Part1 at 0.483s, the burst (Part2) at 1.2s. One tick under the burst. The burst
    -- needs a full second on screen: the next attack (Ice Hell, right after) clears it
    -- when it starts
    ["Skill3"] = {
        DelayBeforeAttack = 1.2,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 2
    }
}

return Info
