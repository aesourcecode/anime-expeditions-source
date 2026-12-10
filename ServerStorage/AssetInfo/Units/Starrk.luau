local Info = {}

-- Only SkillInfo is read from here; everything else comes from the sheet. Timings are the
-- frame numbers (at 60fps) of each shot in UnitVisualEffects/Starrk/<Skill>, so each tick
-- lands under its visual hit. Damage is split evenly across ticks. DelayBetweenTicks
-- needs an entry for every tick; the last one is the wait after the final tick.
-- StarrkPassive1 makes default attacks overlap (AllowOverlap): the next one starts after
-- SPA while these timings play out, so they set when shots land, not how often he
-- attacks. StarrkEVO shares these timings (see StarrkEVO.luau).
Info.SkillInfo = {
    -- Alternating pistol shots at frames 180, 202, 225, 247 and 269
    ["Skill1"] = {
        DelayBeforeAttack = 180 / 60,
        DelayBetweenTicks = { 22 / 60, 23 / 60, 22 / 60, 22 / 60, 0 },
        Ticks = 5,

        DelayAfterAttack = 0.5
    },

    -- Portal + explosion volleys at frames 65, 108, 159, 208 and 282. The last volley
    -- fires both pistols, so it's two ticks on the same frame (double damage)
    ["Skill2"] = {
        DelayBeforeAttack = 65 / 60,
        DelayBetweenTicks = { (108 - 65) / 60, (159 - 108) / 60, (208 - 159) / 60, (282 - 208) / 60, 0, 0 },
        Ticks = 6,

        DelayAfterAttack = 0.5
    },

    -- Flashstep at frame 55, right pistol shot at frame 63
    ["Skill3"] = {
        DelayBeforeAttack = 63 / 60,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    }
}

return Info
