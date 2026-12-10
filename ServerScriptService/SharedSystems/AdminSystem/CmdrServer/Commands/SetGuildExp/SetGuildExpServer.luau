local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local GuildService =
    require(ServerScriptService:WaitForChild("SharedSystems"):WaitForChild("GuildSystem"):WaitForChild("GuildService"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Utils = require(Shared:WaitForChild("Utils"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, guildName: string, exp: number)
    local normalizedName = GuildService.NormalizeGuildName(guildName)
    local guildId = GuildService.GetGuildIdFromName(normalizedName)
    if not guildId then
        return `No guild found with the name {guildName}`
    end

    if not Utils:VerifyNumber(exp, 0, Information.MaxSafeNumber) then
        return `Invalid exp value`
    end

    local finalExp, finalLevel
    local ok, err = GuildService.UpdateGuild(guildId, function(guildData)
        local levelData = Information.GuildInfo.LevelData
        local maxLevel = levelData.MaxLevel

        local newExp = levelData:ClampEXP(exp)
        local newLevel = math.min(levelData:GetLevel(newExp), maxLevel)

        if newLevel >= maxLevel then
            newExp = levelData:GetTotalLevelEXP(maxLevel)
        end

        guildData.Exp = newExp
        guildData.Level = newLevel

        finalExp, finalLevel = newExp, newLevel
        return true
    end)

    if not ok then
        return `Failed: {err}`
    end

    if finalExp then
        Nodes.LEADERBOARD_UPDATE:FireSelf("GuildExp", tostring(guildId), finalExp)
    end

    return `Set guild "{guildName}" exp to {finalExp} (Level {finalLevel})`
end
