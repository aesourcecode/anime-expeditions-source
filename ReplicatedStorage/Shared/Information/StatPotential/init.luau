local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local LootPlan = require(Shared:WaitForChild("LootPlan"))
local StatPotentialGrades = require(script.Stats)
local _NewRandom = Random.new()

type StatPotentialStat = StatPotentialGrades.StatType
type StatPotentialGrade = StatPotentialGrades.PotentialGrade

local StatPotential = {}
StatPotential.Stats = StatPotentialGrades
StatPotential.RerollItem = "StatReroll"
StatPotential.ItemsPerRoll = 1
StatPotential.LockItem = "StatLock"
StatPotential.TransferAnyRarity = "Mythic"
StatPotential.MinimumTransferRarity = "Legendary"
StatPotential.RerollDebounce = 1 / 30

StatPotential.MaxEvolveGrade = "SSS"
StatPotential.MinEvolveGrade = "F"
StatPotential.WorthinessPerRoll = 5_000
StatPotential.MaxWorthiness = StatPotential.WorthinessPerRoll * 4
StatPotential.WorthinessMinStats = {
    [100] = "A",
    [90] = "A-",
    [80] = "B+",
    [70] = "B",
    [60] = "B-",
    [50] = "C+",
    [40] = "C",
    [30] = "C-",
    [20] = "C-",
    [10] = "F",
    [0] = "F"
}

local function lerp(a: number, b: number, alpha: number): number
    return a + (b - a) * alpha
end

local function roll(minStat: number?, maxStat: number?): string
    local potentialPlan = LootPlan.newSingle()
    for statName, info in StatPotential.Stats.Damage do
        if minStat and info.Order > minStat then
            continue
        end
        if maxStat and info.Order < maxStat then
            continue
        end
        potentialPlan:AddLoot(statName, info.Chance)
    end

    return potentialPlan:GetRandomLoot()
end

local function getRandomRange(): number
    return math.random(1, 100) / 100
end

function StatPotential:GetStatTypeInfo(statName: StatPotentialStat): typeof(StatPotentialGrades.Damage)
    return StatPotential.Stats[statName] or {}
end

function StatPotential:GetGradeInfo(
    statName: StatPotentialStat,
    grade: StatPotentialGrade
): typeof(StatPotentialGrades.Damage.S)
    local statTypeInfo = StatPotential:GetStatTypeInfo(statName)
    return statTypeInfo[grade] or {}
end

function StatPotential:GetGradeOrder(grade: StatPotentialGrade): number
    local gradeInfo = StatPotential:GetGradeInfo("Damage", grade)
    return gradeInfo.Order or 1
end

-- Return's 0-1 based off grade order
function StatPotential:GetGradeQuality(grade: StatPotentialGrade): number
    local order = self:GetGradeOrder(grade)
    local bestOrder = self:GetGradeOrder(self.MaxEvolveGrade)
    local worseOrder = self:GetGradeOrder(self.MinEvolveGrade)
    return 1 - ((order - bestOrder) / (worseOrder - bestOrder))
end

-- Return's 0-1 average based off all stat potential grades
function StatPotential:GetAverageQuality(statPotential: {}): number
    local total = 0
    local count = 0
    for _, potentialData in statPotential do
        total += self:GetGradeQuality(potentialData.Potential)
        count += 1
    end
    return count > 0 and total / count or 0
end

function StatPotential:GetWorthinessMinStat(worthiness: number): number
    local progress = math.clamp(worthiness / StatPotential.WorthinessPerRoll, 0, 1) * 100
    local maxStat, maxValue = nil, -1

    for requiredValue, stat in StatPotential.WorthinessMinStats do
        if requiredValue > maxValue and progress >= requiredValue then
            maxStat = stat
            maxValue = requiredValue
        end
    end
    return StatPotential:GetGradeOrder(maxStat)
end

function StatPotential:GetStatValue(statName: string, potential: string, range: number): number
    local gradeInfo = StatPotential:GetGradeInfo(statName, potential)
    assert(gradeInfo, `Stat info not found for stat: {potential}`)

    local value = math.lerp(gradeInfo.Multiplier[1], gradeInfo.Multiplier[2], range)
    return math.round(value * 10) / 10
end

function StatPotential:RollStatPotential(minStat: number?, maxStat: number?): { Potential: string, Range: number }
    return {
        Potential = roll(minStat, maxStat),
        Range = getRandomRange()
    }
end

function StatPotential:GetTransferCost(sacrificeUnitData: {}, keepUnitData: {}, transferStats: { [string]: true })
    local transferCount = 0
    for _ in transferStats do
        transferCount += 1
    end
    -- TODO maybe increase transfer cost based on rarity?
    return transferCount * 10000
end

function StatPotential:RollAllPotentials(minStat: number?, maxStat: number?): {}
    return {
        Damage = StatPotential:RollStatPotential(minStat, maxStat),
        Range = StatPotential:RollStatPotential(minStat, maxStat),
        SPA = StatPotential:RollStatPotential(minStat, maxStat)
    }
end

function StatPotential:GetOrderedGrades(): { string }
    local output = {}

    for grade, gradeInfo in StatPotentialGrades.Damage do
        table.insert(output, grade)
    end
    table.sort(output, function(a, b)
        local infoA, infoB = StatPotentialGrades.Damage[a], StatPotentialGrades.Damage[b]
        local orderA = infoA.Order or 100
        local orderB = infoB.Order or 100

        if orderA ~= orderB then
            return orderA < orderB
        end
        return a < b
    end)
    return output
end

function StatPotential:GetPotentialFromValue(stat: string, value: number)
    for potentialGrade, info in StatPotentialGrades[stat] do
        local low, high = info.Multiplier[1], info.Multiplier[2]
        local min = math.min(info.Multiplier[1], info.Multiplier[2])
        local max = math.max(info.Multiplier[1], info.Multiplier[2])
        if value < min then
            continue
        end
        if value > max then
            continue
        end

        local range = math.abs(max - min)
        local rolledValue

        if range > 0 then
            rolledValue = math.abs(value - low) / range
        else
            rolledValue = low
        end

        return {
            Potential = potentialGrade,
            Range = rolledValue
        }
    end
end

function StatPotential:IsTransferAllowed(orderedRarities: { string }, sacrificeRarity: string, keepRarity: string)
    local transferAnyRarity = StatPotential.TransferAnyRarity
    local minimumTransferRarity = StatPotential.MinimumTransferRarity

    local minimumIndex = table.find(orderedRarities, minimumTransferRarity)
    local maximumIndex = #orderedRarities

    local keepIndex = table.find(orderedRarities, keepRarity) or minimumIndex
    local sacrificeIndex = table.find(orderedRarities, sacrificeRarity) or maximumIndex
    if sacrificeIndex < minimumIndex or keepIndex < minimumIndex then
        return
    end

    local anyIndex = table.find(orderedRarities, transferAnyRarity)
    if sacrificeIndex < anyIndex then
        return sacrificeIndex >= keepIndex
    end
    return true
end

StatPotential.OrderedGrades = StatPotential:GetOrderedGrades()

return StatPotential
