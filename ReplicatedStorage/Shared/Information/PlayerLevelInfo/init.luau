local PlayerLevel = {}

PlayerLevel.BigNumber = 1e10
PlayerLevel.MaxLevel = 1_000 -- higher levels hit integer limit for exp. And it very unlikely any player will reach 300+ lvl
PlayerLevel.LevelInfo = require(script.TempLevelData)
PlayerLevel.SlotLevels = {
    [4] = 10,
    [5] = 15,
    [6] = 20
}

function PlayerLevel:GetMaxSlots(level: number): number
    local maxSlots = 3

    for slotCount, requiredLevel in PlayerLevel.SlotLevels do
        if level >= requiredLevel and slotCount > maxSlots then
            maxSlots = slotCount
        end
    end
    return maxSlots
end

function PlayerLevel:GetSlotLevel(slot: number): number
    return PlayerLevel.SlotLevels[slot] or 0
end

function PlayerLevel:GetLevel(totalExp: number): number
    for level, levelInfo in PlayerLevel.LevelInfo do
        if level > PlayerLevel.MaxLevel then
            break
        end
        if levelInfo.TotalEXP > totalExp then
            return math.clamp(level - 1, 0, PlayerLevel.MaxLevel)
        end
    end
    return math.min(PlayerLevel.MaxLevel, #PlayerLevel.LevelInfo)
end

function PlayerLevel:ClampLevel(level: number?): number
    const requestedLevel = level or 1
    return math.clamp(requestedLevel, 1, PlayerLevel.MaxLevel)
end

function PlayerLevel:ClampEXP(totalExp: number): number
    local maxPossibleExp = PlayerLevel:GetMaxPossibleEXP()
    return math.round(math.clamp(totalExp, 0, maxPossibleExp))
end

function PlayerLevel:GetTotalLevelEXP(level: number?): number
    level = PlayerLevel:ClampLevel(level)
    return PlayerLevel.LevelInfo[level] and math.round(PlayerLevel.LevelInfo[level].TotalEXP) or PlayerLevel.BigNumber
end

function PlayerLevel:GetMaxPossibleEXP(): number
    return PlayerLevel:GetTotalLevelEXP(PlayerLevel.MaxLevel)
end

function PlayerLevel:GetLevelEXP(level: number?): number
    level = PlayerLevel:ClampLevel(level)
    return PlayerLevel.LevelInfo[level] and math.round(PlayerLevel.LevelInfo[level].EXP) or PlayerLevel.BigNumber
end

--[[
function PlayerLevel:GetLevelEXP(level: number?): number local level =
PlayerLevel:ClampLevel(level)

    return math.round(100 * (level - 1) ^ 1.15)
    -- return PlayerLevel.LevelInfo[level] and math.round(PlayerLevel.LevelInfo[level].EXP) or 0
end

]]

return PlayerLevel
