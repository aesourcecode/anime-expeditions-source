local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local ImportBatcher = require(FusionPackage.Utils.ImportBatcher)
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local playerDataReplica = Nodes.GET_PLAYER_REPLICA:InvokeSelf()

local batchers = {}
local keys = {
    QuestData = 4
}
for assetType, typeInfo in Information.AssetTypes do
    if not typeInfo.DataKey then
        continue
    end
    keys[typeInfo.DataKey] = 1
end

for dataKey, maxStateDepth in keys do
    local batcher = ImportBatcher.new({
        Interval = 1 / 15,
        MaxStateDepth = maxStateDepth,
        Label = dataKey,

        GetRootData = function()
            return playerDataReplica.Data[dataKey]
        end,

        Set = Dependencies[`Set{dataKey}`],
        SetPath = Dependencies[`Set{dataKey}Path`]
    })

    batchers[dataKey] = batcher
end

playerDataReplica.Maid:Add(playerDataReplica:OnChange(function(action, path: { any }, param1, param2: any?)
    local dataKey = path[1]
    local batcher = batchers[dataKey]
    if not batcher then
        return
    end

    batcher:QueueReplicaPath(path, 1)
end))

playerDataReplica.Maid:Add(function()
    for dataKey, batcher in batchers do
        batcher:Destroy()
        Dependencies[`Set{dataKey}`](nil)
        batchers[dataKey] = nil
    end
end)
