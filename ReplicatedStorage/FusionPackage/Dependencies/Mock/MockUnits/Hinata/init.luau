local Info = {}

Info.DisplayName = "Koruto"
Info.Description = "Fox guy"

Info.Type = "Unit"
Info.Rarity = "Rare"
Info.Model = script:FindFirstChildOfClass("Model")

--
Info.Archetype = "Physical"
Info.Element = "Gale"
Info.PlacementLimit = 5

Info.UpgradeInfo = {
    [0] = {
        -- AttackInfo
        SkillName = "Skill1",
        DisplayName = "Rasengan",

        -- Hitbox
        HitboxType = "Circle",
        HitboxSize = 10,

        -- Stats
        Cost = 500,
        Damage = 100,
        Range = 10,
        SPA = 5,

        -- Abilities
        Abilities = {
            "Rasenshuriken",
            "Big Rasenshuriken"
        },

        -- Status Effects
        StatusEffects = {
            Fire = {
                Scaling = 0.50,
                Duration = 5
            }
        }
    }
}

for index = 1, 6 do
    Info.UpgradeInfo[index] = Info.UpgradeInfo[0]
end

return Info
