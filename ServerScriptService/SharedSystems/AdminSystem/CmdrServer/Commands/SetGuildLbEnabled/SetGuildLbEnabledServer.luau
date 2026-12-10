local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(context, guildName, enabled)
    local playerClass = PlayerClasses[context.Executor]
    if not playerClass then
        return
    end

    local success, reason = Nodes.GUILD_SET_LEADERBOARDENABLED:FireSelf(guildName, enabled)
    if reason then
        playerClass:SendWarning(reason)
    end

    return "success"
end
