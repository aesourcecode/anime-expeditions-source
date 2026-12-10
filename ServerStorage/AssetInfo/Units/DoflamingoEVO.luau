local Info = {}

Info.Summonable = {}
Info.DisplayName = "Doflamingo"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Mythic"

--
Info.Archetype = "Physical"
Info.Element = "Terra"
Info.PlacementLimit = 4

Info.UpgradeInfo = {
    [0] = {
        -- AttackInfo
        SkillName = "Skill1",
        DisplayName = "Sword Lunge",

        -- Stats
        Cost = 500,
        Damage = 100,
        Range = 10,
        SPA = 5,

        -- Hitbox
        HitboxType = "Circle",
        HitboxSize = 10,

        -- Abilities
        Abilities = {}
    }
}

-- Bro don't have vfx yet
Info.SkillInfo = {
    ["Skill1"] = {
        DelayBetweenTicks = { 0.5, 0.3, 0.55, 0.2 },
        Ticks = 4,

        DelayBeforeAttack = 0.2 + 0.05,
        DelayAfterAttack = 1
    },

    ["Skill2"] = {
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayBeforeAttack = 1 + 0.2,
        DelayAfterAttack = 1
    },

    ["Skill3"] = {
        DelayBetweenTicks = 0.075,
        Ticks = 4,

        DelayBeforeAttack = 0.4 + 0.5 + 0.075 + 1,
        DelayAfterAttack = 1
    }
}

return Info
