local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
At full $ControlMeter stacks, unlock this passive.

For {1} seconds:

- Increase damage by {2}%
- Decrease SPA by {3}%
- Increase AoE Size by {4}%

Enemies hit by $KafkaPassive3:

- Deals {5}% of this units current damage over {6} hits
- Grants all units in range {7}% $Physical damage

Once timer runs out, reset $ControlMeter to 0
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local duration = parameters[1] or 10
    local damageIncrease = parameters[2] and parameters[2] / 100 or 0.1
    local spaDecrease = parameters[3] and parameters[3] / 100 or 0.1
    local aoeIncrease = parameters[4] and parameters[4] / 100 or 0.1
    local passive3Damage = parameters[5] and parameters[5] / 100 or 1
    local hitCount = math.max(math.floor(parameters[6] or 1), 1)
    local physicalDamageIncrease = parameters[7] and parameters[7] / 100 or 0.1

    local controlMeter = unit:WaitForMeter("ControlMeter")
    if not controlMeter then
        return
    end

    local activeMaid = nil
    local physicalBuffs = {}
    local trackedUnits = {}
    local physicalBuffActive = false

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

    local function damagePassive3Enemy(enemy: UnitClass.Enemy)
        local damage = unit:GetDamage() * passive3Damage / hitCount

        for hitIndex = 1, hitCount do
            activeMaid:Add(unit.TimeManager:Delay((hitIndex - 1) * 0.1, function()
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

    local function activate()
        if activeMaid then
            return
        end
        if not controlMeter:IsMaxed() then
            return
        end

        activeMaid = Maid.new()
        maid.KafkaPassive2Active = activeMaid
        table.clear(physicalBuffs)
        table.clear(trackedUnits)
        physicalBuffActive = false

        activeMaid:Add(unit:ApplyBuff(unit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = damageIncrease,
            SourceText = "$" .. script.Name,
            StackId = "KafkaPassive2_Damage",
            Duration = duration
        }))
        activeMaid:Add(unit:ApplyBuff(unit, {
            Stat = "SPA",
            Type = "Multiply",
            Value = -spaDecrease,
            SourceText = "$" .. script.Name,
            StackId = "KafkaPassive2_SPA",
            Duration = duration
        }))
        activeMaid:Add(unit:ApplyBuff(unit, {
            Stat = "HitboxSize",
            Type = "Multiply",
            Value = aoeIncrease,
            SourceText = "$" .. script.Name,
            StackId = "KafkaPassive2_AOE",
            Duration = duration
        }))

        activeMaid:Add(unit:GetSignal("KafkaPassive3Hit"):Connect(function(enemy)
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            damagePassive3Enemy(enemy)

            physicalBuffActive = true
            updateAllPhysicalBuffs()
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

                activeMaid:Add(targetUnit.CFrameChanged:Connect(function()
                    updatePhysicalBuff(targetUnit)
                end))
                if targetUnit.ArchetypeChanged then
                    activeMaid:Add(targetUnit.ArchetypeChanged:Connect(function()
                        updatePhysicalBuff(targetUnit)
                    end))
                end
                activeMaid:Add(targetUnit.Destroying:Connect(function()
                    trackedUnits[targetUnit] = nil
                    clearPhysicalBuff(targetUnit)
                end))
            end

            for _, targetUnit in unit.GameClass:GetGamePlayerUnits(true) do
                trackUnit(targetUnit)
            end

            activeMaid:Add(unit.GameClass.UnitAdded:Connect(trackUnit))
            activeMaid:Add(PassiveUtils:OnStatChanged(unit, "Range", updateAllPhysicalBuffs))
            activeMaid:Add(unit.CFrameChanged:Connect(updateAllPhysicalBuffs))
        end

        local activeTimer = unit:GetTimer(script.Name, {
            Interval = duration,
            FillGradient = "Purple",
            Passive = parameters.Passive
        })
        activeMaid:Add(activeTimer)
        activeMaid:Add(activeTimer.Ticked:Connect(function()
            controlMeter:Remove(controlMeter:GetValue())
            clearPhysicalBuffs()
            activeMaid:Destroy()
            activeMaid = nil
            maid.KafkaPassive2Active = nil
        end))
    end

    maid:Add(controlMeter.Maxed:Connect(activate))
    maid:Add(function()
        clearPhysicalBuffs()
    end)
    activate()
end
