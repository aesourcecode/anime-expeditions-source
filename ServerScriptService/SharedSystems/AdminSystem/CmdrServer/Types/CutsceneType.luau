local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local isServer = RunService:IsServer()
local isStudio = RunService:IsStudio()

return function(registry)
    local list = {}

    local CutsceneDirectory = ReplicatedStorage.Assets.Cutscenes
    for _, child in CutsceneDirectory:GetChildren() do
        if table.find(list, child.Name) then
            continue
        end
        table.insert(list, child.Name)
    end
    CutsceneDirectory.ChildAdded:Connect(function(child)
        if table.find(list, child.Name) then
            return
        end
        table.insert(list, child.Name)
    end)

    if isServer then
        local AssetList = require(ServerStorage.Modules.AssetList)

        for cutsceneId in AssetList.List.Cutscenes do
            if table.find(list, cutsceneId) then
                continue
            end
            table.insert(list, cutsceneId)
        end
    elseif isStudio then
        local Nodes = require(ReplicatedStorage.Nodes)
        local requestSignal = Nodes.GET_ASSET_LIST:Request("Cutscenes")
        local cutsceneIds = requestSignal:Wait() or {}

        for cutsceneId in cutsceneIds do
            if table.find(list, cutsceneId) then
                continue
            end
            table.insert(list, cutsceneId)
        end
    end

    registry:RegisterType("cutscene", registry.Cmdr.Util.MakeEnumType("cutscene", list))
end
