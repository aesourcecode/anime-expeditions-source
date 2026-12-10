local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local PeronaKit = require(script.Parent.PeronaKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Mysterious Four's Princess: When a $OnePieceCategory unit attacks an enemy within this
unit's range:
- Enemies hit are inflicted with $Gloom for {1}s
- $Gloom: Enemies afflicted are immobilized for {2}s and cannot inflict $StatusEffects on
  units for the effect's duration

On attack against enemies afflicted with $Gloom, inflict $Possession
- $Possession: Upon death, revive as friendly summon for {3}% of this unit's damage (Cap:
  {4})

"This unit's range" includes her Small Ghosts' ($PeronaAbility1), and their attacks count
as hers, so they inflict $Possession too. Any player's One Piece units count for $Gloom,
and any $Gloom counts for $Possession. The enemy has to already have $Gloom when the hit
lands: the hit that first Glooms it doesn't possess it.

$Possession lasts until the enemy dies. The revive is this passive's: it watches the
enemies she possessed (again on re-add, e.g. after a Cage) and spawns the summon where
they die, walking back along the path. Nothing spawns while she has {4} of them alive.
Selling her (removing her from the map, not re-adding this passive) takes her $Possessions
off, so those enemies' own death spawns happen again.

$PeronaEquipmentPassive1 is this same module
]]

-- Units whose $Possessions come off when they're removed. Per unit rather than per
-- passive, so a re-add neither strips them nor connects twice
local stripsOnRemoval = setmetatable({}, { __mode = "k" })

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local gloomDuration = parameters[1] or 8
    local immobilizeDuration = parameters[2] or 2
    local summonShare = parameters[3] and parameters[3] / 100 or 0.3
    local summonCap = parameters[4] or 5

    local gloomValues: PeronaKit.GloomValues = {
        Duration = gloomDuration,
        ImmobilizeDuration = immobilizeDuration
    }

    -- // Possession
    local summonPool = "Possessed"

    local possessedCounter = unit:GetCounter(script.Name, {
        DisplayName = "Possessed",
        MaxValue = summonCap,
        FillGradient = "Purple",
        Passive = parameters.Passive
    })
    maid:Add(possessedCounter)

    -- Looked up each time, not captured: summons from before a re-add still update the
    -- new counter
    local function updateCounter()
        if not next(unit) then
            return
        end
        local counter = unit.Counters[script.Name]
        if counter and next(counter) then
            counter:Set(PassiveUtils:GetPooledSummonCount(unit, summonPool))
        end
    end
    updateCounter()

    local function revive(enemy: UnitClass.Enemy)
        if not PassiveUtils:IsValidUnit(unit) then
            return
        end

        -- Her Damage stat, not GetDamage: summons add her element / archetype bonuses on
        -- every hit
        local damage = unit:GetStat("Damage") * summonShare
        local summon = PassiveUtils:SpawnPooledSummon(unit, summonPool, summonCap, {
            Name = "Possessed",
            ModelName = PeronaKit.PossessionSummonModel,
            Damage = damage,
            Health = damage
        }, enemy)
        if not summon then
            return
        end

        updateCounter()
        -- Deferred: the pool drops the summon in its own cleanup task, which may run
        -- after this one
        summon.Maid:Add(function()
            task.defer(updateCounter)
        end)
    end

    local function getOwnPossession(enemy: UnitClass.Enemy): any
        local possession: any = enemy:GetStatusEffectByName(PeronaKit.Possession)
        return if possession and possession.Unit == unit then possession else nil
    end

    -- Watched once per enemy, even if it's possessed again after a cleanse. Died runs
    -- while its effects and position are still readable
    local function watch(enemy: UnitClass.Enemy)
        if maid[enemy] then
            return
        end
        maid[enemy] = enemy.Died:Once(function()
            -- Still hers: it could have been cleansed since
            if getOwnPossession(enemy) then
                revive(enemy)
            end
        end)
        enemy.Destroyed:Once(function()
            maid[enemy] = nil
        end)
    end

    local function possess(enemy: UnitClass.Enemy)
        if enemy:HasStatusEffect(PeronaKit.Possession) then
            return
        end
        if not unit:ApplyStatusEffect(enemy, PeronaKit.Possession, {}) then
            return
        end
        watch(enemy)
    end

    -- Enemies she possessed before this passive was re-added (passives disabled then
    -- enabled) keep their Possession, so they're watched again
    local gameClass = unit.GameClass
    if gameClass then
        for _, enemy in gameClass.Enemies do
            if PassiveUtils:IsValidEnemy(enemy) and getOwnPossession(enemy) then
                watch(enemy)
            end
        end
    end

    -- Sold: her Possessions would only block those enemies' death spawns now, so they
    -- come off
    if gameClass and not stripsOnRemoval[unit] then
        stripsOnRemoval[unit] = true
        unit.Destroying:Once(function()
            for _, enemy in table.clone(gameClass.Enemies) do
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end

                local possession = getOwnPossession(enemy)
                if possession then
                    possession.ForceRemoved = true
                    possession:Destroy()
                end
            end
        end)
    end

    PeronaKit.ConnectAnyAttack(unit, maid, function(attacker, damageInfo)
        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidUnit(unit) or not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        -- Before this hit's own Gloom, so only an enemy that was already Gloomed is
        -- possessed
        if PeronaKit.CountsAsPerona(unit, attacker) and enemy:HasStatusEffect(PeronaKit.Gloom) then
            possess(enemy)
        end

        local tags = attacker:GetTags()
        if tags and tags[PeronaKit.OnePieceTag] and PeronaKit.IsEnemyInRange(unit, enemy) then
            PeronaKit.InflictGloom(unit, enemy, gloomValues)
        end
    end)
end
