local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local Types = require(Shared:WaitForChild("Types"))
local TableUtils = require(Shared.Utils:WaitForChild("Table"))

export type BuffType = "Multiply" | "Add"
export type BuffData = {
    Stat: string,
    Value: number,
    MaxValue: number,
    Type: BuffType,
    Duration: number,
    StackId: string?,
    DisplayOnly: boolean? -- shown, but left out of stat calculations
}
export type Parameters = {
    Level: number?,
    Trait: Types.TraitID?,
    Equipment: { string },
    TotalEquipmentMultipliers: { [string]: number }?,
    StatPotential: Types.StatPotentialData?,
    Buffs: { BuffData },
    IncludeDisplayOnly: boolean?, -- also calculate display-only buffs, for stats that are only shown
    GameModifiers: { [string]: any }?,

    Decimals: number?
}

const MULTIPLICATIVE_STATS = { "Damage", "Range", "SPA", "Cost" }

local StatUtils = {}

function StatUtils:GetStatParametersFromUnitData(unitData: Types.UnitData): Parameters
    return {
        Level = unitData.Level,
        Trait = unitData.Trait,
        Ascension = unitData.Ascension,
        StatPotential = unitData.StatPotential,
        Equipment = nil,
        Buffs = nil,
        GameModifiers = nil
    }
end

function StatUtils:GetStat(
    statName: string,
    calculatedStats: Types.UpgradeStats?,
    baseStats: Types.UpgradeStats?
): number
    return calculatedStats and calculatedStats[statName] or baseStats and baseStats[statName]
end

function StatUtils:GetTotalEquipmentMultiplier(statName: string, unitEquipment: {}): number
    local output = 0
    for _, equipmentData in unitEquipment do
        local multiplier = Information.Equipment:GetCalculatedStat(equipmentData, statName) or 0
        output += multiplier / 100
    end
    return output
end

function StatUtils:GetTotalEquipmentMultipliers(unitEquipment: {}): number
    local output = {}
    for _, equipmentData in unitEquipment do
        local equipmentStats = Information.Equipment:GetCalculatedStats(equipmentData)

        for _, statInfo in equipmentStats do
            local statName, multiplier = statInfo.Stat, statInfo.Value
            local currentValue = output[statName] or 0
            output[statName] = currentValue + (multiplier / 100)
        end
    end
    return output
end

function StatUtils:GetEquipmentStatTypes(unitEquipment: {}): { [string]: true }
    local output = {}

    for _, equipmentData in unitEquipment do
        local statTypes = Information.Equipment:GetStatTypes(equipmentData) or {}
        for stat in statTypes do
            output[stat] = true
        end
    end
    return output
end

local function getUnstackedBuffs(buffs: { BuffData }): { BuffData }
    local unstackableBuffs = {}
    local output = {}

    for _, buffData in buffs do
        local stackId = buffData.StackId
        if not stackId then
            table.insert(output, buffData)
            continue
        end

        local currentBuff = unstackableBuffs[stackId]
        if currentBuff and currentBuff.Stat == buffData.Stat and currentBuff.Type == buffData.Type then
            local isReverse = buffData.Type == "Add" and buffData.Stat == "SPA"
            local currentValue = currentBuff.Value or 0
            local newValue = buffData.Value or 0
            local currentWins = if isReverse then currentValue < newValue else currentValue > newValue
            if currentWins then
                continue
            end
        end
        unstackableBuffs[stackId] = buffData
    end

    for _, buffData in unstackableBuffs do
        table.insert(output, buffData)
    end
    return output
end

function StatUtils:GetTotalBuffMultiplier(statName: string, buffs: { BuffData }): number
    local output = 1
    local buffs = getUnstackedBuffs(buffs)

    for _, buffData in buffs do
        local buffedStat = buffData.Stat
        if buffedStat ~= statName then
            continue
        end

        local buffType = buffData.Type
        local buffValue = buffData.Value
        local buffMaxValue = buffData.MaxValue or math.huge

        if buffType == "Multiply" then
            output = math.min(output + buffValue, 1 + buffMaxValue)
        end
    end
    return output
end

function StatUtils:GetTotalBuffAddition(statName: string, buffs: { BuffData }): number
    local output = 0
    local buffs = getUnstackedBuffs(buffs)

    for _, buffData in buffs do
        local buffedStat = buffData.Stat
        if buffedStat ~= statName then
            continue
        end

        local buffType = buffData.Type
        local buffValue = buffData.Value

        if buffType == "Add" then
            output += buffValue
        end
    end

    return output
end

function StatUtils:GetTotalBuffMultipliers(buffs: { BuffData }): { [string]: number }
    local output = {}

    for _, buffData in buffs do
        local buffedStat = buffData.Stat
        if not output[buffedStat] then
            output[buffedStat] = StatUtils:GetTotalBuffMultiplier(buffedStat, buffs)
        end
    end
    return output
end

function StatUtils:GetTotalBuffAdditions(buffs: { BuffData }): { [string]: number }
    local output = {}

    for _, buffData in buffs do
        local buffedStat = buffData.Stat
        if not output[buffedStat] then
            output[buffedStat] = StatUtils:GetTotalBuffAddition(buffedStat, buffs)
        end
    end
    return output
end

-- Damage multipliers are multiplicative
local function addStatMultiplier(statName: string, totalMultiplier: number, toAdd: number): number
    -- if statName == "Damage" then
    if table.find(MULTIPLICATIVE_STATS, statName) then
        totalMultiplier *= (1 + toAdd)
    else
        totalMultiplier += toAdd
    end
    return totalMultiplier
end

-- :PeaceEmoji:
local function getTraitExtendedMultiplier(traitName: string, statName: string, receivedBuffs: {})
    local total = 0
    local receivedBuffs = getUnstackedBuffs(receivedBuffs or {})

    for _, buffData in receivedBuffs do
        if buffData.Stat ~= traitName then
            continue
        end
        if statName == "Damage" then
            local buff = buffData.Value or 0
            total += buff
        end
    end

    return total
end

-- Display-only buffs are shown (e.g. GetTotalBuffMultipliers for stat labels) but only
-- calculated with IncludeDisplayOnly, for stats that are only shown
local function getCalculatedBuffs(buffs: { BuffData }?, includeDisplayOnly: boolean?): { BuffData }?
    if not buffs or includeDisplayOnly then
        return buffs
    end

    for _, buffData in buffs do
        if not buffData.DisplayOnly then
            continue
        end

        local output = {}
        for _, otherData in buffs do
            if not otherData.DisplayOnly then
                table.insert(output, otherData)
            end
        end
        return output
    end
    return buffs
end

function StatUtils:GetStatMultiplier(statName: string, params: Parameters?)
    local params = params or {} :: Parameters
    local totalMultiplier = 1

    -- Buffs
    local receivedBuffs = getCalculatedBuffs(params.Buffs, params.IncludeDisplayOnly)
    if receivedBuffs then
        local buffMultiplier = StatUtils:GetTotalBuffMultiplier(statName, receivedBuffs)
        totalMultiplier = addStatMultiplier(statName, totalMultiplier, buffMultiplier - 1)
    end

    -- Trait
    local trait = params.Trait
    local traitInfo = Information.Traits:GetTraitInfo(trait)
    if traitInfo then
        local buffMultiplier = getTraitExtendedMultiplier(trait, statName, receivedBuffs)
        local multiplier = traitInfo[statName] or 0
        local total = multiplier + buffMultiplier
        totalMultiplier = addStatMultiplier(statName, totalMultiplier, total)
    end

    -- Ascension
    local ascension = params.Ascension
    local ascensionStats = Information.Ascensions:GetAscensionStats(ascension)
    if ascensionStats then
        local multiplier = ascensionStats[statName] or 0
        totalMultiplier = addStatMultiplier(statName, totalMultiplier, multiplier)
    end

    -- Stat Potential
    local potentialData = params.StatPotential or {}
    local statPotential = potentialData and potentialData[statName]
    local potential = statPotential and statPotential.Potential
    local range = statPotential and statPotential.Range
    if potential and range then
        local potentialValue = Information.StatPotential:GetStatValue(statName, potential, range)
        local multiplier = potentialValue / 100
        totalMultiplier = addStatMultiplier(statName, totalMultiplier, multiplier)
    end

    -- Equipment
    local unitEquipment = params.Equipment
    local equipmentMultipliers = params.TotalEquipmentMultipliers

    if unitEquipment and not equipmentMultipliers then
        equipmentMultipliers = Information.Equipment:GetCalculatedStats(unitEquipment)
        params.TotalEquipmentMultipliers = equipmentMultipliers
    end

    local equipmentMultiplier = equipmentMultipliers[statName]
    if equipmentMultiplier then
        totalMultiplier = addStatMultiplier(statName, totalMultiplier, equipmentMultiplier)
    end

    -- Level
    local level = params.Level or 1
    if statName == "Damage" then
        local newFormula = Information.UnitLevelInfo:GetLevelDamageMulti(level)
        totalMultiplier = addStatMultiplier(statName, totalMultiplier, newFormula - 1)
    end

    -- Game Modifiers
    local gameModifiers = params.GameModifiers
    if gameModifiers then
        local multiplier = 1

        for gameModifier, value in gameModifiers do
            local modifierInfo = Information.GameModifiers.List[gameModifier] or {}
            local modifiedStat = modifierInfo.Stat

            if modifiedStat == statName then
                multiplier += value / 100
            end
        end
        totalMultiplier *= math.max(multiplier, 0)
    end

    return totalMultiplier
end

function StatUtils:IsCrit(critChance: number?, attackParams: {}?)
    local critChance = critChance or 0
    local attackParams = attackParams or {}

    if attackParams.AttackType == "Nuke" then
        return false
    end

    if attackParams.AttackType == "StatusEffect" then
        return false
    end

    return math.random(1, 100) <= critChance
end

function StatUtils:CanDamageShield(damageInfo: {}): boolean
    local damageInfo = damageInfo or {}
    local attackType = damageInfo.AttackType or "Default"

    if attackType == "Zone" or attackType == "Extra" then
        return false
    end

    return true
end

function StatUtils:GetCritDamage(unitStats: {}, forcedDamage: number?)
    local damage = forcedDamage or unitStats.Damage or 0
    local critDamage = unitStats.CritDamage or 0
    return damage * (1 + (critDamage / 100))
end

function StatUtils:GetStatAddition(statName: string, params: Parameters?)
    local output = 0

    -- Buffs
    local receivedBuffs = getCalculatedBuffs(params.Buffs, params.IncludeDisplayOnly)
    if receivedBuffs then
        local buffAdditive = StatUtils:GetTotalBuffAddition(statName, receivedBuffs)
        output += buffAdditive
    end

    return output
end

function StatUtils:GetCalculatedStat(statName: string, baseValue: number?, params: Parameters?)
    local params: Parameters = params or {}
    local unitEquipment = params.Equipment or {}
    local baseValue = baseValue or 0

    if not params.TotalEquipmentMultipliers then
        params.TotalEquipmentMultipliers = {}
    end
    if not params.TotalEquipmentMultipliers[statName] then
        params.TotalEquipmentMultipliers[statName] = StatUtils:GetTotalEquipmentMultiplier(statName, unitEquipment)
    end

    local multiplier = StatUtils:GetStatMultiplier(statName, params)
    local addition = StatUtils:GetStatAddition(statName, params)
    local decimals = params.Decimals or 1
    local pow = math.pow(10, decimals)

    if Information.PercentageStats[statName] then
        local value = math.round(100 * multiplier * pow) / pow - 100
        value += addition
        return baseValue + math.max(0, value)
    else
        local value = math.round(baseValue * multiplier * pow) / pow
        value += addition
        return math.max(0, value)
    end
end

function StatUtils:GetCalculatedStats(baseStats: Types.UpgradeStats, params: Parameters?)
    local params: Parameters = params or {}
    local unitEquipment = params.Equipment or {}
    local statsToCalculate = {}

    for statName, baseValue in baseStats do
        statsToCalculate[statName] = baseValue
    end
    if not params.TotalEquipmentMultipliers then
        params.TotalEquipmentMultipliers = StatUtils:GetTotalEquipmentMultipliers(unitEquipment)
    end
    for statName in params.TotalEquipmentMultipliers do
        statsToCalculate[statName] = statsToCalculate[statName] or 0
    end

    -- making sure the stats will be at least 0
    for _, buffData in (params.Buffs or {}) do
        if typeof(buffData.Stat) ~= "string" then
            continue
        end
        statsToCalculate[buffData.Stat] = statsToCalculate[buffData.Stat] or 0
    end

    local output = {}
    for statName, baseValue in statsToCalculate do
        if typeof(baseValue) == "number" then
            local multiplier = StatUtils:GetStatMultiplier(statName, params)
            local addition = StatUtils:GetStatAddition(statName, params)

            if Information.PercentageStats[statName] then
                local value = math.round(100 * multiplier * 10) / 10 - 100
                output[statName] = baseValue + math.max(0, value)
                output[statName] += addition
            else
                local value = math.round(baseValue * multiplier * 10) / 10
                value += addition
                output[statName] = math.max(0, value)
            end
        elseif typeof(baseValue) == "string" then
            output[statName] = baseValue
        end
    end
    return output
end

function StatUtils:GetPower(baseStats: Types.UpgradeStats, params: Parameters?)
    local calculatedStats = StatUtils:GetCalculatedStats(baseStats, params)
    local damage = StatUtils:GetStat("Damage", calculatedStats) or 0
    local spa = StatUtils:GetStat("SPA", calculatedStats) or 0
    return math.round(damage / math.max(spa, 0.01))
end

-- Applies asset-specific chance/amount buffs to the passed reward entries
function StatUtils:GetBuffedRewardEntries(rewards: Types.RewardEntry, buffs: { BuffData }): Types.RewardEntry
    local output = TableUtils.Copy(rewards, true)

    local globalChanceBuff = StatUtils:GetCalculatedStat(`StageDropChance`, 1, { Buffs = buffs, Decimals = 5 }) - 1
    -- warn("StageDropChance", globalChanceBuff)

    for index, rewardEntry in rewards do
        local asset = rewardEntry.Asset
        local chance = rewardEntry.Chance
        local maxChance = rewardEntry.MaxChance

        local modifiedEntry = table.clone(rewardEntry)
        modifiedEntry.Buffed = true

        if chance or maxChance then
            local assetChanceBuff = StatUtils:GetCalculatedStat(`Asset_{asset}Chance`, 1, {
                Buffs = buffs,
                Decimals = 5
            }) - 1
            local totalChanceBuff = assetChanceBuff + globalChanceBuff

            if totalChanceBuff ~= 0 then
                local chanceMultiplier = 1 + totalChanceBuff
                local buffedChance = chance and math.min(chance * chanceMultiplier, 100)
                local buffedMaxChance = maxChance and math.min(maxChance * chanceMultiplier, 100)
                -- warn(`Asset_{asset}Chance`, assetChanceBuff)

                if buffedChance ~= chance then
                    modifiedEntry.Chance = buffedChance
                    output[index] = modifiedEntry
                end
                if buffedMaxChance ~= maxChance then
                    modifiedEntry.MaxChance = buffedMaxChance
                    output[index] = modifiedEntry
                end
                -- warn(`Before: `, chance, maxChance) warn(`After: `,
                -- modifiedEntry.Chance, modifiedEntry.MaxChance)
            end
        end

        local amountEntry = rewardEntry.Amount or 1
        if type(amountEntry) ~= "table" then
            amountEntry = { amountEntry, amountEntry }
        end

        local modifiedAmountEntry = table.clone(amountEntry)
        for amountIndex, amount in modifiedAmountEntry do
            local buffedAmount =
                StatUtils:GetCalculatedStat(`Asset_{asset}Amount`, amount, { Buffs = buffs, Decimals = 5 })
            if buffedAmount ~= amount then
                modifiedAmountEntry[amountIndex] = buffedAmount
                modifiedEntry.Amount = modifiedAmountEntry
                output[index] = modifiedEntry

                if modifiedAmountEntry[1] == modifiedAmountEntry[2] then
                    modifiedEntry.Amount = modifiedAmountEntry[1]
                end
            end
        end
    end
    return output
end

return StatUtils
