local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local CutsceneDirectory = CollectionService:GetTagged("CUTSCENE_ASSETS")[1]
local AssetList = require(ServerStorage.Modules.AssetList)
local Utils = require(ReplicatedStorage.Shared.Utils)
local Nodes = require(ReplicatedStorage.Nodes)
local Assets = ServerStorage.Assets
local isStudio = RunService:IsStudio()

local toDispatch = {
    "Units",
    "UnitVisualEffects",
    "Enemies",
    "Emotes",
    "Accessories",
    "FishingRods",
    "Skins",
    "Lobby",
    "Cutscenes"
}
const DIRECTORIES = {
    Lobby = workspace,
    Cutscenes = CutsceneDirectory
}
const STUDIO_DEFERRED_DIRECTORIES = {
    UnitVisualEffects = true,
    Cutscenes = true
}
const UNWRAP_TYPES = {
    Cutscenes = true
}

const function isDevLobby(assetName: string, assetType: string): boolean
    return assetType == "Lobby" and assetName == "Lobby"
end

const function loadDevLobby(): Instance?
    const storedLobby = ServerStorage:FindFirstChild("DevLobby")
    return if storedLobby then storedLobby:Clone() else nil
end

local function downloadAsset(assetId: string, assetName: string, assetType: string)
    local directory = DIRECTORIES[assetType] or Assets:FindFirstChild(assetType)

    local newAsset = if isStudio and isDevLobby(assetName, assetType) then loadDevLobby() else nil
    if not newAsset then
        newAsset = Utils:TryDownloadAsset(assetId, true, 5)
    end
    if not newAsset then
        return
    end

    -- print(assetType, assetName, #newAsset:GetDescendants())

    if UNWRAP_TYPES[assetType] and newAsset:IsA("Model") then
        newAsset = newAsset:GetChildren()[1]
    end

    newAsset.Name = string.split(assetName, "VisualEffects")[1]
    newAsset.Parent = directory
    return newAsset
end

local function downloadAssetFromName(assetName: string, assetType: string)
    local assetIds = AssetList.List[assetType]
    if not assetIds then
        return
    end

    local assetId = assetIds[assetName]
    if not assetId then
        return
    end

    return downloadAsset(assetId, assetName, assetType)
end

local function loadDirectory(assetType: string)
    local directory = DIRECTORIES[assetType] or Assets:FindFirstChild(assetType)
    local assetIds = AssetList.List[assetType]
    if not directory or not assetIds then
        warn(`Unable to load {assetType}, {assetIds}, {directory}`)
        return
    end

    if assetType == "Lobby" and directory:FindFirstChild("Lobby") then
        return
    end

    for assetName, assetId in assetIds do
        if directory:FindFirstChild(assetName) then
            continue
        end

        task.spawn(downloadAsset, assetId, assetName, assetType)
    end
end

local function getAssetList(assetType: string)
    if not isStudio then
        return
    end
    return AssetList.List[assetType]
end

local function loadAll()
    for _, assetType in toDispatch do
        -- To stop studio from dying hopefully
        if isStudio and STUDIO_DEFERRED_DIRECTORIES[assetType] then
            continue
        end

        task.spawn(loadDirectory, assetType)
    end
end

-- Server
Nodes.DOWNLOAD_ASSET:IgnoreClient()
Nodes.DOWNLOAD_ASSET:Connect(downloadAsset)

Nodes.DOWNLOAD_ASSET_FROM_NAME:IgnoreClient()
Nodes.DOWNLOAD_ASSET_FROM_NAME:Connect(downloadAssetFromName)

Nodes.LOAD_DIRECTORY:IgnoreClient()
Nodes.LOAD_DIRECTORY:Connect(loadDirectory)

-- Studio Only
if isStudio then
    Nodes.GET_ASSET_LIST:HandleRequest(function(_, ...)
        return getAssetList(...)
    end)
end

loadAll()
