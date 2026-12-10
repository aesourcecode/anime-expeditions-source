local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
If the $SkullKnightSelected unit has less damage than this unit:
- Increase this unit's damage by {1}%

If the $SkullKnightSelected unit has more damage than this unit:
- Increase the $SkullKnightSelected unit's range by {2}%
- Increase the $SkullKnightSelected unit's AoE Size by {3}%

If the $SkullKnightSelected unit is $Guts or $HolyGriffith:
- Also increase the $SkullKnightSelected unit's damage by {1}%
- Increase the $SkullKnightSelected unit's range by {2}%
- Increase the $SkullKnightSelected unit's AoE Size by {3}%
]]

local function isSpecialSelected(unitName: string): boolean
    return unitName:sub(1, 4) == "Guts" or unitName == "GriffithSilver"
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local damageIncrease = parameters[1] and parameters[1] / 100 or 0.1
    local rangeIncrease = parameters[2] and parameters[2] / 100 or 0.1
    local hitboxSizeIncrease = parameters[3] and parameters[3] / 100 or 0.1

    local selectedUnit = (unit :: any).SkullKnightSelected :: UnitClass.Class?
    if not selectedUnit then
        return
    end

    local buffMaid = Maid.new()
    local damageBuff = nil
    local selectedDamageBuff = nil
    local rangeBuff = nil
    local hitboxSizeBuff = nil
    local updating = false
    local cleaningUp = false

    maid:Add(function()
        cleaningUp = true
        buffMaid:Destroy()
    end)

    local function getDamageWithoutBuff(targetUnit: UnitClass.Class, ignoredBuff)
        local statParameters = targetUnit:GetStatParameters()
        if ignoredBuff and next(ignoredBuff) then
            local buffs = {}
            for _, buffData in statParameters.Buffs do
                if buffData ~= ignoredBuff:GetData() then
                    table.insert(buffs, buffData)
                end
            end
            statParameters.Buffs = buffs
        end

        return UnitUtils:GetCalculatedStat("Damage", targetUnit:GetBaseStat("Damage"), statParameters) or 0
    end

    local function setBuff(
        taskName: string,
        buff,
        targetUnit: UnitClass.Class,
        statName: string,
        value: number,
        enabled: boolean
    )
        if cleaningUp then
            return buff
        end

        if enabled then
            if buff and next(buff) then
                if buff:GetValue() ~= value then
                    buff:SetValue(value)
                end
                return buff
            end

            local newBuff = unit:ApplyBuff(targetUnit, {
                Stat = statName,
                Type = "Multiply",
                Value = value,
                SourceText = "$" .. script.Name
            })
            buffMaid[taskName] = newBuff
            return newBuff
        end

        if buff and next(buff) then
            buffMaid[taskName] = nil
        end
        return nil
    end

    local function updateBuffs()
        if cleaningUp then
            return
        end
        if updating then
            return
        end
        if not selectedUnit or not next(selectedUnit) or selectedUnit.IsDestroying then
            return
        end
        if not unit or not next(unit) or unit.IsDestroying then
            return
        end

        local selectedDamage = getDamageWithoutBuff(selectedUnit, selectedDamageBuff)
        local skullKnightDamage = getDamageWithoutBuff(unit, damageBuff)
        local selectedIsSpecial = isSpecialSelected(selectedUnit:GetUnitName())

        local shouldBuffSkullKnight = selectedDamage < skullKnightDamage
        local shouldBuffSelectedStats = selectedIsSpecial or selectedDamage > skullKnightDamage

        updating = true
        damageBuff = setBuff("Damage", damageBuff, unit, "Damage", damageIncrease, shouldBuffSkullKnight)
        selectedDamageBuff =
            setBuff("SelectedDamage", selectedDamageBuff, selectedUnit, "Damage", damageIncrease, selectedIsSpecial)
        rangeBuff = setBuff("Range", rangeBuff, selectedUnit, "Range", rangeIncrease, shouldBuffSelectedStats)
        hitboxSizeBuff = setBuff(
            "HitboxSize",
            hitboxSizeBuff,
            selectedUnit,
            "HitboxSize",
            hitboxSizeIncrease,
            shouldBuffSelectedStats
        )
        updating = false
    end

    local function clearBuffs()
        damageBuff = setBuff("Damage", damageBuff, unit, "Damage", damageIncrease, false)
        selectedDamageBuff =
            setBuff("SelectedDamage", selectedDamageBuff, selectedUnit, "Damage", damageIncrease, false)
        rangeBuff = setBuff("Range", rangeBuff, selectedUnit, "Range", rangeIncrease, false)
        hitboxSizeBuff = setBuff("HitboxSize", hitboxSizeBuff, selectedUnit, "HitboxSize", hitboxSizeIncrease, false)
    end

    local selectedMaid = Maid.new()
    maid:Add(selectedMaid)

    local function bindSelected(newSelected: UnitClass.Class)
        selectedMaid:DoCleaning()
        selectedUnit = newSelected

        selectedMaid:Add(newSelected.StatsChanged:Connect(updateBuffs))
        selectedMaid:Add(newSelected.Destroying:Connect(clearBuffs))
        updateBuffs()
    end

    bindSelected(selectedUnit)

    maid:Add(unit.StatsChanged:Connect(updateBuffs))
    -- SkullKnightPassive1 moves this unit onto the replacement when the selected unit is
    -- replaced
    maid:Add((unit:GetSignal("SkullKnightSelectedChanged") :: UnitClass.Signal<UnitClass.Class>):Connect(function(
        newSelected: UnitClass.Class
    )
        clearBuffs()
        bindSelected(newSelected)
    end))
end
