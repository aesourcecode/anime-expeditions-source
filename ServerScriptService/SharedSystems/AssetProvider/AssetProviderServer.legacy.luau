local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerService = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local ViewportAssetManifest = require(ReplicatedStorage.Shared.ViewportAssetManifest)
local cloneViewportAsset = require(script.Parent.ViewportAsset)
local cleanupCosmeticCatalog = require(script.Parent.UnitCosmeticCatalog)()
script.Destroying:Connect(cleanupCosmeticCatalog)
local isStudio = RunService:IsStudio()

local AssetDirectories = {
    Unit = ServerStorage.Assets.Units,
    Skin = ServerStorage.Assets.Skins,
    Portal = ServerStorage.Assets.Portals,
    Rift = ServerStorage.Assets.Rifts,
    Emote = ServerStorage.Assets.Emotes,
    Mount = ServerStorage.Assets.Mounts,
    Enemy = ServerStorage.Assets.Enemies,
    Payload = ServerStorage.Assets.Payloads,
    Accessory = ServerStorage.Assets.Accessories,
    FishingRod = ServerStorage.Assets.FishingRods,
    UnitVisualEffect = ServerStorage.Assets.UnitVisualEffects,
    Misc = ServerStorage.Assets.Misc
}

local PlayerBeacons = {}

local function getPlayerBeacons(player: Player): {}
    if not PlayerBeacons[player] then
        PlayerBeacons[player] = {}
    end
    return PlayerBeacons[player]
end

local function createAssetReplicationFolder(player: Player): ScreenGui?
    local playerGui = player:WaitForChild("PlayerGui")
    local guiHolder = Instance.new("ScreenGui")
    guiHolder.Name = "_loadedAssets"
    guiHolder.ResetOnSpawn = false
    guiHolder.Parent = playerGui
    return guiHolder
end

local function getAssetReplicationFolder(player: Player): Folder?
    local playerGui = player:WaitForChild("PlayerGui")
    local loadedAssets = playerGui:FindFirstChild("_loadedAssets")

    if loadedAssets then
        return loadedAssets
    end
    return createAssetReplicationFolder(player)
end

local function hasAccess(player: Player, assetName: string): boolean
    local assetInfo = Information:GetAsset(assetName) or {}
    if assetInfo.Update and assetInfo.Update > Information.Update and assetInfo.Hidden then
        if not Information:HasFutureAccess(player) then
            return false
        end
    end
    return true
end

-- // Assets
local function optimizeAsset(asset: Folder?)
    if not asset then
        return
    end

    for _, descendant: Part in asset:QueryDescendants("BasePart") do
        descendant.Anchored = false
        descendant.CanCollide = false
        descendant.CanQuery = false
        descendant.CanTouch = false
    end

    if not asset:IsA("Model") then
        for _, child in asset:GetChildren() do
            if child:IsA("Model") and child.PrimaryPart then
                child.PrimaryPart.Anchored = true
            end
        end
    end
end

local function getAsset(assetDirectory: Folder, assetName: string, hasAccess: boolean)
    local template = assetDirectory:FindFirstChild("Template")

    if not hasAccess then
        return template
    end

    local assetModels = assetDirectory:FindFirstChild(assetName, true)
    if not assetModels then
        local tries = 0

        repeat
            task.wait(1)
            assetModels = assetDirectory:FindFirstChild(assetName, true)
            tries += 1
        until assetModels or tries >= 30
    end
    return assetModels or template
end

local function provideUIAsset(player: Player, assetKey: string)
    local assetName = string.split(assetKey, "_")[2]
    local assetToUse = ServerStorage.Assets.UI:FindFirstChild(assetName)
    if not assetToUse then
        return
    end

    local beacons = getPlayerBeacons(player)
    local beaconKey = `UI_{assetName}`

    if not beacons[beaconKey] then
        local replicatedAsset = assetToUse:Clone()
        replicatedAsset.Name = beaconKey
        optimizeAsset(replicatedAsset)
        beacons[beaconKey] = replicatedAsset
    end

    local replicationPath = getAssetReplicationFolder(player)
    beacons[beaconKey].Parent = replicationPath
    return true
end

local function provideViewportAsset(player: Player, assetName: string, assetType: string?, revision: number?)
    if revision ~= ViewportAssetManifest.Revision then
        return false
    end

    local assetType = assetType or Information:GetAssetType(assetName)
    local requestKey = ViewportAssetManifest.GetRequestKey(assetName, assetType, "Viewport")
    if not requestKey or not hasAccess(player, assetName) then
        return false
    end

    local assetInfo = Information:GetAsset(assetName)
    if not assetInfo or assetInfo.Type ~= "Unit" then
        return false
    end

    local beacons = getPlayerBeacons(player)
    if not beacons[requestKey] then
        -- Missing/download-pending sources use the existing full request path.
        -- Preparation and beacon assignment do not yield, preventing duplicate work.
        local source = AssetDirectories.Unit:FindFirstChild(assetName, true)
        if not source then
            return false
        end

        local replicatedAsset = cloneViewportAsset(source, assetName)
        if not replicatedAsset then
            return false
        end

        replicatedAsset.Name = requestKey
        replicatedAsset:SetAttribute("ViewportRevision", ViewportAssetManifest.Revision)
        optimizeAsset(replicatedAsset)
        beacons[requestKey] = replicatedAsset
    end

    local replicationPath = getAssetReplicationFolder(player)
    beacons[requestKey].Parent = replicationPath
    return true
end

local function provideAsset(
    player: Player,
    assetName: string,
    assetType: string?,
    representation: string?,
    revision: number?
)
    if representation ~= nil then
        if representation ~= "Viewport" then
            return false
        end
        return provideViewportAsset(player, assetName, assetType, revision)
    end

    if assetType == "UI" then
        return provideUIAsset(player, assetName)
    end

    local assetType = assetType or Information:GetAssetType(assetName)
    if not assetType then
        -- Check again after sync, because some assets don't have local modules
        Information:WaitForSync()
        assetType = Information:GetAssetType(assetName)
    end

    local assetDirectory = AssetDirectories[assetType]
    if not assetDirectory then
        return
    end

    local beacons = getPlayerBeacons(player)
    if not beacons[assetName] then
        local hasAccess = hasAccess(player, assetName)
        local assetToUse = getAsset(assetDirectory, assetName, hasAccess)
        assert(assetToUse, `Asset not found for {assetName}`)

        local replicatedAsset = assetToUse:Clone()
        replicatedAsset.Name = assetName
        optimizeAsset(replicatedAsset)
        beacons[assetName] = replicatedAsset
    end

    local replicationPath = getAssetReplicationFolder(player)
    beacons[assetName].Parent = replicationPath
    return true
end

-- // Unit VFX
local function createVFXReplicationFolder(player: Player, assetName: string): Folder?
    local playerGui = player:WaitForChild("PlayerGui")
    local loadedEffects = playerGui:FindFirstChild("_loadedEffects")
    if not loadedEffects then
        loadedEffects = Instance.new("ScreenGui")
        loadedEffects.Name = "_loadedEffects"
        loadedEffects.ResetOnSpawn = false
        loadedEffects.Parent = playerGui
    end

    local assetEffects = loadedEffects:FindFirstChild(assetName)
    if not assetEffects then
        assetEffects = Instance.new("Folder")
        assetEffects.Name = assetName
        assetEffects.Parent = loadedEffects
    end
    return assetEffects
end

local function getVFXReplicationFolder(player: Player, assetName: string): Folder?
    local playerGui = player:WaitForChild("PlayerGui")
    local loadedEffects = playerGui:FindFirstChild("_loadedEffects")
    local assetEffects = loadedEffects and loadedEffects:FindFirstChild(assetName)

    if assetEffects then
        return assetEffects
    end
    return createVFXReplicationFolder(player, assetName)
end

local function provideUnitVFX(player: Player, assetName: string, skillName: string?)
    local assetType = Information:GetAssetType(assetName)
    if not assetType then
        return
    end

    local hasAccess = hasAccess(player, assetName)
    if not hasAccess then
        return
    end

    local assetDirectory = AssetDirectories.UnitVisualEffect:FindFirstChild(assetName)
    if not assetDirectory and isStudio then
        assetDirectory = Nodes.DOWNLOAD_ASSET_FROM_NAME:InvokeSelf(assetName .. "VisualEffects", "UnitVisualEffects")
    end
    if not assetDirectory then
        return
    end

    if not skillName then
        for _, child in assetDirectory:GetChildren() do
            task.spawn(provideUnitVFX, player, assetName, child.Name)
        end
        return true
    end

    local beacons = getPlayerBeacons(player)
    local beaconKey = `{assetName}{skillName}VisualEffects`

    if not beacons[beaconKey] then
        local skillAssets = assetDirectory:FindFirstChild(skillName)
        if not skillAssets then
            return false
        end

        local replicatedAssets = skillAssets:Clone()
        local replicationPath = getVFXReplicationFolder(player, assetName)
        replicatedAssets.Parent = replicationPath
        beacons[beaconKey] = replicatedAssets
    end
    return true
end

local function onPlayerAdded(player)
    if not PlayerBeacons[player] then
        PlayerBeacons[player] = {}
    end
end

local function onPlayerRemoved(player)
    if PlayerBeacons[player] then
        table.clear(PlayerBeacons[player])
        PlayerBeacons[player] = nil
    end
end

-- // Setup
PlayerService.PlayerAdded:Connect(onPlayerAdded)
PlayerService.PlayerRemoving:Connect(onPlayerRemoved)

-- // Server
Nodes.PROVIDE_UNIT_VFX:IgnoreClient()
Nodes.PROVIDE_UNIT_VFX:Connect(provideUnitVFX)

-- // Requests
Nodes.REQUEST_ASSET:HandleRequest(provideAsset)
Nodes.REQUEST_UNIT_VFX:HandleRequest(provideUnitVFX)
