local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Any enemy entering {1}% of this units current range triggers a Full AoE attack which:

- Applies $Dismember to all enemies in range
- Deals {2}% of this units current damage over {3} hits
- Grants all units in range {4}% $Physical damage

{5} second cooldown
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local triggerRange = (parameters[1] or 100) / 100
    local damageMulti = parameters[2] and parameters[2] / 100 or 1
    local hitCount = math.max(math.floor(parameters[3] or 1), 1)
    local physicalDamageIncrease = parameters[4] and parameters[4] / 100 or 0.1
    local cooldown = parameters[5] or 5

    local cooldownTimer = unit:GetTimer(script.Name, {
        Interval = cooldown,
        FillGradient = "Purple",
        Passive = parameters.Passive,
        Hidden = true
    })
    cooldownTimer:Pause()
    maid:Add(cooldownTimer)

    local canTrigger = true
    local physicalBuffs = {}
    local trackedUnits = {}
    local physicalBuffActive = false

    local triggerZone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        SizeMultiplier = triggerRange,
        Color = Color3.new(0.647059, 0.376471, 1)
    })
    local rangeZone = PassiveUtils:CreateZone(unit, {
        Name = `{script.Name}Range`,
        Hidden = true
    })
    maid:Add(triggerZone)
    maid:Add(rangeZone)

    local function clearPhysicalBuff(targetUnit: UnitClass.Class)
        local buff = physicalBuffs[targetUnit]
        if not buff then
            return
        end

        physicalBuffs[targetUnit] = nil
        if buff and next(buff) then
            buff:Destroy()
        end
    end

    local function canBuffUnit(targetUnit: UnitClass.Class): boolean
        if not physicalBuffActive then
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
        if targetUnit:GetArchetype() ~= "Physical" then
            return false
        end
        if not unit:IsUnitInRange(targetUnit) then
            return false
        end

        return true
    end

    local function updatePhysicalBuff(targetUnit: UnitClass.Class)
        if not canBuffUnit(targetUnit) then
            clearPhysicalBuff(targetUnit)
            return
        end

        local buff = physicalBuffs[targetUnit]
        if buff and next(buff) then
            if buff:GetValue() ~= physicalDamageIncrease then
                buff:SetValue(physicalDamageIncrease)
            end
            return
        end

        physicalBuffs[targetUnit] = unit:ApplyBuff(targetUnit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = physicalDamageIncrease,
            SourceText = "$" .. script.Name,
            StackId = "KafkaPassive3_Physical",
            RequiredArchetype = "Physical"
        })
    end

    local function updateAllPhysicalBuffs()
        if not unit.GameClass then
            return
        end

        for _, targetUnit in unit.GameClass:GetGamePlayerUnits(true) do
            updatePhysicalBuff(targetUnit)
        end
    end

    local function clearPhysicalBuffs()
        physicalBuffActive = false
        for targetUnit in table.clone(physicalBuffs) do
            clearPhysicalBuff(targetUnit)
        end
    end

    local function damageEnemy(enemy: UnitClass.Enemy)
        local damage = unit:GetDamage() * damageMulti / hitCount

        for hitIndex = 1, hitCount do
            maid:Add(unit.TimeManager:Delay((hitIndex - 1) * 0.1, function()
                if not PassiveUtils:IsValidEnemy(enemy) then
                    return
                end

                unit:DamageEnemy(enemy, {
                    Damage = damage,
                    AttackType = "Extra",
                    SkillName = script.Name
                })
            end))
        end
    end

    local triggerAttack: () -> ()

    local function startCooldown()
        canTrigger = false
        cooldownTimer:Resume()
        cooldownTimer:ResetStartTime()
        cooldownTimer:Show()
        maid:Add(unit.TimeManager:Delay(cooldown, function()
            canTrigger = true
            cooldownTimer:Pause()
            cooldownTimer:Hide()

            for _, enemy in triggerZone.Inside do
                if PassiveUtils:IsValidEnemy(enemy) and triggerZone:IsInRange(enemy) then
                    triggerAttack()
                    break
                end
            end
        end))
    end

    triggerAttack = function()
        if not canTrigger then
            return
        end

        startCooldown()
        unit:GetSignal("KafkaPassive3Attack"):Fire()

        physicalBuffActive = true
        updateAllPhysicalBuffs()

        for _, enemy in rangeZone.Inside do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            unit:ApplyStatusEffect(enemy, "Dismember")
            damageEnemy(enemy)
            unit:GetSignal("KafkaPassive3Hit"):Fire(enemy)
        end
    end

    maid:Add(triggerZone.Entered:Connect(function(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        triggerAttack()
    end))

    if unit.GameClass then
        local function trackUnit(targetUnit: UnitClass.Class)
            if trackedUnits[targetUnit] then
                return
            end
            if not targetUnit or not next(targetUnit) then
                return
            end

            trackedUnits[targetUnit] = true
            updatePhysicalBuff(targetUnit)

            maid:Add(targetUnit.CFrameChanged:Connect(function()
                updatePhysicalBuff(targetUnit)
            end))
            if targetUnit.ArchetypeChanged then
                maid:Add(targetUnit.ArchetypeChanged:Connect(function()
                    updatePhysicalBuff(targetUnit)
                end))
            end
            maid:Add(targetUnit.Destroying:Connect(function()
                trackedUnits[targetUnit] = nil
                clearPhysicalBuff(targetUnit)
            end))
        end

        for _, targetUnit in unit.GameClass:GetGamePlayerUnits(true) do
            trackUnit(targetUnit)
        end

        maid:Add(unit.GameClass.UnitAdded:Connect(trackUnit))
        maid:Add(PassiveUtils:OnStatChanged(unit, "Range", updateAllPhysicalBuffs))
        maid:Add(unit.CFrameChanged:Connect(updateAllPhysicalBuffs))
    end

    maid:Add(function()
        clearPhysicalBuffs()
        table.clear(physicalBuffs)
        table.clear(trackedUnits)
    end)
end
