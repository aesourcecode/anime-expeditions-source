local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Inumaki"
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
        Range = 20,
        SPA = 5,

        -- Hitbox
        HitboxType = "Line",
        HitboxSize = 20,

        -- Abilities
        Abilities = {}
    }
}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.5 + 0.1,
        DelayBetweenTicks = 0.266,
        Ticks = 3,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.15 + 0.35,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill3"] = {
        DelayBeforeAttack = 1 + 0.1,
        DelayBetweenTicks = 0.25,
        Ticks = 4,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill4"] = {
        DelayBeforeAttack = 0.7,
        DelayBetweenTicks = 0.66,
        Ticks = 3,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    }
}

return Info
