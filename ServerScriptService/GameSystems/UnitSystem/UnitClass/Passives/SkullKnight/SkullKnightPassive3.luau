local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} upgrades on the $SkullKnightSelected unit will:

- Upgrade this unit for free

Every upgrade on this unit:

- Reduce the cost of all $SkullKnight's upgrades by {2}%
]]

local sharedStates = {}

local function getSourceUnit(sharedState): UnitClass.Class?
    for skullKnight in sharedState.Units do
        if skullKnight and next(skullKnight) and not skullKnight.IsDestroying then
            return skullKnight
        end
    end
    return nil
end

local function getTotalCostReduction(sharedState): number
    local costReduction = 0

    for skullKnight, costReductionPerUpgrade in sharedState.CostReductions do
        if not sharedState.Units[skullKnight] then
            continue
        end
        if not skullKnight or not next(skullKnight) or skullKnight.IsDestroying then
            continue
        end

        costReduction += skullKnight:GetUpgrade() * costReductionPerUpgrade
    end
    return -math.min(costReduction, 1)
end

local function updateCostBuffs(sharedState)
    local sourceUnit = getSourceUnit(sharedState)
    local costReduction = getTotalCostReduction(sharedState)

    for targetUnit, buff in sharedState.Buffs do
        if
            not sharedState.Units[targetUnit]
            or not targetUnit
            or not next(targetUnit)
            or targetUnit.IsDestroying
            or costReduction == 0
        then
            if buff and next(buff) then
                buff:Destroy()
            end
            sharedState.Buffs[targetUnit] = nil
        end
    end

    if not sourceUnit or costReduction == 0 then
        return
    end

    for targetUnit in sharedState.Units do
        if not targetUnit or not next(targetUnit) or targetUnit.IsDestroying then
            continue
        end

        local buff = sharedState.Buffs[targetUnit]
        if buff and next(buff) then
            if buff:GetValue() ~= costReduction then
                buff:SetValue(costReduction)
            end
            continue
        end

        local newBuff = sourceUnit:ApplyBuff(targetUnit, {
            Stat = "Cost",
            Type = "Multiply",
            Value = costReduction,
            SourceText = "$" .. script.Name
        })
        sharedState.Buffs[targetUnit] = newBuff

        if newBuff and next(newBuff) then
            newBuff.Maid:Add(function()
                if sharedState.Buffs[targetUnit] == newBuff then
                    sharedState.Buffs[targetUnit] = nil
                end
            end)
        end
    end
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local selectedUpgradeRequirement = math.max(parameters[1] or 1, 1)
    local costReductionPerUpgrade = parameters[2] and parameters[2] / 100 or 0.1

    local selectedUnit = (unit :: any).SkullKnightSelected :: UnitClass.Class?
    if not selectedUnit then
        return
    end

    local gamePlayer = unit.GamePlayerClass
    local gameClass = unit.GameClass
    local unitAny = unit :: any
    local selectedUpgradeCount = unitAny.SkullKnightPassive3UpgradeCount
    if selectedUpgradeCount == nil then
        selectedUpgradeCount = selectedUnit:GetUpgrade()
    end
    local lastSelectedUpgrade = selectedUnit:GetUpgrade()
    local sharedState = sharedStates[gamePlayer]

    if not sharedState then
        sharedState = {
            Units = {},
            Buffs = {},
            CostReductions = {}
        }
        sharedStates[gamePlayer] = sharedState
    end

    sharedState.Units[unit] = true
    sharedState.CostReductions[unit] = costReductionPerUpgrade

    local function tryFreeUpgrade()
        while selectedUpgradeCount >= selectedUpgradeRequirement and unit:HasUpgrade(unit:GetUpgrade() + 1) do
            local upgradeCap = gameClass.GameModifiers:GetUpgradeCap({
                Player = gamePlayer.Player,
                Unit = unit
            })
            if upgradeCap and gamePlayer:GetTotalUpgradeCount() >= upgradeCap then
                break
            end

            selectedUpgradeCount -= selectedUpgradeRequirement
            unitAny.SkullKnightPassive3UpgradeCount = selectedUpgradeCount
            unit:UpgradeTo(unit:GetUpgrade() + 1)
        end
    end

    updateCostBuffs(sharedState)

    local selectedMaid = Maid.new()
    maid:Add(selectedMaid)

    local function bindSelected(newSelected: UnitClass.Class)
        selectedMaid:DoCleaning()
        selectedUnit = newSelected
        lastSelectedUpgrade = newSelected:GetUpgrade()

        selectedMaid:Add(newSelected.Upgraded:Connect(function(newUpgrade)
            local upgradeIncrease = math.max((newUpgrade or newSelected:GetUpgrade()) - lastSelectedUpgrade, 0)
            lastSelectedUpgrade += upgradeIncrease
            selectedUpgradeCount += upgradeIncrease
            unitAny.SkullKnightPassive3UpgradeCount = selectedUpgradeCount

            tryFreeUpgrade()
        end))

        selectedMaid:Add(newSelected.Destroying:Connect(function()
            selectedUpgradeCount = 0
            unitAny.SkullKnightPassive3UpgradeCount = selectedUpgradeCount
        end))
    end

    bindSelected(selectedUnit)

    maid:Add(unit.Upgraded:Connect(function()
        updateCostBuffs(sharedState)
    end))
    tryFreeUpgrade()
    -- SkullKnightPassive1 moves this unit onto the replacement when the selected unit is
    -- replaced
    maid:Add((unit:GetSignal("SkullKnightSelectedChanged") :: UnitClass.Signal<UnitClass.Class>):Connect(bindSelected))
    maid:Add(function()
        sharedState.Units[unit] = nil
        sharedState.CostReductions[unit] = nil

        for _, activeBuff in sharedState.Buffs do
            if activeBuff and next(activeBuff) then
                activeBuff:Destroy()
            end
        end
        table.clear(sharedState.Buffs)

        if next(sharedState.Units) then
            updateCostBuffs(sharedState)
            return
        end

        table.clear(sharedState.CostReductions)
        sharedStates[gamePlayer] = nil
    end)
end
