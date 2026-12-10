--[[

RukiaEVO

RukiaEVO plays its own effects from UnitVisualEffects/RukiaEVO instead of the base
Rukia's. Each skill's timings match the Timeline events in its effect module, so every
tick lands under a visual hit.

--]]

return {
    VFXName = "RukiaEVO",

    SkillInfo = {
        ["Skill1"] = {
            DelayBeforeAttack = 0.5 + 0.75,
            DelayBetweenTicks = 0,
            Ticks = 1,

            DelayAfterAttack = 1,
            AttackSpeed = 1
        },

        ["Skill2"] = {
            DelayBeforeAttack = 1 + 0.4,
            DelayBetweenTicks = 0.06,
            Ticks = 16,

            DelayAfterAttack = 0.5
        },

        ["Skill3"] = {
            DelayBeforeAttack = 0.617,
            DelayBetweenTicks = { 1.983 - 0.617, 0.25, 0.25, 0.25, 0.234, 0 },
            Ticks = 6,

            DelayAfterAttack = 3.183 - 2.967 + 0.5
        },

        ["RukiaEVOAbility1"] = {
            DelayBeforeAttack = 0.35,
            DelayBetweenTicks = 0,
            Ticks = 1,

            DelayAfterAttack = 4.467 - 0.35
        }
    }
}
