local Info = {}

Info.Summonable = {} -- banner index
Info.DisplayName = "Goose"
Info.PlacementType = "Ground"

Info.Hidden = true
Info.Type = "Unit"
Info.Rarity = "Godly"
Info.ViewportOffset = CFrame.new(0, 0, 0)

--
Info.Archetype = "Psychic"
Info.Element = "Flame"
Info.PlacementLimit = 1

Info.UpgradeInfo = {
    [0] = {
        -- AttackInfo
        SkillName = "Skill1",
        DisplayName = "Overdrive Edition",

        -- Stats
        Cost = 777,
        Damage = 1,
        Range = 1,
        SPA = 1,

        CritDamage = 50,
        CritChance = 1,

        -- Hitbox
        HitboxType = "Circle",
        HitboxSize = 10,

        -- Abilities
        StatusEffects = {},
        Passives = {},
        Abilities = {}
    }
}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.3 + 0.6 + 0.5,
        DelayAfterAttack = 0.5,

        DelayBetweenTicks = 0.25,
        Ticks = 3
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.65 + 0.3 + 0.3,
        DelayAfterAttack = 0.5,

        Ticks = 5,
        DelayBetweenTicks = 0.3
    },

    ["Skill3"] = {
        DelayBeforeAttack = 0.5 + 0.575,
        DelayAfterAttack = 0.5,

        Ticks = 5,
        DelayBetweenTicks = 0.4
    },

    ["Skill4"] = {
        DelayBeforeAttack = 2.2 + 0.15,
        DelayAfterAttack = 0.5,

        Ticks = 67,
        DelayBetweenTicks = 0.15
    }
}

return Info
