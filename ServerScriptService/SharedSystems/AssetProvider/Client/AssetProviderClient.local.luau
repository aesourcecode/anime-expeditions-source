local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerService = game:GetService("Players")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local PlayerGui = PlayerService.LocalPlayer:WaitForChild("PlayerGui")

Nodes.GET_LOADED_ASSET:Connect(function(assetName)
    local replicationFolder = PlayerGui:FindFirstChild("_loadedAssets")
    if not replicationFolder then
        return
    end

    return replicationFolder:FindFirstChild(assetName)
end)

Nodes.GET_LOADED_VFX_ASSET:Connect(function(assetName, skillName)
    local replicationFolder = PlayerGui:FindFirstChild("_loadedEffects")
    if not replicationFolder then
        return
    end

    local assetEffects = replicationFolder:FindFirstChild(assetName)
    if skillName then
        return assetEffects and assetEffects:FindFirstChild(skillName)
    end
    return assetEffects
end)
