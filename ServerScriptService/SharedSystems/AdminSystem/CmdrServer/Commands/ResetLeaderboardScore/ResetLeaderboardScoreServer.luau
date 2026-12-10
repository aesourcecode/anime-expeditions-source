local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, leaderboardName, userId, value)
    local leaderboardObj = Nodes.GET_LEADERBOARD_OBJ:InvokeSelf(leaderboardName)
    if not leaderboardObj then
        return `{leaderboardName} leaderboard object not found`
    end

    local key = tostring(userId)
    local success, message = leaderboardObj:ForceSet(key, value)
    return message
end
