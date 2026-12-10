local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Frieren"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Mythic"
Info.ViewportOffset = CFrame.new(0, -0.4, 0)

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
        Range = 40,
        SPA = 5,

        -- Hitbox
        HitboxType = "Line",
        HitboxSize = 10,

        -- Abilities
        Abilities = {}
    }
}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.8 + 2,
        DelayBetweenTicks = 0.2,
        Ticks = 2,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },
    ["Skill2"] = {
        DelayBeforeAttack = 1.2 + 0.25,
        DelayBetweenTicks = 0.66,
        Ticks = 3,

        DelayAfterAttack = 2,
        AttackSpeed = 1
    },

    ["Voltraak"] = {
        DelayBeforeAttack = 0.5 + 0.75,
        DelayBetweenTicks = 0.4,
        Ticks = 3,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },
    ["Vhalzanbel"] = {
        DelayBeforeAttack = 0.6 + 0.15 + 0.05,
        DelayBetweenTicks = 0.333,
        Ticks = 3,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },
    ["Jundrathym"] = {
        DelayBeforeAttack = 1.2 + 0.6 + 0.4,

        DelayBetweenTicks = 0.8,
        Ticks = 4,
        DelayAfterAttack = 1.5
    }
}
return Info
