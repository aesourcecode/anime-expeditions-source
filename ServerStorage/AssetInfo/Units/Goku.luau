local Info = {}

Info.Summonable = { "Standard", "Mini" } -- banner index
Info.DisplayName = "Ban"

Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Legendary"
Info.ViewportOffset = CFrame.new(0, 0.75, -1)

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
        DelayBeforeAttack = 0.4 + 0.6,
        DelayBetweenTicks = 0.5 / 4,
        Ticks = 4,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    }
}

return Info
