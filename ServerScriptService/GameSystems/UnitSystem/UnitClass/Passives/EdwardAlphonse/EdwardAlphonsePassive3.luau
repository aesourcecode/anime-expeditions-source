local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
If the majority of your team have a damaging $DoT:

- Those units can apply {1} more stacks of their $DoT to the enemy

If the majority of your team have no damaging $DoT:

- This unit's $AlchemyMark capacity is increased by {2}
- Attacks from $EdwardPassive1 apply an extra $AlchemyMark

If there is no majority:

- $Deconstruct's $Magical damage bonus is increased by {3}%
- $Reconstruct's $Slow is increased by {4}%

Excludes all farms
]]

local function isDamageDot(effectName: string, effectParams: {})
    local effectInfo = Information.StatusEffects.Effects[effectName]
    if not effectInfo then
        return false
    end

    local scaling = effectParams.Scaling or effectInfo.Scaling or 0
    local ticks = effectParams.Ticks or effectInfo.Ticks or 0
    return scaling > 0 and ticks > 0
end

local function hasDamagingDot(unitInfo): boolean
    for _, upgradeInfo in unitInfo.UpgradeInfo or {} do
        local statusEffects = upgradeInfo.StatusEffects
        if not statusEffects then
            continue
        end

        for effectName, effectParams in statusEffects do
            if isDamageDot(effectName, effectParams or {}) then
                return true
            end
        end
    end
    return false
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local extraDotStacks = math.max(math.floor(parameters[1] or 1), 0)
    local alchemyMarkCapacityIncrease = parameters[2] or 1
    local deconstructIncrease = parameters[3] and parameters[3] / 100 or 0.1
    local reconstructSlowIncrease = parameters[4] and parameters[4] / 100 or 0.1
    local gameClass = unit.GameClass
    local gamePlayer = unit.GamePlayerClass
    local trackedUnits = {}

    if not gameClass or not gamePlayer then
        return
    end

    local function getTeamCounts()
        local dotCount = 0
        local noDotCount = 0
        local dotUnits = {}

        for _, unitName in gamePlayer:GetEquippedUnits() do
            local unitInfo = Information:GetAsset(unitName)
            if not unitInfo then
                continue
            end
            if UnitUtils:IsUnitNameFarm(unitName) then
                continue
            end

            if hasDamagingDot(unitInfo) then
                dotCount += 1
                dotUnits[unitName] = true
            else
                noDotCount += 1
            end
        end

        return dotCount, noDotCount, dotUnits
    end

    local dotCount, noDotCount, dotUnits = getTeamCounts()

    local function trackDotUnit(targetUnit: UnitClass.Class)
        if trackedUnits[targetUnit] then
            return
        end
        if not targetUnit or not next(targetUnit) then
            return
        end
        if targetUnit.GamePlayerClass ~= gamePlayer then
            return
        end
        if not dotUnits[targetUnit:GetUnitName()] then
            return
        end

        local targetMaid = Maid.new()
        trackedUnits[targetUnit] = targetMaid
        maid:Add(targetMaid)

        targetMaid:Add(targetUnit.Destroying:Once(function()
            trackedUnits[targetUnit] = nil
            targetMaid:Destroy()
        end))

        targetMaid:Add(targetUnit:BeforeStatusEffectApplied(function(effectParams, enemy)
            if not enemy or not enemy.Alive then
                return
            end
            if not isDamageDot(effectParams.EffectName, effectParams) then
                return
            end
            if effectParams.IgnoreCooldown or effectParams.CooldownId then
                return
            end
            if enemy:GetStatusEffectCount(effectParams.EffectName) <= 0 then
                return
            end

            local cooldownId = effectParams.EffectName .. tostring(effectParams.Source)
            if not enemy:HasCooldown(cooldownId) then
                return
            end

            for stackIndex = 1, extraDotStacks do
                local extraCooldownId = cooldownId .. "EdwardExtraStack" .. stackIndex
                if not enemy:HasCooldown(extraCooldownId) then
                    effectParams.CooldownId = extraCooldownId
                    break
                end
            end
        end))
    end

    if dotCount > noDotCount then
        for _, targetUnit in gameClass:GetGamePlayerUnits() do
            trackDotUnit(targetUnit)
        end

        maid:Add(gameClass.UnitAdded:Connect(trackDotUnit))
    elseif noDotCount > dotCount then
        unit.EdwardAlchemyMarkCapacityBonus = alchemyMarkCapacityIncrease
        unit.EdwardAlchemyExtraMark = 1
    else
        unit.EdwardDeconstructBonus = deconstructIncrease
        unit.EdwardReconstructSlowBonus = reconstructSlowIncrease
    end

    maid:Add(function()
        if unit and next(unit) then
            unit.EdwardAlchemyMarkCapacityBonus = nil
            unit.EdwardAlchemyExtraMark = nil
            unit.EdwardDeconstructBonus = nil
            unit.EdwardReconstructSlowBonus = nil
        end

        table.clear(trackedUnits)
    end)
end
