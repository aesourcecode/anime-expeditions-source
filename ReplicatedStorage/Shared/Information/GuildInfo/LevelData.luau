local GuildLevel = {}
GuildLevel.MaxLevel = 10

GuildLevel.BaseEXP = 1000
GuildLevel.EXPPerLevel = 1000

function GuildLevel:GetLevelEXP(level: number): number
    return self.BaseEXP + (self.EXPPerLevel * (level - 1))
end

function GuildLevel:GetTotalLevelEXP(level: number): number
    local total = 0
    for i = 1, level do
        total += self:GetLevelEXP(i)
    end
    return total
end

function GuildLevel:GetLevel(totalExp: number): number
    for level = 1, self.MaxLevel do
        if totalExp < self:GetTotalLevelEXP(level) then
            return level -- - 1
        end
    end
    return self.MaxLevel
end

function GuildLevel:ClampEXP(totalExp: number): number
    return math.round(math.clamp(totalExp, 0, self:GetTotalLevelEXP(self.MaxLevel)))
end

return GuildLevel
