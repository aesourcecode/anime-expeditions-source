local SetBonuses = {}

SetBonuses.Economy1 = {
    RequiredSet = "Economy",
    RequiredAmount = 2,
    Description = "Reduce Stat Anvil Cost by $Discount%",
    Rarity = "Epic",
    Discount = 10
}

SetBonuses.Economy2 = {
    RequiredSet = "Economy",
    RequiredAmount = 4,
    Description = "Enemies have a +$Chance% chance to drop an additional Stat Anvil on death",
    Rarity = "Legendary",
    Chance = 2
}

SetBonuses.Dot1 = {
    RequiredSet = "DOT",
    RequiredAmount = 2,
    Description = "Increase DoT Damage by +$DamagePerDOT% for each unique DoT on the target",
    Rarity = "Epic",
    DamagePerDOT = 10
}

SetBonuses.Dot2 = {
    RequiredSet = "DOT",
    RequiredAmount = 4,
    Description = "Enemies affected by $RequiredDOTs or more DoTs become marked with $Corruption, causing them to take +$DamageIncrease% more Damage from all sources",
    Rarity = "Legendary",
    RequiredDOTs = 4,
    DamageIncrease = 50
}

SetBonuses.Summon1 = {
    RequiredSet = "Summon",
    RequiredAmount = 2,
    Description = "Summon Centipede Curse as a Path Summon every $SummonInterval seconds",
    Rarity = "Epic",
    SummonName = "Centipede Curse",
    SummonModelName = "Centipede Curse (Boss)",
    SummonInterval = 10
}

SetBonuses.Summon2 = {
    RequiredSet = "Summon",
    RequiredAmount = 4,
    Description = "$DivineSpirit is permanently summoned and does not count toward its Capacity",
    Rarity = "Legendary",
    SummonName = "Divine Spirit",
    SummonModelName = "DivineSpirit",
    SummonInterval = 10
}

SetBonuses.Buff1 = {
    RequiredSet = "Buff",
    RequiredAmount = 2,
    Description = "Increase the Range of all $Buff Units by +$Multiplier%",
    Rarity = "Epic",
    Multiplier = 100
}

SetBonuses.FollowUp1 = {
    RequiredSet = "FollowUp",
    RequiredAmount = 2,
    Description = "$FollowUpAttacks always Critically Strike",
    Rarity = "Epic"
}

SetBonuses.FollowUp2 = {
    RequiredSet = "FollowUp",
    RequiredAmount = 4,
    Description = "$FollowUpAttacks always deal +$DamageMulti% Damage",
    Rarity = "Legendary",
    DamageMulti = 100
}

SetBonuses.Elemental1 = {
    RequiredSet = "Elemental",
    RequiredAmount = 3,
    Description = "Enemies take +$DamageMulti% more Damage from Elements they are not resistant to",
    Rarity = "Rare",
    DamageMulti = 10
}

SetBonuses.Elemental2 = {
    RequiredSet = "Elemental",
    RequiredAmount = 6,
    Description = "Your most used Element becomes Supercharged, dealing +$DamageMulti% more Damage to all enemies",
    Rarity = "Epic",
    DamageMulti = 50
}

SetBonuses.Elemental3 = {
    RequiredSet = "Elemental",
    RequiredAmount = 9,
    Description = "All Elemental Set Bonuses are permanently active",
    Rarity = "Legendary"
}

SetBonuses.ElementalNeutral = {
    RequiredSet = "ExpeditionNeutral",
    RequiredAmount = 2,
    Description = "After $RequiredTakedowns takedowns, all Units become Enraged for $EnragedDuration seconds, gaining +$StatMulti% Damage, Critical Chance, and Critical Damage",
    Rarity = "Epic",
    RequiredTakedowns = 15,
    EnragedDuration = 10,
    StatMulti = 15
}

SetBonuses.ElementalDark = {
    RequiredSet = "ExpeditionDark",
    RequiredAmount = 2,
    Description = "Every $Interval seconds, release a wave of Darkness around the Payload ($Radius Range)",
    Rarity = "Epic",
    Interval = 120,
    Radius = 30,
    Damage = 500
}

SetBonuses.ElementalStorm = {
    RequiredSet = "ExpeditionStorm",
    RequiredAmount = 2,
    Description = "Storm Attacks have a +$Chance% chance to fire a Lightning Orb at their target, dealing $Damage% Damage ($Cooldown Cooldown)",
    Rarity = "Epic",
    Chance = 15,
    Cooldown = 10,
    Damage = 1000
}

SetBonuses.ElementalLight = {
    RequiredSet = "ExpeditionLight",
    RequiredAmount = 2,
    Description = "Every $Interval seconds, create a Light Field above the Payload that increases all Unit Damage by +$DamageMulti% for $Duration seconds",
    Rarity = "Epic",
    Interval = 30,
    Duration = 15,
    DamageMulti = 35
}

SetBonuses.ElementalTerra = {
    RequiredSet = "ExpeditionTerra",
    RequiredAmount = 2,
    Description = "Terra Attacks have a +$Chance% chance to launch a Rock Throw at their target, dealing $Damage% Damage ($Cooldown Cooldown)",
    Rarity = "Epic",
    Chance = 15,
    Cooldown = 10,
    Damage = 1000
}

SetBonuses.ElementalGale = {
    RequiredSet = "ExpeditionGale",
    RequiredAmount = 2,
    Description = "Enemies that approach the Payload are inflicted with $Knockback ($Cooldown Cooldown)",
    Rarity = "Epic",
    Cooldown = 30,
    Radius = 25,
    KnockbackDuration = 3
}

SetBonuses.ElementalHydro = {
    RequiredSet = "ExpeditionHydro",
    RequiredAmount = 2,
    Description = "Create a Whirlpool around the Payload that slows enemies within $Radius Range by $SlowAmount%",
    Rarity = "Epic",
    Radius = 30,
    SlowAmount = 35
}

SetBonuses.ElementalFlame = {
    RequiredSet = "ExpeditionFlame",
    RequiredAmount = 2,
    Description = "Flame Attacks have a +$Chance% chance to trigger Flame Eruption at their target, dealing $Damage% Damage ($Radius Range, $Cooldown Cooldown)",
    Rarity = "Epic",
    Chance = 15,
    Cooldown = 10,
    Radius = 8,
    Damage = 800
}

SetBonuses.Payload1 = {
    RequiredSet = "Payload",
    RequiredAmount = 2,
    Description = "Restore +$Value Payload Health at every Checkpoint",
    Rarity = "Epic",
    Value = 100
}

SetBonuses.Payload2 = {
    RequiredSet = "Payload",
    RequiredAmount = 3,
    Description = "Increase Payload Speed by +$Value% and EXP Gain by +$BonusMulti%",
    Rarity = "Legendary",
    Value = 20,
    BonusMulti = 5
}

return SetBonuses
