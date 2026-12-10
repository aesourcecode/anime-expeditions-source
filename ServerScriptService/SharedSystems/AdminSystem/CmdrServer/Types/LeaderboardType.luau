local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = {}
    for lbName, _ in Information.Leaderboards.Configs do
        table.insert(list, lbName)
    end

    registry:RegisterType("leaderboardName", registry.Cmdr.Util.MakeEnumType("leaderboardName", list))
end
