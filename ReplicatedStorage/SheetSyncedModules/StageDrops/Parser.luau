local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local FusionUtils = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Utils"))

const EMPTY_MAP_ALLOWED = {
    TowerOfGod = true,
    Portal = true
}

local function addChallengeDrop(info, newInfo)
    local gamemode = newInfo.Gamemode
    local challengeType = newInfo.Map
    local challengeIndex = newInfo.Act
    local gamemodeType = newInfo.Type

    local assetName: string = newInfo.Reward
    if not assetName or #assetName <= 0 then
        return
    end
    local amount: number = newInfo.Amount
    local chance: number? = tonumber(newInfo.Chance or 1)
    local maxChance: number? = tonumber(newInfo["Max Chance (UI)"])
    local pity: number? = newInfo.Pity
    local oneTimePity: boolean? = newInfo["One Time Pity"]
    local pityPool: number? = newInfo["Pity Pool"]
    local firstTimeReward: boolean? = newInfo["First Time Reward"]

    local mvpBoosted: boolean? = newInfo["MVPBoosted"]

    local waveDropStart: number? = newInfo["Start Drops (Wave)"]
    local waveDropInterval: number? = newInfo["Interval Between Drops (Waves)"]
    local waveDropWaveCap: number? = newInfo["Cap (Waves)"]
    local waveDropRewardCap: number? = newInfo["Cap (Rewards)"]

    table.insert(info, {
        Gamemode = gamemode,

        TournamentId = challengeType,
        ChallengeType = challengeType,
        ChallengeIndex = challengeIndex,

        Asset = assetName,
        Amount = amount,
        Chance = FusionUtils.roundNumber(chance and chance * 100, 5),
        MaxChance = FusionUtils.roundNumber(maxChance and maxChance * 100, 5),
        Pity = pity,
        PityPool = pityPool,
        OneTimePity = oneTimePity,
        FirstTimeReward = firstTimeReward,

        MVPBoosted = mvpBoosted,

        WaveDropStart = waveDropStart,
        WaveDropInterval = waveDropInterval,
        WaveDropWaveCap = waveDropWaveCap,
        WaveDropRewardCap = waveDropRewardCap
    })
end

local function addDrop(info, newInfo)
    local gamemode = newInfo.Gamemode
    local mapIndex = newInfo.Map
    local actIndex = newInfo.Act
    local difficulty = newInfo.Difficulty

    local orderedMaps = Information.Maps:GetOrderedMaps(gamemode)
    local mapProgressionIndex = tonumber(mapIndex)
    local mapName: string?
    if mapProgressionIndex then
        mapName = orderedMaps and orderedMaps[mapProgressionIndex]
    else
        mapName = mapIndex
    end
    if mapIndex and not mapName then
        warn(`Not processing stage drop map: {mapName} {mapIndex}`)
        return
    end

    local actProgressionIndex = tonumber(actIndex)
    local actName = if actProgressionIndex and mapName
        then Information.Maps:GetActName(gamemode, mapName, actProgressionIndex)
        else nil
    actName = actName or actIndex

    if actIndex and not actName and not EMPTY_MAP_ALLOWED[gamemode] then
        if RunService:IsStudio() then
            warn(`Not processing stage drop act: {actName} {actIndex}`)
        end
        return
    end

    if gamemode == "Portal" and type(actName) == "number" then
        actName = tostring(actName)
    end

    local update: number = newInfo.Update
    local assetName: string = newInfo.Reward
    if not assetName or #assetName <= 0 then
        warn(`Not processing stage drop asset: {assetName}`)
        return
    end

    local amount: string | { string } = newInfo.Amount
    local chance: number? = tonumber(newInfo.Chance or 1)
    local maxChance: number? = tonumber(newInfo["Max Chance (UI)"])
    local pity: number? = newInfo.Pity
    local pityPool: number? = newInfo["Pity Pool"]
    local firstTimeReward: boolean? = newInfo["First Time Reward"]
    local mvpBoosted: boolean? = newInfo["MVPBoosted"]
    local oneTimePity: boolean? = newInfo["One Time Pity"]
    local shinyDisabled: boolean? = newInfo["Shiny Disabled"]
    local portalAugmentBoostable: boolean? = newInfo["Portal Augment Boostable"]

    local waveDropStart: number? = newInfo["Start Drops (Wave)"]
    local waveDropInterval: number? = newInfo["Interval Between Drops (Waves)"]
    local waveDropWaveCap: number? = newInfo["Cap (Waves)"]
    local waveDropRewardCap: number? = newInfo["Cap (Rewards)"]

    local isHostOnly: boolean? = newInfo["Host Only"]
    local isNonHostOnly: boolean? = newInfo["Non-Host Only"]
    local hostOnlyValue = if isHostOnly then true elseif isNonHostOnly then false else nil

    if type(amount) == "string" then
        amount = tonumber(amount)
    elseif type(amount) == "table" then
        for key, value in amount do
            amount[key] = tonumber(value)
        end
    elseif type(amount) ~= "number" then
        amount = nil
    end

    table.insert(info, {
        Update = update,

        Gamemode = gamemode,
        MapName = mapName,
        ActName = actName,
        Difficulty = difficulty,

        Asset = assetName,
        Amount = amount,
        Chance = FusionUtils.roundNumber(chance and chance * 100, 5),
        MaxChance = FusionUtils.roundNumber(maxChance and maxChance * 100, 5),
        Pity = pity,
        PityPool = pityPool,
        OneTimePity = oneTimePity,
        FirstTimeReward = firstTimeReward,
        Host = hostOnlyValue,

        ShinyDisabled = shinyDisabled,
        MVPBoosted = mvpBoosted,
        AugmentBoosted = portalAugmentBoostable,

        WaveDropStart = waveDropStart,
        WaveDropInterval = waveDropInterval,
        WaveDropWaveCap = waveDropWaveCap,
        WaveDropRewardCap = waveDropRewardCap
    })
end

return function(data: { [string]: {} })
    local info = {}

    for _, dropInfo in data do
        if dropInfo.Gamemode == "Challenge" then
            addChallengeDrop(info, dropInfo)
        else
            addDrop(info, dropInfo)
        end
    end

    return info
end
