local ServerStorage = game:GetService("ServerStorage")
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

return function(context, player, badgeName)
    local playerClass = PlayerClasses[player]
    local source = { SourceType = "Command" }

    local success, result = pcall(function()
        return playerClass:AddBadgeAsync(badgeName)
    end)

    if not success then
        warn(result)
        return `Unable to grant {badgeName} badge`
    end
    return "Success"
end
