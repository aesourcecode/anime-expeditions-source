local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit's attacks cycle through 3 attacks:

$Understand:

On attack:

- Apply $AlchemyMark (Capacity: {1})
- $AlchemyMark will not be removed through each rotation

$Deconstruct:

On attack:

- Grants all units in range {2}% $Magical damage per $AlchemyMark applied (Capacity {3}%
  $Magical damage) For {7} seconds

$Reconstruct:

On attack:

- Deal {4}% of this unit's current damage
- Apply {5}% $Slow for {6} seconds
]]

local ACTIVE_MAGICAL_SOURCES = {}

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local alchemyMarkCapacity = parameters[1] or 3
    local magicalDamageIncrease = parameters[2] and parameters[2] / 100 or 0.1
    local magicalDamageCap = parameters[3] and parameters[3] / 100 or 1
    local reconstructDamage = parameters[4] and parameters[4] / 100 or 1
    local slowScaling = parameters[5] and parameters[5] / 100 or 0.1
    local slowDuration = parameters[6] or 5
    local magicalBuffDuration = parameters[7] or 5
    local gameClass = unit.GameClass

    local enemyRotations = {}
    local magicalBuffs = {}
    local trackedUnits = {}
    local alchemyMarks = {}
    local currentMagicalBuff = 0

    unit.EdwardAlchemyMarkCapacity = alchemyMarkCapacity

    local function getMarkCapacity(): number
        return math.max(math.floor(alchemyMarkCapacity + (unit.EdwardAlchemyMarkCapacityBonus or 0)), 0)
    end

    local function getMagicalDamageIncrease(): number
        return magicalDamageIncrease + (unit.EdwardDeconstructBonus or 0)
    end

    local function getSlowScaling(): number
        return slowScaling + (unit.EdwardReconstructSlowBonus or 0)
    end

    local function getAlchemyMarkCount(): number
        local markCount = 0
        if not gameClass then
            return markCount
        end

        for _, enemy in gameClass.Enemies do
            if enemy and next(enemy) and enemy.Alive then
                markCount += enemy:GetStatusEffectCount("AlchemyMark")
            end
        end
        return markCount
    end

    local function isActiveMagicalSource(): boolean
        local owner = unit:GetOwner()
        if not owner then
            return true
        end

        local activeUnit = ACTIVE_MAGICAL_SOURCES[owner]
        if activeUnit and next(activeUnit) and not activeUnit.IsDestroying then
            return activeUnit == unit
        end

        ACTIVE_MAGICAL_SOURCES[owner] = unit
        return true
    end

    local function clearMagicalBuff(targetUnit: UnitClass.Class)
        local buff = magicalBuffs[targetUnit]
        if not buff then
            return
        end

        magicalBuffs[targetUnit] = nil
        if buff and next(buff) then
            buff:Destroy()
        end
    end

    local function clearMagicalBuffs()
        currentMagicalBuff = 0
        for targetUnit in table.clone(magicalBuffs) do
            clearMagicalBuff(targetUnit)
        end
    end

    local function canBuffUnit(targetUnit: UnitClass.Class): boolean
        if currentMagicalBuff <= 0 then
            return false
        end
        if targetUnit == unit then
            return false
        end
        if not targetUnit or not next(targetUnit) then
            return false
        end
        if targetUnit.IsDestroying then
            return false
        end
        if targetUnit:GetArchetype() ~= "Magical" then
            return false
        end
        if not unit:IsUnitInRange(targetUnit) then
            return false
        end

        return true
    end

    local function updateMagicalBuff(targetUnit: UnitClass.Class)
        if not canBuffUnit(targetUnit) then
            clearMagicalBuff(targetUnit)
            return
        end

        local buff = magicalBuffs[targetUnit]
        if buff and next(buff) then
            if buff:GetValue() ~= currentMagicalBuff then
                buff:SetValue(currentMagicalBuff)
            end
            return
        end

        magicalBuffs[targetUnit] = unit:ApplyBuff(targetUnit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = currentMagicalBuff,
            SourceText = "$" .. script.Name,
            StackId = "EdwardAlphonsePassive1_Magical",
            StackLimit = magicalDamageCap,
            RequiredArchetype = "Magical"
        })
    end

    local function updateAllMagicalBuffs()
        if not gameClass then
            return
        end

        for _, targetUnit in gameClass:GetGamePlayerUnits(true) do
            updateMagicalBuff(targetUnit)
        end
    end

    local function applyAlchemyMark(enemy: UnitClass.Enemy, amount: number)
        if amount <= 0 then
            return
        end

        local capacity = getMarkCapacity()
        local currentStacks = enemy:GetStatusEffectCount("AlchemyMark")
        local stacksToApply = math.min(math.floor(amount), math.max(capacity - currentStacks, 0))
        if stacksToApply <= 0 then
            return
        end

        for _ = 1, stacksToApply do
            local statusEffect = unit:ApplyStatusEffect(enemy, "AlchemyMark", {
                Duration = 999_999,
                IgnoreCooldown = true,
                IgnoreApplyCount = true
            })
            if statusEffect then
                table.insert(alchemyMarks, statusEffect)
                statusEffect.Maid:GiveTask(function()
                    local index = table.find(alchemyMarks, statusEffect)
                    if index then
                        table.remove(alchemyMarks, index)
                    end
                end)
            end
        end
    end

    local function understand(enemy: UnitClass.Enemy)
        applyAlchemyMark(enemy, 1)

        local extraMarks = unit.EdwardAlchemyExtraMark or 0
        if extraMarks > 0 then
            applyAlchemyMark(enemy, extraMarks)
        end
    end

    local function deconstruct(enemy: UnitClass.Enemy)
        if not isActiveMagicalSource() then
            return
        end

        local alchemyMarkCount = getAlchemyMarkCount()
        currentMagicalBuff = math.min(alchemyMarkCount * getMagicalDamageIncrease(), magicalDamageCap)
        if currentMagicalBuff <= 0 then
            maid.EdwardAlphonseMagicalBuffDuration = nil
            clearMagicalBuffs()
            return
        end

        updateAllMagicalBuffs()
        maid.EdwardAlphonseMagicalBuffDuration = unit.TimeManager:Delay(magicalBuffDuration, clearMagicalBuffs)
    end

    local function reconstruct(enemy: UnitClass.Enemy)
        unit:DamageEnemy(enemy, {
            Damage = unit:GetDamage() * reconstructDamage,
            AttackType = "Extra",
            SkillName = script.Name
        })
        unit:ApplyStatusEffect(enemy, "Slow", {
            SpeedScaling = getSlowScaling(),
            Duration = slowDuration
        })
    end

    local function getActionIndex(enemy: UnitClass.Enemy): number
        local actionIndex = enemyRotations[enemy] or 1
        local markCapacity = getMarkCapacity()

        if
            unit.EdwardSkipUnderstandAtMaxMarks
            and markCapacity > 0
            and enemy:GetStatusEffectCount("AlchemyMark") >= markCapacity
        then
            if actionIndex == 1 then
                actionIndex = 2
            end
            enemyRotations[enemy] = if actionIndex == 2 then 3 else 2
            return actionIndex
        end

        enemyRotations[enemy] = (actionIndex % 3) + 1
        return actionIndex
    end

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local nextAttackMarks = unit.EdwardNextAlchemyMarks or 0
        if nextAttackMarks > 0 then
            unit.EdwardNextAlchemyMarks = nil
            applyAlchemyMark(enemy, nextAttackMarks)
        end

        local actionIndex = getActionIndex(enemy)
        if actionIndex == 1 then
            understand(enemy)
        elseif actionIndex == 2 then
            deconstruct(enemy)
        else
            reconstruct(enemy)
        end
    end))

    if gameClass then
        local function trackUnit(targetUnit: UnitClass.Class)
            if trackedUnits[targetUnit] then
                return
            end
            if not targetUnit or not next(targetUnit) then
                return
            end

            trackedUnits[targetUnit] = true
            updateMagicalBuff(targetUnit)

            maid:Add(targetUnit.CFrameChanged:Connect(function()
                updateMagicalBuff(targetUnit)
            end))
            if targetUnit.ArchetypeChanged then
                maid:Add(targetUnit.ArchetypeChanged:Connect(function()
                    updateMagicalBuff(targetUnit)
                end))
            end
            maid:Add(targetUnit.Destroying:Connect(function()
                trackedUnits[targetUnit] = nil
                clearMagicalBuff(targetUnit)
            end))
        end

        for _, targetUnit in gameClass:GetGamePlayerUnits(true) do
            trackUnit(targetUnit)
        end

        maid:Add(gameClass.UnitAdded:Connect(trackUnit))
        maid:Add(PassiveUtils:OnStatChanged(unit, "Range", updateAllMagicalBuffs))
        maid:Add(unit.CFrameChanged:Connect(updateAllMagicalBuffs))
    end

    maid:Add(function()
        if unit and next(unit) and unit.EdwardAlchemyMarkCapacity == alchemyMarkCapacity then
            unit.EdwardAlchemyMarkCapacity = nil
        end
        local owner = unit and next(unit) and unit:GetOwner()
        if owner and ACTIVE_MAGICAL_SOURCES[owner] == unit then
            ACTIVE_MAGICAL_SOURCES[owner] = nil
        end

        clearMagicalBuffs()
        for _, statusEffect in table.clone(alchemyMarks) do
            if statusEffect and next(statusEffect) then
                statusEffect:Destroy()
            end
        end
        table.clear(enemyRotations)
        table.clear(magicalBuffs)
        table.clear(trackedUnits)
        table.clear(alchemyMarks)
    end)
end
