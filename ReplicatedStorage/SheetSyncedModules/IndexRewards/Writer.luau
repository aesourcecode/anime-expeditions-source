local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript = Shared:WaitForChild("Information"):WaitForChild("IndexRewards")
local IndexRewards = require(ModuleScript)
local TableUtils = require(Shared.Utils.Table)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local isClient = RunService:IsClient()

return function(info)
    for key, value in info do
        IndexRewards[key] = value
    end

    local enemyRewards = IndexRewards.Enemy
    if enemyRewards and enemyRewards.Flying == nil and enemyRewards.Basic then
        -- Flying enemies use Basic rewards until the sheet supplies their own entry.
        enemyRewards.Flying = TableUtils.Copy(enemyRewards.Basic, true)
    end

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to StageDrops")
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = IndexRewards
        })
    end

    return true
end
