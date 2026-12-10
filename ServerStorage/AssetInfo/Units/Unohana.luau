local Info = {}

-- Only SkillInfo is read from here; everything else comes from the sheet. Timings are
-- summed from the task.wait chain in each UnitVisualEffects/Unohana/<Skill> module so
-- each tick lands under its visual hit. Both sides scale by attack speed.
Info.SkillInfo = {
    -- Teleports to the enemy at 0.2s, then four slashes: SlashOne at 0.55s, SlashTwo at
    -- 1.45s, SlasThree at 2.1s, SlashLast at 2.9s, back home at 3.7s. The last tick delay
    -- covers the wait before the trip home so the attack ends as she lands back
    ["Skill1"] = {
        DelayBeforeAttack = 0.2 + 0.35,
        DelayBetweenTicks = { 0.9, 0.65, 0.8, 0.8 },
        Ticks = 4,

        DelayAfterAttack = 0
    },

    -- Charge at 0.26s, SlashTwo at 2.36s, BloodSpikeExplosion at 2.46s. The module
    -- returns right at the explosion, so the after-delay is what keeps it on screen
    ["Skill2"] = {
        DelayBeforeAttack = 0.26 + 2.1 + 0.1,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },

    -- All Things End: Main at 0.5s, then three stabs: Stab at 1.75s, Stab at 3.0s, Stabl
    -- at 3.7s. Forced by $UnohanaPassive2 (KenpachiEVO in range) and $UnohanaPassive3
    -- (empowered attack). No sheet row lists Skill3, so its name and hitbox come from
    -- here
    ["Skill3"] = {
        DisplayName = "All Things End",
        HitboxType = "Full",
        DelayBeforeAttack = 0.5 + 1.25,
        DelayBetweenTicks = { 1.25, 0.7, 0.5 },
        Ticks = 3,

        DelayAfterAttack = 0
    }
}

return Info
