local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Types = require(Shared:WaitForChild("Types"))
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local EnemyDrops = require(script.Parent:WaitForChild("EnemyDrops"))
local Maps = require(script.Parent:WaitForChild("Maps"))

export type Parameters = {
    HasCompletedMap: boolean?,
    PreviewWaveDrops: boolean?,
    IsHost: boolean?
}

local StageDrops = {}
StageDrops.Entries = {}

StageDrops.BoostableEntries = {
    ["Challenges"] = {},

    ["All"] = {
        -- PlayerEXP = 2, --Jace: PlayerEXP should not be weekend boosted. UnitEXP = 2
        -- --Jace: UnitEXP should not be weekend boosted.
    }
}
StageDrops.CheckRequirements = {
    Default = { "MapName", "ActName", "Difficulty" },
    Challenge = { "ChallengeType", "ChallengeIndex" }
}

function StageDrops:IsDropAllowed(
    dropEntry: Types.RewardEntry,
    queueData: Types.QueueData,
    extraData: Parameters?
): boolean
    local extraData: Parameters = extraData or {}
    local gamemode = queueData.Gamemode

    if dropEntry.Gamemode ~= gamemode then
        return false
    end
    if dropEntry.FirstTimeReward and extraData.HasCompletedMap then
        return false
    end
    if dropEntry.Host ~= nil and extraData.IsHost ~= nil and extraData.IsHost ~= dropEntry.Host then
        return false
    end

    local checkRequirements = StageDrops.CheckRequirements[gamemode] or StageDrops.CheckRequirements.Default
    for _, key in checkRequirements do
        if dropEntry[key] and dropEntry[key] ~= queueData[key] then
            return false
        end
    end

    return true
end

function StageDrops:GetDrops(queueData: Types.QueueData, extraData: Parameters?): { Types.RewardEntry }
    local extraData: Parameters = extraData or {}
    local output = {}

    for _, dropEntry in StageDrops.Entries do
        if not StageDrops:IsDropAllowed(dropEntry, queueData, extraData) then
            continue
        end
        if dropEntry.WaveDropInterval and not extraData.PreviewWaveDrops then
            continue
        end

        table.insert(output, dropEntry)
    end
    return table.freeze(output)
end

function StageDrops:GetWaveDrops(waveIndex: number, queueData: Types.QueueData, extraData: Parameters?)
    local extraData: Parameters = extraData or {}
    local output = {}

    for _, dropEntry: Types.RewardEntry in StageDrops.Entries do
        if not StageDrops:IsDropAllowed(dropEntry, queueData, extraData) then
            continue
        end
        if not dropEntry.WaveDropInterval then
            continue
        end

        if dropEntry.WaveDropStart and waveIndex < dropEntry.WaveDropStart then
            continue
        end
        if dropEntry.WaveDropWaveCap and waveIndex > dropEntry.WaveDropWaveCap then
            continue
        end

        local interval = (waveIndex - dropEntry.WaveDropStart) % dropEntry.WaveDropInterval
        if interval == 0 then
            table.insert(output, dropEntry)
        end
    end
    return table.freeze(output)
end

function StageDrops:GetEnemyDrops(queueData: Types.QueueData, extraData: Parameters?)
    local gamemode, difficulty = queueData.Gamemode, queueData.Difficulty
    local mapName, actName = queueData.MapName, queueData.ActName
    local output = {}

    local enemies = Maps:GetActEnemies(gamemode, mapName, actName)
    for modelName in enemies do
        local enemyDrops = EnemyDrops:GetSpecificDrops(modelName, queueData, extraData)
        TableUtils.MutExtend(output, enemyDrops)
    end
    return table.freeze(output)
end

function StageDrops:GetDisplayedDrops(queueData: Types.QueueData, extraData: Parameters?)
    local stageDrops = StageDrops:GetDrops(queueData, extraData)
    local enemyDrops = StageDrops:GetEnemyDrops(queueData, extraData)
    return table.freeze(TableUtils.Extend(stageDrops, enemyDrops))
end

return StageDrops
