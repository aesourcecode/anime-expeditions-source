local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Utils = require(ReplicatedStorage.Shared.Utils)

local AlucardKit = require(script.Parent.AlucardKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Humanity's Trump Card

All $Bleed and $Bleed​-related $PathTraps that exist in this unit's range have their
source changed to this unit. All $Bleed that is sourced from this unit is enhanced,
increasing its damage factor by {1}%, and cannot be affected by other units.

All $Bleed​-related $Path Traps in this unit's range have their properties enhanced:
- Radius increased by {2}%
- Duration increased by {3}s
- Damage increased by {4}%

On attacking an enemy afflicted with $Bleed:
- This unit will consume all $Bleed stacks, increasing their tick rate to instantly
  complete
- If this unit consumes $Bleed stacks, for both this unit and the unit whom originally
  applied the stack, +{5}% Damage

]]

local BLEED = AlucardKit.Bleed
local SCAN_INTERVAL = 0.1

return function(unit: UnitClass.Class, parameters, maid: Maid.Class, sourceName: string?)
    local parameters = parameters or {}
    local bleedFactorIncrease = parameters[1] and parameters[1] / 100 or 0.05
    local trapRadiusIncrease = parameters[2] and parameters[2] / 100 or 0.25
    local trapDurationIncrease = parameters[3] or 2
    local trapDamageIncrease = parameters[4] and parameters[4] / 100 or 0.25
    local consumeDamage = parameters[5] and parameters[5] / 100 or 0.2
    local passiveName = sourceName or script.Name
    local sourceText = "$" .. passiveName

    local isActive = true
    maid:Add(function()
        isActive = false
    end)

    -- Shown on $AlucardPassive1's Bleed in the unit view
    local removeFactorBonus = unit:AddModifier(AlucardKit.Modifiers.BleedFactorBonus, bleedFactorIncrease)
    AlucardKit.RefreshShownBleed(unit)
    maid:Add(function(): ()
        removeFactorBonus()
        AlucardKit.RefreshShownBleed(unit)
    end)

    -- // Bleed this unit applies (including from Path Traps it took over): enhanced,
    -- protected
    local function getBaseScaling(params): number
        local effectInfo = Information.StatusEffects.Effects[BLEED] or {}
        return params.Scaling or effectInfo.Scaling or 0
    end

    maid:Add(unit:BeforeStatusEffectApplied(function(params)
        if params.EffectName ~= BLEED then
            return
        end
        params.Scaling = getBaseScaling(params) + bleedFactorIncrease
        params[AlucardKit.EnhancedKey] = true
    end))

    maid:Add(unit.StatusEffectApplied:Connect(function(_, statusEffect)
        if statusEffect.EffectName ~= BLEED then
            return
        end
        statusEffect:Protect(unit :: { IsDestroying: boolean? })
    end))

    -- Who gets the consume Damage buff for a Bleed: whoever applied it before a takeover,
    -- or placed its Path Trap
    local function getOriginalSource(statusEffect)
        local params = statusEffect.Parameters
        return params[AlucardKit.OriginalSourceKey] or params.PathTrapOwner or statusEffect.Source
    end

    -- // Takeover: every Bleed in range becomes this unit's
    local function isEnhanced(statusEffect): boolean
        return statusEffect.Parameters[AlucardKit.EnhancedKey] == true
    end

    local function hasLivingOwner(statusEffect): boolean
        local owner = statusEffect.Unit
        return owner ~= nil and next(owner) ~= nil and not owner.IsDestroying
    end

    -- Another Alucard protects its own Bleed, but only after it lands, so this unit's
    -- listener sees it first
    local function isOtherAlucardsOwnBleed(statusEffect): boolean
        if not hasLivingOwner(statusEffect) then
            return false
        end
        return (statusEffect.Unit:GetModifier(AlucardKit.Modifiers.BleedFactorBonus, "Sum") or 0) > 0
    end

    -- A Bleed is only ever stolen once from a living owner. Transfer adds the new Bleed
    -- before the new owner protects it, so without this, Alucards sharing a range would
    -- keep taking it from each other. Once the Alucard that took it is gone, it's
    -- anyone's again
    local function isOtherUnitsBleed(statusEffect): boolean
        if not next(statusEffect) or statusEffect.EffectName ~= BLEED or not statusEffect.IsActive then
            return false
        end
        if statusEffect.Parameters[AlucardKit.OriginalSourceKey] ~= nil and hasLivingOwner(statusEffect) then
            return false
        end
        if statusEffect.Unit == unit or isOtherAlucardsOwnBleed(statusEffect) then
            return false
        end
        return statusEffect:CanBeModifiedBy(unit)
    end

    local function takeOver(statusEffect)
        local extraParams: any = {
            [AlucardKit.OriginalSourceKey] = getOriginalSource(statusEffect),
            [AlucardKit.EnhancedKey] = true
        }
        local wasEnhanced = isEnhanced(statusEffect)

        -- The factor carries over, so an enhanced Bleed isn't enhanced twice
        local newEffect = statusEffect:Transfer(unit, extraParams)
        if not newEffect then
            return
        end
        if not wasEnhanced then
            newEffect:AddDamageFactor(bleedFactorIncrease)
        end
        newEffect:Protect(unit)
    end

    -- Bleed applied in range is enhanced and protected as it lands, so its first tick
    -- already has the bonus and no other unit can consume it first. The owner changes
    -- once the applier is done applying it: Transfer removes the effect, which would cut
    -- the applier's bookkeeping (apply cap, quests) short
    PassiveUtils:OnEnemyStatusEffect(unit, maid, { Name = BLEED }, function(enemy)
        if not isActive or not next(unit) or unit.IsDestroying then
            return
        end
        if not PassiveUtils:IsEnemyInRangeBounds(unit, enemy) then
            return
        end

        for _, statusEffect in table.clone(enemy.StatusEffects) do
            if not isOtherUnitsBleed(statusEffect) or isEnhanced(statusEffect) then
                continue
            end

            statusEffect.Parameters[AlucardKit.EnhancedKey] = true
            statusEffect:AddDamageFactor(bleedFactorIncrease)
            statusEffect:Protect(unit)

            task.defer(function()
                if not isActive or not next(unit) or unit.IsDestroying then
                    return
                end
                if not next(statusEffect) or not statusEffect.IsActive then
                    return
                end
                if not statusEffect:CanBeModifiedBy(unit) then
                    return
                end
                takeOver(statusEffect)
            end)
        end
    end)

    -- // Path Traps: every Bleed one in range becomes this unit's and is enhanced Taken
    -- over once, like Bleed: one already another Alucard's stays with it until that unit
    -- is gone. Enhanced only once, even if a later Alucard takes it over
    local function isPathTrapInRange(trap: PassiveUtils.PathTrap): boolean
        local trapCFrame = trap.Zone:GetCFrame()
        if not trapCFrame then
            return false
        end
        return Utils:GetMagnitude(unit:GetCFrame(), trapCFrame, true) <= (unit:GetStat("Range") or 0)
    end

    local function takeOverPathTraps()
        for _, trap in PassiveUtils:GetPathTraps(unit.GameClass, BLEED) do
            if PassiveUtils:GetPathTrapSource(trap) ~= trap.Owner or trap.Owner == unit then
                continue
            end
            if not isPathTrapInRange(trap) then
                continue
            end

            trap.Source = unit
            if trap.Enhanced then
                continue
            end
            trap.Enhanced = true

            trap.Zone:SetProperty("SizeMultiplier", trap.Zone:GetSizeMultiplier() + trapRadiusIncrease)
            if trap.DespawnTime then
                trap.DespawnTime += trapDurationIncrease
            end
            trap.DamageMultiplier = (trap.DamageMultiplier or 1) + trapDamageIncrease
        end
    end

    -- Back to their owners if this passive goes while the unit stays placed (enhancements
    -- are kept)
    maid:Add(function()
        for _, trap in PassiveUtils:GetPathTraps(unit.GameClass, BLEED) do
            if trap.Source == unit then
                trap.Source = trap.Owner
            end
        end
    end)

    -- Also catches Bleed on enemies that walk into range, and Path Traps placed in range
    maid:Add(task.spawn(function()
        while true do
            unit.TimeManager:Wait(SCAN_INTERVAL)
            if not next(unit) or unit.IsDestroying then
                return
            end

            for _, enemy in unit:GetEnemiesInRange() do
                if not enemy:HasStatusEffect(BLEED) then
                    continue
                end

                for _, statusEffect in table.clone(enemy.StatusEffects) do
                    if isOtherUnitsBleed(statusEffect) then
                        takeOver(statusEffect)
                    end
                end
            end

            takeOverPathTraps()
        end
    end))

    -- // Consume [unit] = its consume Damage buff, applied once and kept until this
    -- passive is removed
    local consumeBuffs = setmetatable({}, { __mode = "k" })

    local function grantConsumeBuff(targetUnit: UnitClass.Class)
        local buff = consumeBuffs[targetUnit]
        if buff and next(buff) then
            return
        end

        consumeBuffs[targetUnit] = unit:ApplyBuff(targetUnit, {
            Stat = "Damage",
            Value = consumeDamage,
            Type = "Multiply",
            SourceText = sourceText,
            StackId = AlucardKit.StackIds.ConsumeDamage
        })
    end

    maid:Add(function()
        for _, buff in consumeBuffs do
            if next(buff) then
                buff:Destroy()
            end
        end
        table.clear(consumeBuffs)
    end)

    -- This unit and every unit whose Bleed was consumed
    local function grantConsumers(sourceIds: { [string]: true })
        grantConsumeBuff(unit)

        for sourceId in sourceIds do
            if sourceId == unit.ID then
                continue
            end

            local sourceUnit = Nodes.GET_GAME_UNIT_FROM_ID:InvokeSelf(tostring(sourceId))
            if not sourceUnit or not next(sourceUnit) or sourceUnit.IsDestroying then
                continue
            end
            grantConsumeBuff(sourceUnit)
        end
    end

    local function consumeBleeds(enemy: UnitClass.Enemy)
        local sourceIds = {}
        local consumed = false

        for _, statusEffect in table.clone(enemy.StatusEffects) do
            if not next(statusEffect) or statusEffect.EffectName ~= BLEED or not statusEffect.IsActive then
                continue
            end
            if not statusEffect:CanBeModifiedBy(unit) then
                continue
            end

            local originalSource = getOriginalSource(statusEffect)
            if originalSource then
                sourceIds[tostring(originalSource)] = true
            end

            statusEffect:CompleteInstantly()
            consumed = true
            if not enemy.Alive then
                break
            end
        end

        if consumed then
            grantConsumers(sourceIds)
        end
    end

    -- Only on the first hit of each attack per enemy, so Bleed from that attack's own
    -- hits isn't consumed
    local consumeAttackId: string? = nil
    local consumedEnemies = setmetatable({}, { __mode = "k" })

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if not AlucardKit.IsOwnAttack(damageInfo) then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) or not enemy.Alive then
            return
        end

        if damageInfo.AttackId ~= consumeAttackId then
            consumeAttackId = damageInfo.AttackId
            table.clear(consumedEnemies)
        end

        if consumedEnemies[enemy] then
            return
        end
        consumedEnemies[enemy] = true
        consumeBleeds(enemy)
    end))
end
