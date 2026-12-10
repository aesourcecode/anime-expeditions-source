local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

if Players.LocalPlayer.Name ~= "ghouldiary" then
    return
end

local leaderboardName = `WavesCleared|Dressrosa|Infinite`

task.wait(3)

while true do
    task.wait(5)
    local result = Nodes.LEADERBOARD_GET:Request(leaderboardName)
    result:Timeout(4)
    warn(result:Wait())

    local specific = Nodes.LEADERBOARD_GET_KEY:Request(leaderboardName)
    specific:Timeout(4)
    warn(specific:Wait())
end
