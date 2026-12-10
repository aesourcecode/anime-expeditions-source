local UnitLevel = {}

UnitLevel.MaxLevel = 50
UnitLevel.LevelInfo = {}

function UnitLevel:GetLevel(totalExp: number): number
    for level, levelInfo in UnitLevel.LevelInfo do
        if level > UnitLevel.MaxLevel then
            break
        end
        if levelInfo.TotalEXP > totalExp then
            return math.clamp(level - 1, 1, UnitLevel.MaxLevel)
        end
    end
    return UnitLevel.MaxLevel
end

function UnitLevel:ClampLevel(level: number?): number
    local level = level or 1
    return math.clamp(level, 1, UnitLevel.MaxLevel)
end

function UnitLevel:ClampEXP(totalExp: number): number
    local maxPossibleExp = UnitLevel:GetMaxPossibleEXP()
    return math.round(math.clamp(totalExp, 0, maxPossibleExp))
end

function UnitLevel:GetTotalLevelEXP(level: number?): number
    local level = UnitLevel:ClampLevel(level)
    return UnitLevel.LevelInfo[level] and math.round(UnitLevel.LevelInfo[level].TotalEXP) or 0
end

function UnitLevel:GetMaxPossibleEXP(): number
    return UnitLevel:GetTotalLevelEXP(UnitLevel.MaxLevel)
end

function UnitLevel:GetLevelEXP(level: number?): number
    local level = UnitLevel:ClampLevel(level)
    return UnitLevel.LevelInfo[level] and math.round(UnitLevel.LevelInfo[level].EXP) or 0
end

function UnitLevel:GetLevelDamageMulti(level: number?): number
    local level = UnitLevel:ClampLevel(level)
    local multiplier = UnitLevel.LevelInfo[level] and UnitLevel.LevelInfo[level].DamageMulti or 0
    return math.round(multiplier * 1000) / 1000
end

return UnitLevel
