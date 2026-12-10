local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

local SetsInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo.CardSets)

local Cards = {}

-- Economy
Cards.Economy1 = {
    Sets = { "Economy" },
    Name = "Yen Hunger",
    Description = "Increase Base Yen gain by +$Value%",
    Rarity = "Rare",
    Stat = "BaseYenGain",
    Type = "Add",
    Value = 10,
    IsStackable = true,
    IgnoreUnitBuff = true
}
Cards.Economy2 = {
    Sets = { "Economy" },
    Name = "Blood Money",
    Description = "Gain +$Value Yen on Hit from your Units",
    Rarity = "Epic",
    Stat = "YenOnHit",
    Type = "Add",
    Value = 15,
    IsStackable = true
}
Cards.Economy3 = {
    Sets = { "Economy" },
    Name = "Bounty Hunter",
    Description = "All Units: Every $Value attacks applies a $BountyMark. Enemies defeated with a $BountyMark drop +$YenDrop Yen",
    Rarity = "Legendary",
    Stat = "BountyMark",
    Type = "Add",
    Value = 3,
    YenDrop = 250
}
Cards.Economy4 = {
    Sets = { "Economy" },
    Name = "Whetstone Cache",
    Description = "Gain +$Value Stat Anvils. Stat Anvils grant improved stats",
    Rarity = "Mythic",
    Stat = "StatAnvilBonus",
    Type = "Add",
    Value = 3,
    IgnoreUnitBuff = true
}

-- DOT
Cards.DOT1 = {
    Sets = { "DOT" },
    Name = "Venomous Edge",
    Description = "Increase All DoT Damage by +$Value%",
    Rarity = "Rare",
    Stat = "DoTDamage",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.DOT2 = {
    Sets = { "DOT" },
    Name = "Lingering Rot",
    -- Description = "DoT duration is increased by +$Value seconds, and retains damage per
    -- tick",
    Description = "Increase DoT Duration by +$Value seconds. Damage per Tick remains unchanged",
    Rarity = "Epic",
    Stat = "DoTDuration",
    Type = "Add",
    Value = 4
}
Cards.DOT3 = {
    Sets = { "DOT" },
    Name = "Hemorrhage",
    -- Description = "DoT effects now critically strike at +$Value% Damage. All DoT units
    -- now gain +$CritChance% Crit Chance",
    Description = "DoT effects have +$Value% chance to critically strike. All units with Damage DoTs gain +$CritChance% Critical Chance",
    Rarity = "Legendary",
    Stat = "DoTCrit",
    Type = "Add",
    Value = 145,
    CritChance = 25
}
Cards.DOT4 = {
    Sets = { "DOT" },
    Name = "Infectious",
    -- Description = "On applying DoT effects, there is a +$Value% chance to apply another
    -- random DoT effect",
    Description = "DoT effects have a +$Value% chance to apply an additional random DoT",
    Rarity = "Mythic",
    Type = "Add",
    Value = 20
}

-- Summon
Cards.Summon1 = {
    Sets = { "Summon" },
    Name = "Iron Flesh",
    Description = "Increase Summon Health by +$Value%",
    Rarity = "Rare",
    Stat = "SummonHealth",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.Summon2 = {
    Sets = { "Summon" },
    Name = "Vital Strikes",
    -- Description = "Increase summon damage (+$Value% Health to Damage)",
    Description = "Convert +$Value% of Summon Health into Damage",
    Rarity = "Epic",
    Stat = "SummonHealthToDamage",
    Type = "Add",
    Value = 0.05,
    IsStackable = true
}
Cards.Summon3 = {
    Sets = { "Summon" },
    Name = "Martyr's Blast",
    Description = "Summons explode on death ($Range Range), dealing damage equal to $Value% of Max Health",
    Rarity = "Legendary",
    Stat = "SummonDeathExplosion",
    Type = "Add",
    Value = 25,
    Range = 5
}
Cards.Summon4 = {
    Sets = { "Summon" },
    Name = "Feral Cruelty",
    Description = "All Summons gain +$Value% Critical Damage and +$CritChance% Critical Chance",
    Rarity = "Mythic",
    Type = "Add",
    Value = 145,
    CritChance = 25
}

-- Buffs
Cards.Buff1 = {
    Sets = { "Buff" },
    Name = "Amplifier",
    Description = "$Buffs from other Units grant an additional +$Value% Damage",
    Rarity = "Rare",
    Stat = "BuffBonusDamage",
    Type = "Add",
    Value = 5,
    IsStackable = true
}
Cards.Buff2 = {
    Sets = { "Buff" },
    Name = "Extended Reach",
    Description = "$Buffs from other Units grant an additional +$Value% Range",
    Rarity = "Epic",
    Stat = "BuffBonusRange",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.Buff3 = {
    Sets = { "Buff" },
    Name = "Razor Focus",
    Description = "$Buffs from other Units grant an additional +$Value% Critical Chance",
    Rarity = "Legendary",
    Stat = "BuffBonusCritChance",
    Type = "Add",
    Value = 10
}

-- Follow Up
Cards.FollowUp1 = {
    Sets = { "FollowUp" },
    Name = "Relentless Pursuit",
    Description = "$FollowUpAttacks deal +$Value% more Damage",
    Rarity = "Rare",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.FollowUp2 = {
    Sets = { "FollowUp" },
    Name = "Quickened Blade",
    Description = "Attacks have a +$Value% chance to trigger an $Voltraak $FollowUpAttack that deals $DamageMultix Unit Damage",
    Rarity = "Epic",
    Type = "Add",
    Value = 15,
    DamageMulti = 0.5
}
Cards.FollowUp3 = {
    Sets = { "FollowUp" },
    Name = "Bat Cavalry",
    Description = "Summon $YutaBatSpirit every $Value $FollowUpAttacks",
    Rarity = "Legendary",
    Type = "Add",
    Value = 6,

    BatDamageMulti = 0.1,
    BatRangeMulti = 1,
    BatSPA = 5
}
Cards.FollowUp4 = {
    Sets = { "FollowUp" },
    Name = "Momentum",
    Description = "$FollowUpAttacks grant +$Value% Damage to the triggering Unit (Max: +100%)",
    Rarity = "Mythic",
    Type = "Add",
    Value = 10
}

-- Elemental
Cards.ElementNeutral1 = {
    Sets = { "Elemental", "ExpeditionNeutral" },
    Name = "Neutral Mastery",
    Description = "Attacks from Neutral element deal +$Value% increased damage",
    Rarity = "Rare",
    Stat = "Neutral",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementNeutral2 = {
    Sets = { "Elemental", "ExpeditionNeutral" },
    Name = "Neutral Penetration",
    Description = "Attacks from Neutral element pierce +$Value% more elemental resistance",
    Rarity = "Epic",
    Stat = "NeutralPenetration",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementDark1 = {
    Sets = { "Elemental", "ExpeditionDark" },
    Name = "Dark Mastery",
    Description = "Attacks from Dark element deal +$Value% more damage",
    Rarity = "Rare",
    Stat = "Dark",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementDark2 = {
    Sets = { "Elemental", "ExpeditionDark" },
    Name = "Dark Penetration",
    Description = "Attacks from Dark element pierce +$Value% more elemental resistance",
    Rarity = "Epic",
    Stat = "DarkPenetration",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementStorm1 = {
    Sets = { "Elemental", "ExpeditionStorm" },
    Name = "Storm Mastery",
    Description = "Attacks from Storm element deal +$Value% more damage",
    Rarity = "Rare",
    Stat = "Storm",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementStorm2 = {
    Sets = { "Elemental", "ExpeditionStorm" },
    Name = "Storm Penetration",
    Description = "Attacks from Storm element pierce +$Value% more elemental resistance",
    Rarity = "Epic",
    Stat = "StormPenetration",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementLight1 = {
    Sets = { "Elemental", "ExpeditionLight" },
    Name = "Light Mastery",
    Description = "Attacks from Light element deal +$Value% more damage",
    Rarity = "Rare",
    Stat = "Light",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementLight2 = {
    Sets = { "Elemental", "ExpeditionLight" },
    Name = "Light Penetration",
    Description = "Attacks from Light element pierce +$Value% more elemental resistance",
    Rarity = "Epic",
    Stat = "LightPenetration",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementTerra1 = {
    Sets = { "Elemental", "ExpeditionTerra" },
    Name = "Terra Mastery",
    Description = "Attacks from Terra element deal +$Value% more damage",
    Rarity = "Rare",
    Stat = "Terra",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementTerra2 = {
    Sets = { "Elemental", "ExpeditionTerra" },
    Name = "Terra Penetration",
    Description = "Attacks from Terra element pierce +$Value% more elemental resistance",
    Rarity = "Epic",
    Stat = "TerraPenetration",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementGale1 = {
    Sets = { "Elemental", "ExpeditionGale" },
    Name = "Gale Mastery",
    Description = "Attacks from Gale element deal +$Value% more damage",
    Rarity = "Rare",
    Stat = "Gale",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementGale2 = {
    Sets = { "Elemental", "ExpeditionGale" },
    Name = "Gale Penetration",
    Description = "Attacks from Gale element pierce +$Value% more elemental resistance",
    Rarity = "Epic",
    Stat = "GalePenetration",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementHydro1 = {
    Sets = { "Elemental", "ExpeditionHydro" },
    Name = "Hydro Mastery",
    Description = "Attacks from Hydro element deal +$Value% more damage",
    Rarity = "Rare",
    Stat = "Hydro",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementHydro2 = {
    Sets = { "Elemental", "ExpeditionHydro" },
    Name = "Hydro Penetration",
    Description = "Attacks from Hydro element pierce +$Value% more elemental resistance",
    Rarity = "Epic",
    Stat = "HydroPenetration",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementFlame1 = {
    Sets = { "Elemental", "ExpeditionFlame" },
    Name = "Flame Mastery",
    Description = "Attacks from Flame element deal +$Value% more damage",
    Rarity = "Rare",
    Stat = "Flame",
    Type = "Add",
    Value = 10,
    IsStackable = true
}
Cards.ElementFlame2 = {
    Sets = { "Elemental", "ExpeditionFlame" },
    Name = "Flame Penetration",
    Description = "Attacks from Flame element pierce +$Value% more elemental resistance",
    Rarity = "Epic",
    Stat = "FlamePenetration",
    Type = "Add",
    Value = 10,
    IsStackable = true
}

-- Payload
Cards.Payload1 = {
    Sets = { "Payload" },
    Name = "Fortified Cargo",
    Description = "Increase Payload Health by +$Value and immediately gain +$YenGain Yen",
    Rarity = "Rare",
    Type = "Add",
    Value = 100,
    YenGain = 2000,
    IsStackable = true
}
Cards.Payload2 = {
    Sets = { "Payload" },
    Name = "Overclocked Engine",
    Description = "Increase Payload speed by +$Value%, and increase Turret Damage by +$TurretDamage%",
    Rarity = "Epic",
    Stat = "PayloadSpeed",
    Type = "Add",
    Value = 5,
    TurretDamage = 10,
    IgnoreUnitBuff = true
}
Cards.Payload3 = {
    Sets = { "Payload" },
    Name = "EXP Condenser",
    Description = "Increase EXP Gain by +$Value%",
    Rarity = "Legendary",
    Stat = "PayloadEXP",
    Type = "Add",
    Value = 30,
    IgnoreUnitBuff = true
}
Cards.Payload4 = {
    Sets = { "Payload" },
    Name = "EXP Collector",
    Description = "Increase the speed EXP orbs drag toward you",
    Rarity = "Mythic",
    Stat = "PayloadEXPDragSpeed",
    Type = "Add",
    Value = 7.5,
    IgnoreUnitBuff = true
}

Cards.Payload5 = {
    Sets = { "Payload" },
    Name = "Missile Protocol",
    Description = "Unlock $ExpeditionTurretMissile. Select a target area to fire +$Value Missile",
    Rarity = "Mythic",
    Stat = "TurretMissile",
    Type = "Add",
    Value = 1,
    IgnoreUnitBuff = true
}

-- Automatically set gradient & icon based off set/rarity if not manually set
for upgradeName, upgradeInfo in Cards do
    if not upgradeInfo.Gradient then
        upgradeInfo.Gradient = Colors.Gradients[upgradeInfo.Rarity]
    end

    if not upgradeInfo.Icon then
        local set = upgradeInfo.Sets[1]
        local setInfo = SetsInfo[set] or {}
        upgradeInfo.Icon = setInfo.Icon
    end
end

return Cards
