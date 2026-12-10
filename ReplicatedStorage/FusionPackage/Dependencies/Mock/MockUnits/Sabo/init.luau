local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Sabo"
Info.Description = "sabo"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Mythic"
Info.Model = script.Model
Info.ViewportOffset = CFrame.identity

--
Info.Archetype = "Physical"
Info.Element = "Terra"
Info.PlacementLimit = 4

Info.UpgradeInfo = {
    [0] = {
        -- AttackInfo
        SkillName = "Skill1",
        DisplayName = "Sword Lunge Super Long Name Name Name",

        -- Stats
        Cost = 500,
        Damage = 100,
        Range = 10,
        SPA = 5,

        -- Hitbox
        HitboxType = "Circle",
        HitboxSize = 10,

        -- Abilities
        Abilities = {
            "TestAbility"
        },
        StatusEffects = { "Fire" }
    }
}

for index = 1, 6 do
    Info.UpgradeInfo[index] = table.clone(Info.UpgradeInfo[0])
end
Info.UpgradeInfo[5].Passives = { "Test" }
Info.UpgradeInfo[3].SkillName = "Skill2"

return Info
