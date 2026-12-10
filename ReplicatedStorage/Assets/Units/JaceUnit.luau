local Info = {}

Info.Summonable = {} -- banner index
Info.DisplayName = "Deleted"
Info.PlacementType = "Ground"

Info.Hidden = true
Info.Type = "Unit"
Info.Rarity = "Rare"
Info.ViewportOffset = CFrame.new(0, 0, 0)

--
Info.Archetype = "Magical"
Info.Element = "Dark"
Info.PlacementLimit = 1

local passives = {}

local abilities = {}

Info.UpgradeInfo = {
    [0] = {
        -- AttackInfo
        SkillName = "Skill1",
        DisplayName = "Blood Spears",

        -- Stats
        Cost = 1000,
        Damage = 1,
        Range = 1,
        SPA = 1,
        CritDamage = 50,
        CritChance = 0,

        -- Hitbox
        HitboxType = "Line",
        HitboxSize = 12,

        -- Abilities
        StatusEffects = {},
        Passives = {},
        Abilities = {}
    }
}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1.55,
        DelayBetweenTicks = 0.187,
        Ticks = 4,

        DelayAfterAttack = 0.5
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.5 + 0.5 + 0.5 + 0.01,
        DelayBetweenTicks = 0.15,
        Ticks = 4,

        DelayAfterAttack = 0.5
    },

    ["Skill3"] = {
        DelayBeforeAttack = 1.06,
        DelayBetweenTicks = 0.4,
        Ticks = 5,

        DelayAfterAttack = 0.5
    },

    ["PiercingBlood"] = {
        DelayBeforeAttack = 1.06,
        DelayBetweenTicks = 1,
        Ticks = 10,

        DelayAfterAttack = 0.5
    }
}

return Info
