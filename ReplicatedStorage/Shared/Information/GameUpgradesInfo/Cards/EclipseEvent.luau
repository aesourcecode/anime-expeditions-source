local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

local SetsInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo.CardSets)

local Cards = {}

-- Redemption
Cards.Redemption1 = {
    Sets = { "Redemption" },
    Name = "Enemy Vitality",
    Description = "Increase Enemy Health by $Value% (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemyHealth",
    Type = "Add",
    Value = 25,
    MeterType = "Redemption",
    MeterGain = 7,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Redemption2 = {
    Sets = { "Redemption" },
    Name = "Enemy Haste",
    Description = "Increase Enemy Speed by $Value% (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemySpeed",
    Type = "Add",
    Value = 15,
    MeterType = "Redemption",
    MeterGain = 5,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Redemption3 = {
    Sets = { "Redemption" },
    Name = "Elemental Ward",
    Description = "Enemies gain +$Value% random elemental resistance (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemyElementalResistance",
    Type = "Add",
    Value = 25,
    MeterType = "Redemption",
    MeterGain = 10,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Redemption4 = {
    Sets = { "Redemption" },
    Name = "Archetype Ward",
    Description = "Enemies gain +$Value% random archetype resistance (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemyArchetypeResistance",
    Type = "Add",
    Value = 25,
    MeterType = "Redemption",
    MeterGain = 10,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Redemption5 = {
    Sets = { "Redemption" },
    Name = "Divine Shield",
    Description = "Enemies gain +$Value shield (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemyShield",
    Type = "Add",
    Value = 3,
    MeterType = "Redemption",
    MeterGain = 5,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Redemption6 = {
    Sets = { "Redemption" },
    Name = "Divine Regeneration",
    Description = "Enemies gain +$Value regen (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemyRegen",
    Type = "Add",
    Value = 1,
    MeterType = "Redemption",
    MeterGain = 7,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Redemption7 = {
    Sets = { "Redemption" },
    Name = "Divine Armor",
    Description = "Enemies gain +$Value armor (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemyArmor",
    Type = "Add",
    Value = 1,
    MeterType = "Redemption",
    MeterGain = 7,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Redemption8 = {
    Sets = { "Redemption" },
    Name = "Overwhelming Vitality",
    Description = "Increase Enemy Health by $Value% (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemyHealth",
    Type = "Add",
    Value = 100,
    MeterType = "Redemption",
    MeterGain = 10,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Redemption9 = {
    Sets = { "Redemption" },
    Name = "Slow Immunity",
    Description = "Enemies can no longer be slowed (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemySlowImmunity",
    Type = "Add",
    MeterType = "Redemption",
    MeterGain = 15,
    IsStackable = false,
    IgnoreUnitBuff = true
}
Cards.Redemption10 = {
    Sets = { "Redemption" },
    Name = "Rewind Immunity",
    Description = "Enemies can no longer be affected by rewinds (+$MeterGain% Redemption Meter)",
    Gradient = Colors.Gradients.EclipseDivinity,
    CardStyle = "EclipseCorruption",
    Stat = "EnemyRewindImmunity",
    Type = "Add",
    MeterType = "Redemption",
    MeterGain = 15,
    IsStackable = false,
    IgnoreUnitBuff = true
}

-- Sacrifice
Cards.Sacrifice1 = {
    Sets = { "Sacrifice" },
    Name = "Weakened Strikes",
    Description = "Decrease unit damage by $Value% (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    Stat = "Damage",
    Type = "Multiply",
    Value = -10,
    MeterType = "Sacrifice",
    MeterGain = 5,
    IsStackable = true
}
Cards.Sacrifice2 = {
    Sets = { "Sacrifice" },
    Name = "Shortened Range",
    Description = "Decrease unit range by $Value% (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    Stat = "Range",
    Type = "Multiply",
    Value = -10,
    MeterType = "Sacrifice",
    MeterGain = 5,
    IsStackable = true
}
Cards.Sacrifice3 = {
    Sets = { "Sacrifice" },
    Name = "Frenzied Casting",
    Description = "Increase unit SPA by $Value% (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    Stat = "SPA",
    Type = "Multiply",
    Value = 10,
    MeterType = "Sacrifice",
    MeterGain = 5,
    IsStackable = true
}
Cards.Sacrifice4 = {
    Sets = { "Sacrifice" },
    Name = "Dulled Precision",
    Description = "Decrease unit crit chance by $Value% (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    Stat = "CritChance",
    Type = "Add",
    Value = -15,
    MeterType = "Sacrifice",
    MeterGain = 5,
    IsStackable = true
}
Cards.Sacrifice5 = {
    Sets = { "Sacrifice" },
    Name = "Suppressed Damage",
    Description = "Decrease unit DOT damage by $Value% (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    Stat = "DoTDamage",
    Type = "Add",
    Value = -50,
    MeterType = "Sacrifice",
    MeterGain = 5,
    IsStackable = true
}
Cards.Sacrifice6 = {
    Sets = { "Sacrifice" },
    Name = "Weakened Summons",
    Description = "Decrease summon health by $Value% (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    Stat = "SummonHealth",
    Type = "Add",
    Value = -50,
    MeterType = "Sacrifice",
    MeterGain = 5,
    IsStackable = true
}
Cards.Sacrifice7 = {
    Sets = { "Sacrifice" },
    Name = "Blood Sacrifice",
    Description = "Sacrifice a random unit slot (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    MeterType = "Sacrifice",
    MeterGain = 15,
    IsStackable = true
}
Cards.Sacrifice8 = {
    Sets = { "Sacrifice" },
    Name = "Trait Purge",
    Description = "All units lose their traits (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    MeterType = "Sacrifice",
    MeterGain = 30,
    IsStackable = false
}
Cards.Sacrifice9 = {
    Sets = { "Sacrifice" },
    Name = "Sluggish Abilities",
    Description = "Increase ability cooldown by $Value% (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    MeterType = "Sacrifice",
    Stat = "AbilityCooldown",
    Type = "Multiply",
    Value = 50,
    MeterGain = 5,
    IsStackable = true,
    StackCap = 2
}
Cards.Sacrifice10 = {
    Sets = { "Sacrifice" },
    Name = "Costly Upgrades",
    Description = "Increase unit upgrade cost by $Value% (+$MeterGain% Sacrifice Meter)",
    Gradient = Colors.Gradients.EclipseCorruption,
    CardStyle = "EclipseCorruption",
    Stat = "Cost",
    Type = "Multiply",
    Value = 25,
    MeterType = "Sacrifice",
    MeterGain = 10,
    IsStackable = true
}

-- Neutral
Cards.Neutral1 = {
    Sets = { "Neutral" },
    Name = "Skip Drop",
    Description = "Skip the next card drop (+$SoulGain Soul Gain on final Boss)",
    Gradient = Colors.Gradients.LightGrey,
    -- Stat = "CardDropSkip", Type = "Add",
    SoulGain = 5,
    IsStackable = true
}
Cards.Neutral2 = {
    Sets = { "Neutral" },
    Name = "Farm Lockdown",
    Description = "Farms are disabled for $Value waves (+$SoulGain Soul Gain on final Boss)",
    Gradient = Colors.Gradients.LightGrey,
    -- Stat = "FarmDisable", Type = "Add",
    Value = 3,
    SoulGain = 5,
    IsStackable = true
}
Cards.Neutral3 = {
    Sets = { "Neutral" },
    Name = "Broken Falcon",
    Description = "Replace highest damage unit with Broken Falcon (+$SoulGain Soul Gain on final Boss)",
    Gradient = Colors.Gradients.LightGrey,
    -- Stat = "UnitReplace", Type = "Add",
    SoulGain = 5,
    IsStackable = true
}
Cards.Neutral4 = {
    Sets = { "Neutral" },
    Name = "Boss Enrage",
    Description = "All unit damage is halved while the final boss is alive (+$SoulGain Soul Gain on final Boss)",
    Gradient = Colors.Gradients.LightGrey,
    Stat = "HalfDamageFinalBoss",
    Type = "Add",
    SoulGain = 5,
    IsStackable = false
}
Cards.Neutral5 = {
    Sets = { "Neutral" },
    Name = "Boss Empowerment",
    Description = "All enemies gain +$Value% Max Health, +15% Speed, while the final boss is alive (+$SoulGain Soul Gain on final Boss)",
    Gradient = Colors.Gradients.LightGrey,
    -- Stat = "EnemyBuffFinalBoss", Type = "Add",
    Value = 25,
    Value2 = 15,
    SoulGain = 5,
    IsStackable = false,
    IgnoreUnitBuff = true
}
Cards.Neutral6 = {
    Sets = { "Neutral" },
    Name = "Empowered Strikes",
    Description = "Increase unit damage by $Value%",
    Gradient = Colors.Gradients.LightGrey,
    Stat = "Damage",
    Type = "Multiply",
    Value = 35,
    IsStackable = true
}
Cards.Neutral7 = {
    Sets = { "Neutral" },
    Name = "Extended Range",
    Description = "Increase unit range by $Value%",
    Gradient = Colors.Gradients.LightGrey,
    Stat = "Range",
    Type = "Multiply",
    Value = 35,
    IsStackable = true
}
Cards.Neutral8 = {
    Sets = { "Neutral" },
    Name = "Rapid Fire",
    Description = "Decrease unit SPA by $Value%",
    Gradient = Colors.Gradients.LightGrey,
    Stat = "SPA",
    Type = "Multiply",
    Value = -35,
    IsStackable = true
}
Cards.Neutral9 = {
    Sets = { "Neutral" },
    Name = "Lingering Damage",
    Description = "Increase unit DOT damage by $Value%",
    Gradient = Colors.Gradients.LightGrey,
    Stat = "DoTDamage",
    Type = "Add",
    Value = 35,
    IsStackable = true
}
Cards.Neutral10 = {
    Sets = { "Neutral" },
    Name = "Swift Abilities",
    Description = "Decrease ability cooldown by $Value%",
    Stat = "AbilityCooldown",
    Type = "Multiply",
    Gradient = Colors.Gradients.LightGrey,
    Value = 50,
    IsStackable = true,
    StackCap = 2
}

-- Automatically set icon based off set if not manually set
for upgradeName, upgradeInfo in Cards do
    if not upgradeInfo.Icon then
        local set = upgradeInfo.Sets[1]
        local setInfo = SetsInfo[set] or {}
        upgradeInfo.Icon = setInfo.Icon
    end
end

return Cards
