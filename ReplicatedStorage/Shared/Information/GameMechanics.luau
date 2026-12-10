local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Images = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Images"))

local Mechanics = {}

function Mechanics:Get(mechanic: string)
    return Mechanics.List[mechanic]
end

Mechanics.List = {
    ["ExpeditionGetoPhase1"] = {
        DisplayName = "Phase 1",
        Description = "Every $SpawnInterval seconds, summon between three monsters, each having different mechanics",
        Icon = Images.ModifierIcons.Tank,

        SpawnInterval = 10,
        EnemyTypes = { "Summon 1", "Summon 2", "Summon 3" },
        Modifiers = { "Cage", "Fear", "Warlock" }
    },
    ["ExpeditionGetoPhase2"] = {
        DisplayName = "Phase 2",
        Description = "Enter a phase when hitting $Health_Trigger% Health, which gains resistance, starts a countdown & summon all of his monsters. If defeated within the countdown, the enemy gets weakened, otherwise, absorb the monsters and heal based off their health",
        Icon = Images.ModifierIcons.Tank,
        Health_Trigger = 50,
        Thresholds = { 0.5 }, -- Visual only, should match Health_Trigger

        Countdown = 30,
        EnemyTypes = { "Summon 1", "Summon 2", "Summon 3" },
        ReducedDamage = 20,
        WeakenDebuff = 20,

        Priority = 1
    },
    ["ExpeditionFlowerBoss"] = {
        DisplayName = "Oopsie Daisy",
        Description = "Permanently holds an archetype resistance, cycling between $Physical and $Magical upon each skull consumed. Upon losing a skull it splits into two, halving its health and attack damage each time, while gaining increased regeneration and a stacking modifier; $Reinforced, $Soldier, then $Veil.",
        Icon = Images.ModifierIcons.Tank,

        Thresholds = { 0.8, 0.5, 0.2 },
        Modifiers = { "Reinforced", "Soldier", "Veil" },
        RegenModifiers = { "Regen1", "Regen1", "Regen2", "Regen3" }
    },
    ["ExpeditionDressrosaBoss"] = {
        DisplayName = "Oopsie Daisy",
        Description = "Every $StringInterval seconds, attach a string onto a random unit, stunning them if they kill too many enemies; when Doffy reaches $Health_Trigger% health, he raises $PillarCount pillars around the Payload that slow it by $PillarSlow% each and make him invincible until all pillars are destroyed.",
        Icon = Images.ModifierIcons.Tank,

        Health_Trigger = 50,
        Thresholds = { 0.5 }, -- Visual only, should match Health_Trigger

        StringInterval = 10,
        StringCount = 1,
        StringDuration = 5,
        StringKillCap = 3,
        StringStunDuration = 3,

        PillarSlow = 0.15,
        PillarCount = 4,
        PillarHealth = 5000
    },
    ["ExpeditionCellBoss"] = {
        DisplayName = "Phase 1",
        Description = "Immune to damage, and spawns jrs where every $KillThreshold took down, take $ThresholdDamagePercent% damage. Upon reaching $Health_Trigger% health, he stops for a few seconds & all jrs are despawned, then he and his jrs gain modifiers.",
        Icon = Images.ModifierIcons.Tank,

        Health_Trigger = 50,
        Thresholds = { 0.5 }, -- Visual only, should match Health_Trigger

        ManageEnemySpawning = true,
        EnemyTypes = { "Basic 2" },
        SpawnInterval = 0.925,

        KillThreshold = 10,
        ThresholdDamagePercent = 15,
        Phase2ThresholdDamagePercent = 25,

        PhaseVariantModifiers = { "Armored" },
        PhaseModifiers = {}
    },

    ["InfernalMechanic"] = {
        DisplayName = "Phase 1",
        Description = "",
        Icon = Images.ModifierIcons.Tank,

        Interval = { 8, 20 },
        StunDuration = 5,
        Speed = 3,
        MaxActive = 3,
        SpawnRadiusMin = 25,
        SpawnRadiusMax = 40
    }
}

return Mechanics
