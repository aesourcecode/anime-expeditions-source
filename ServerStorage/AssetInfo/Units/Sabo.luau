local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Sabo"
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

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1.1 + 0.35,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1.35
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.9 + 0.65,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill3"] = {
        DelayBeforeAttack = 1,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill4"] = {
        DelayBeforeAttack = 0.133 + 0.3 + 0.584 + 0.2,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    }
}

return Info
