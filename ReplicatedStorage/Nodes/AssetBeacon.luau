local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local AssetBeacon = {}
AssetBeacon.__index = AssetBeacon

export type AssetBeacon = typeof(setmetatable({} :: {}, AssetBeacon))

-- Global Beacon Handler
local LoadedAssetsContainer: Folder
local Globals = {
    BeaconCounts = {},
    AssetContainers = {},
    _runningGlobalBeaconHandler = false
}

local function RunGlobalBeaconHandler()
    if RunService:IsClient() then
        return
    end
    if Globals._runningGlobalBeaconHandler then
        return
    end
    Globals._runningGlobalBeaconHandler = true

    LoadedAssetsContainer = Instance.new("Folder", ReplicatedStorage)
    LoadedAssetsContainer.Name = "_loadedAssets"
end

local function CreateAssetContainer(nodeName: string)
    local folder = Instance.new("Folder", ServerStorage)
    folder.Name = "_unloadedAssets_" .. nodeName
    return folder
end

local function BeaconUpdated(nodeName: string, asset: Instance)
    local beaconCountData = Globals.BeaconCounts[nodeName]
    local unloadedContainer: Folder = Globals.AssetContainers[nodeName]

    local shouldReplicate = beaconCountData[asset] > 0
    local isReplicated = asset:GetAttribute("_beaconReplicated")

    if shouldReplicate and isReplicated ~= true then
        -- replicate
        if asset:GetAttribute("ExpectedInstances") == nil then
            asset:SetAttribute("ExpectedInstances", #asset:GetDescendants())
        end
        asset:SetAttribute("_beaconReplicated", true)

        local clonedAsset = asset:Clone()
        clonedAsset.Name = nodeName .. "_" .. asset.Name
        clonedAsset.Parent = LoadedAssetsContainer
    end

    if not shouldReplicate and isReplicated == true then
        -- unreplicate
        local loadedAsset = LoadedAssetsContainer:FindFirstChild(nodeName .. "_" .. asset.Name)
        asset:SetAttribute("_beaconReplicated", false)
        if loadedAsset then
            loadedAsset:Destroy()
        end
    end
end

function AssetBeacon.new(nodeName: string, asset: Instance, player: Player?): AssetBeacon
    local self = setmetatable({}, AssetBeacon)

    if Globals.AssetContainers[nodeName] == nil then
        Globals.AssetContainers[nodeName] = CreateAssetContainer(nodeName)
    end

    if Globals.BeaconCounts[nodeName] == nil then
        Globals.BeaconCounts[nodeName] = {}
    end

    local beaconCountData = Globals.BeaconCounts[nodeName]
    local unloadedContainer: Folder = Globals.AssetContainers[nodeName]

    if beaconCountData[asset] == nil then
        beaconCountData[asset] = 0
    end

    beaconCountData[asset] += 1

    self._alreadyDestroyed = false

    if player then
        self._playerRemovingConnection = game.Players.PlayerRemoving:Connect(function(leavingPlayer)
            if leavingPlayer == player then
                self:Destroy()
            end
        end)
    end

    self._cleanUp = function()
        beaconCountData[asset] -= 1

        if player then
            self._playerRemovingConnection:Disconnect()
        end
        BeaconUpdated(nodeName, asset)
    end
    BeaconUpdated(nodeName, asset)

    return self
end

function AssetBeacon:Timeout(t: number)
    return task.delay(t, function()
        if self == nil then
            return
        end
        if self._alreadyDestroyed == nil then
            return
        end
        if self._alreadyDestroyed == true then
            return
        end
        self:Destroy()
    end)
end

function AssetBeacon:Destroy()
    if self._alreadyDestroyed then
        return
    end
    self._alreadyDestroyed = true
    self._cleanUp()
end

task.spawn(RunGlobalBeaconHandler)
return AssetBeacon
