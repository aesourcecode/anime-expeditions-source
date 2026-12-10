local ServerScriptService = game:GetService("ServerScriptService")
local GuildService =
    require(ServerScriptService:WaitForChild("SharedSystems"):WaitForChild("GuildSystem"):WaitForChild("GuildService"))

return function(context, guildName, isLocked)
    local normalizedName = GuildService.NormalizeGuildName(guildName)
    local guildId = GuildService.GetGuildIdFromName(normalizedName)
    if not guildId then
        return `No guild found for {guildName}`
    end

    local ok, err = GuildService.UpdateGuild(guildId, function(guildData)
        guildData.RenameLocked = isLocked
        return true
    end)

    if not ok then
        return `Failed: {err}`
    end

    return `Guild {guildName} rename ability is now {isLocked and "locked" or "unlocked"}`
end
