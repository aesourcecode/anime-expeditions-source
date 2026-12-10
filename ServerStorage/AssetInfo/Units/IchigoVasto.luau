local Info = {}

Info.Summonable = {} -- banner index
Info.DisplayName = "Ichigo (Vasto Lorde)"

Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Legendary"

-- Carried over from IchigoEVO, adjust as needed
Info.Archetype = "Physical"
Info.Element = "Terra"
Info.PlacementLimit = 4

Info.UpgradeInfo = {
    [0] = {
        -- AttackInfo
        SkillName = "Skill1",
        DisplayName = "Hollow Lunge",

        -- Stats
        Cost = 500,
        Damage = 100,
        Range = 10,
        SPA = 5,

        -- Hitbox Circle centres on the target's live position, which keeps the passive's
        -- delayed strike on an enemy that kept walking after it left range
        HitboxType = "Circle",
        HitboxSize = 10,

        -- Abilities
        Abilities = {}
    }
}

-- Timings are summed from the task.wait chain in each
-- UnitVisualEffects/IchigoVasto/<Skill> module so each tick lands under its visual hit.
-- Both sides scale by attack speed.
Info.SkillInfo = {
    -- Dash-in double slash (IchigoVastoPassive1 strike). SlashOne at 1.7s, SlashTwo at
    -- 2.65s, model pivots home at 3.15s. The per-tick table ends the attack exactly on
    -- the return.
    ["Skill1"] = {
        DelayBeforeAttack = 0.6 + 0.3 + 0.35 + 0.45,
        DelayBetweenTicks = { 0.95, 0.5 },
        Ticks = 2,

        DelayAfterAttack = 0
    },

    -- Getsuga: charge at 0.7s, impact at 2.3s
    ["Skill2"] = {
        DelayBeforeAttack = 0.7 + 1.6,
        DelayBetweenTicks = 0.3,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },

    -- Roar at 0.65s, beam at 2.05s
    ["Skill3"] = {
        DelayBeforeAttack = 0.65 + 1.4,
        DelayBetweenTicks = 0.3,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },

    -- Cleanse burst (IchigoVastoPassive2). Sound at 0.7s, impact FX at 1.6s, module
    -- returns at 5.2s. The after-delay holds the attack until the module ends so the next
    -- VFX cannot cut it.
    ["Skill4"] = {
        DisplayName = "Retaliation Scream",
        DelayBeforeAttack = 0.7 + 0.9,
        DelayBetweenTicks = 0.3,
        Ticks = 1,

        DelayAfterAttack = 3.3
    }
}

return Info
