local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

return function(info)
    local hasChanged = false

    for season, newInfo in info do
        local seasonInfo = Information.Battlepass.Battlepasses[season] or {}

        local changed = TableUtils.DeepSync(seasonInfo, newInfo)
        if changed then
            hasChanged = true
            Information.Battlepass.Battlepasses[season] = seasonInfo
            Nodes.BATTLEPASS_CHANGED:FireSelf(season, seasonInfo)
        end
    end

    return hasChanged
end
