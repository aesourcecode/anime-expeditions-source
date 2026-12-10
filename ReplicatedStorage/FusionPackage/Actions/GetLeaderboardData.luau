local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(leaderboardName: string, displayCount: number?)
    local requestSignal = Nodes.LEADERBOARD_GET:Request(leaderboardName, displayCount)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end
