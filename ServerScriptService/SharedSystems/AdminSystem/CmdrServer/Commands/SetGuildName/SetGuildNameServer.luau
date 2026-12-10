local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local GuildService =
    require(ServerScriptService:WaitForChild("SharedSystems"):WaitForChild("GuildSystem"):WaitForChild("GuildService"))
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))

return function(context, oldName, newName)
    local normalizedOld = GuildService.NormalizeGuildName(oldName)
    local guildId = GuildService.GetGuildIdFromName(normalizedOld)
    if not guildId then
        return `No guild found with the name {oldName}`
    end

    local normalizedNew = GuildService.NormalizeGuildName(newName)
    if not Utils:VerifyString(normalizedNew) then
        return `Invalid name`
    end

    local isReserved, reserveErr = GuildService.ReserveGuildName(normalizedNew, guildId)
    if not isReserved then
        return `Failed: {reserveErr or "new name is already taken"}`
    end

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData)
        guildData.Name = newName
        guildData.NameKey = normalizedNew
        return true
    end)

    if not ok then
        GuildService.ReleaseGuildName(normalizedNew, guildId)
        return `Failed: {err}`
    end

    return `Renamed guild "{oldName}" to "{newName}". Old name is now permanently blocked.`
end
