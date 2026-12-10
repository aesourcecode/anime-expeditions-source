local Info = {}

Info.Summonable = {}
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
        DelayBeforeAttack = 0.6 + 1,
        DelayBetweenTicks = 0.1,
        Ticks = 4,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.85 + 0.075 + 0.05 + 1.45 + 0.4 + 0.24,
        DelayBetweenTicks = 0.075,
        Ticks = 4,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1.15
    }
}

return Info
