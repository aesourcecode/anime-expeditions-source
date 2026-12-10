local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local GuildService =
    require(ServerScriptService:WaitForChild("SharedSystems"):WaitForChild("GuildSystem"):WaitForChild("GuildService"))
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))

return function(context, guildName, newMotto)
    local normalizedOld = GuildService.NormalizeGuildName(guildName)
    local guildId = GuildService.GetGuildIdFromName(normalizedOld)
    if not guildId then
        return `No guild found with the name {guildName}`
    end

    if not Utils:VerifyString(newMotto) then
        return `Invalid name`
    end

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData)
        guildData.Motto = newMotto
        return true
    end)

    return `Renamed motto to "{newMotto}"..`
end
