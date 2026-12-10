local Info = {}

Info.Summonable = { "Standard", "Mini" } -- banner index
Info.DisplayName = "Ban"

Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Legendary"
Info.ViewportOffset = CFrame.new(0, 0, 0)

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
        DelayBeforeAttack = 0.05 + 0.05 + 0.7,
        DelayBetweenTicks = 2.8 / 7,
        Ticks = 4,

        DelayAfterAttack = 0.8,
        AttackSpeed = 1.25
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.4 + 0.8 + 0.5,
        DelayBetweenTicks = 1.29 / 2,
        Ticks = 2,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1.25
    }
}

return Info
