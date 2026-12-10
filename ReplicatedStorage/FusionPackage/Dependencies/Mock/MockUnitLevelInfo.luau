local UnitLevel = {}

UnitLevel.MaxLevel = 30
UnitLevel.LevelInfo = {}

for i = 1, 30 do
    local lastInfo = UnitLevel.LevelInfo[i - 1] or {}
    local totalExp = lastInfo.TotalEXP or 0

    UnitLevel.LevelInfo[i] = {
        EXP = (i - 1) * 10,
        TotalEXP = totalExp + (i - 1) * 10
    }
end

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
    local level = level or 0
    return math.clamp(level, 0, self.MaxLevel)
end

function UnitLevel:ClampEXP(totalExp: number): number
    local maxPossibleExp = self.LevelInfo[self.MaxLevel].TotalEXP
    return math.round(math.clamp(totalExp, 0, maxPossibleExp))
end

function UnitLevel:GetTotalLevelEXP(level: number?): number
    local level = self:ClampLevel(level)
    return self.LevelInfo[level] and math.round(self.LevelInfo[level].TotalEXP) or 0
end

function UnitLevel:GetMaxPossibleEXP(): number
    return self:GetTotalLevelEXP(self.MaxLevel)
end

function UnitLevel:GetLevelEXP(level: number?): number
    local level = self:ClampLevel(level)
    return self.LevelInfo[level] and math.round(self.LevelInfo[level].EXP) or 0
end

function UnitLevel:GetLevelDamageMulti(level: number?): number
    local level = self:ClampLevel(level)
    return self.LevelInfo[level] and self.LevelInfo[level].DamageMulti or 0
end

return UnitLevel
