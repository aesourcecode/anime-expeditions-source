local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CidKit = require(ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives.Cid.CidKit)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
Total-Area Nuclear: On activation:
- Remove any existing $Radiation stacks from all enemies
- Starting at {1}% of this unit's damage, each stack of $Radiation removed will increase
  this ability's damage by +{2}% (Total Cap: {3}%) After a {4}s delay:
- Charges, then fires
- This ability will hit every enemy on the map

Each $Radiation is one stack plus one per boost (CidKit.GetRadiationStacks), and every
$Radiation on the map is removed outright. {3} caps that added damage, on top of {1} (500% +
up to 500%). The damage is set on activation, so stacks added during the delay or the
charge don't count. The blast goes past Shields (IgnoreShield) and every enemy modifier
(IgnoreModifiers): Bulwark, damage reductions, modifier resistances, overhealth (left
intact) and Veil/Burrowing untargetability. Untargetable boss phases and events still
block it
]]

local Ability = {}

-- Matches the UnitVisualEffects/Cid/CidAbility1 timeline: the blast lands with the
-- FloorImpact (0.45s Charge + 1.85s Nuke + 1s), so the damage can't drift from the VFX
local CHARGE_TIME = 3.3

-- The blast would hit nothing
function Ability.CanAutoUse(unit: UnitClass.Class, _parameters: {}): boolean
    return next(unit.GameClass.Enemies) ~= nil
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local gameClass = unit.GameClass

    local baseDamage = parameters[1] and parameters[1] / 100 or 5
    local damagePerStack = parameters[2] and parameters[2] / 100 or 0.1
    local growthCap = parameters[3] and parameters[3] / 100 or 5
    local castDelay = parameters[4] or 3

    -- Radiation is taken on activation, so it stops ticking during the delay
    local stacks = 0
    for _, enemy in table.clone(gameClass.Enemies) do
        if not PassiveUtils:IsValidEnemy(enemy) then
            continue
        end

        local radiation: any = CidKit.FindRadiation(enemy)
        if radiation then
            stacks += CidKit.GetRadiationStacks(radiation)
            enemy:RemoveStatusEffectByName(CidKit.Radiation)
        end
    end
    local damageMultiplier = baseDamage + math.min(damagePerStack * stacks, growthCap)

    -- Nothing else happens during the delay: the charge starts once it ends
    local function cast()
        -- No basic attacks while charging. Stopped before the cast, since StopAttack also
        -- stops VFX
        unit:PauseAttackLoop()
        unit:ClearQueuedAttacks()
        unit:StopAttack()

        local chargeOver = false
        local function finishCharge()
            if chargeOver then
                return
            end
            chargeOver = true
            if next(unit) then
                unit:ResumeAttackLoop()
            end
        end
        -- Cut mid-charge (e.g. abilities disabled): the blast never fires, so its VFX
        -- stops with it
        abilityMaid:Add(function()
            if not chargeOver and next(unit) and not unit.IsDestroying then
                unit:StopVFX(script.Name)
            end
            finishCharge()
        end)

        unit:CastVFX({
            SkillName = script.Name,
            Persistent = true,
            Duration = CHARGE_TIME
        })

        abilityMaid:Add(unit.TimeManager:Delay(CHARGE_TIME, function()
            finishCharge()

            local owner = unit:GetOwner()
            local params = gameClass:GetParameters() or {}
            for _, enemy in table.clone(gameClass.Enemies) do
                if not PassiveUtils:IsValidEnemy(enemy) or not enemy.Alive then
                    continue
                end

                unit:DamageEnemy(enemy, {
                    Damage = unit:GetDamage() * damageMultiplier,
                    AttackType = "Extra",
                    IgnoreShield = true,
                    IgnoreModifiers = true,
                    IgnoreResistanceModifier = true
                })

                -- NUKE Cthulhu quest objective

                -- killed by this blast?
                if enemy.Alive ~= false and (enemy:GetHealth() or 0) > 0 then
                    continue
                end
                if params.Gamemode ~= "CthulhuEvent" then
                    continue
                end
                -- cthulhu is the only boss in the cthulhu event
                if not enemy:HasModifier("Boss", true) then
                    continue
                end
                if not owner then
                    continue
                end
                Nodes.QUEST_INCREMENT_OBJECTIVE:FireSelf(owner, "CidNukeCthulhu", 1, {})
                break -- one kill is enough
            end
        end))
    end

    -- Cut during the delay: the cast never starts
    abilityMaid:Add(unit.TimeManager:Delay(castDelay, cast))
end

return Ability
