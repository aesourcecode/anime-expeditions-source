local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

-- Shared
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Signal = require("@packages/Signal")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local Utils = require(Shared:WaitForChild("Utils"))
local ViewportAssetManifest = require(Shared:WaitForChild("ViewportAssetManifest"))

-- Server
local ServerAssets = ServerStorage:FindFirstChild("Assets") or ServerStorage
local Modules = ServerStorage:FindFirstChild("Modules")
local AssetList = Modules and require(Modules:WaitForChild("AssetList"))

local ServerAssetDirectories = {
    Unit = ServerAssets:FindFirstChild("Units"),
    Item = ServerAssets:FindFirstChild("Items"),
    Portal = ServerAssets:FindFirstChild("Portals"),
    Rift = ServerAssets:FindFirstChild("Rifts"),
    Skin = ServerAssets:FindFirstChild("Skins"),
    Emote = ServerAssets:FindFirstChild("Emotes"),
    Mount = ServerAssets:FindFirstChild("Mounts"),
    Enemy = ServerAssets:FindFirstChild("Enemies"),
    Payload = ServerAssets:FindFirstChild("Payloads"),
    Accessory = ServerAssets:FindFirstChild("Accessories"),
    FishingRod = ServerAssets:FindFirstChild("FishingRods"),
    Maps = ServerAssets:FindFirstChild("Maps"),
    Misc = ServerAssets:FindFirstChild("Misc")
}

local cachedPlayerModels = {}
local fetchedSignal = Signal.new()
local fetchingAssets = {}
local viewportRequests = {}
local AssetLoader = {}

local localPlayer = Players.LocalPlayer

local function waitForAssetReceived(assetName: string): Instance
    local playerGui = localPlayer and localPlayer:WaitForChild("PlayerGui")
    local loadedAssets = playerGui:WaitForChild("_loadedAssets")
    return loadedAssets:WaitForChild(assetName)
end

local function getViewportModelFromAsset(asset: Instance?): Model?
    if not asset or not asset:IsA("Folder") then
        return
    end
    if asset:GetAttribute("ViewportRevision") ~= ViewportAssetManifest.Revision then
        return
    end

    local model = asset:FindFirstChild("Model")
    if model and model:IsA("Model") then
        return model
    end
end

local function waitForViewportAssetReceived(requestKey: string): Model?
    if not localPlayer then
        return
    end

    -- Bound the entire replication wait, including the model inside its folder.
    local deadline = os.clock() + 5
    local function waitForChild(parent: Instance, name: string): Instance?
        local child = parent:FindFirstChild(name)
        if child then
            return child
        end

        local remaining = deadline - os.clock()
        if remaining <= 0 then
            return
        end
        return parent:WaitForChild(name, remaining)
    end

    local playerGui = waitForChild(localPlayer, "PlayerGui")
    local loadedAssets = playerGui and waitForChild(playerGui, "_loadedAssets")
    local asset = loadedAssets and waitForChild(loadedAssets, requestKey)
    if not asset then
        return
    end

    waitForChild(asset, "Model")
    return getViewportModelFromAsset(asset)
end

local function getViewportModel(assetName: string, assetType: string, requestKey: string): Model?
    if not RunService:IsRunning() or not RunService:IsClient() then
        -- Editor/server callers keep the existing retained full-source path.
        return nil
    end

    local loadedAsset = Nodes.GET_LOADED_ASSET:InvokeSelf(requestKey)
    local loadedModel = getViewportModelFromAsset(loadedAsset)
    if loadedModel then
        return loadedModel
    end

    local request = viewportRequests[requestKey]
    if not request then
        request = { Signal = Signal.new() }
        viewportRequests[requestKey] = request

        -- Defer so the first caller subscribes even if the request completes immediately.
        task.defer(function()
            local success, model = pcall(function()
                local requestSignal =
                    Nodes.REQUEST_ASSET:Request(assetName, assetType, "Viewport", ViewportAssetManifest.Revision)
                requestSignal:Timeout(10)
                if not requestSignal:Wait() then
                    return
                end

                return waitForViewportAssetReceived(requestKey)
            end)

            viewportRequests[requestKey] = nil
            request.Signal:Fire(success and model or nil)
            request.Signal:Destroy()
        end)
    end

    return request.Signal:Wait()
end

local function waitForVFXAssetReceived(assetName: string, skillName: string): Instance
    local playerGui = localPlayer and localPlayer:WaitForChild("PlayerGui")
    local loadedEffects = playerGui:WaitForChild("_loadedEffects")
    local assetEffects = loadedEffects:WaitForChild(assetName)
    return skillName and assetEffects:WaitForChild(skillName) or assetEffects
end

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

local function getAsset(assetName: string?, _: any, assetType: string?): Folder?
    if RunService:IsClient() then
        local loadedAsset = Nodes.GET_LOADED_ASSET:InvokeSelf(assetName)
        if not loadedAsset then
            if not fetchingAssets[assetName] then
                fetchingAssets[assetName] = true

                task.spawn(function()
                    local requestSignal = Nodes.REQUEST_ASSET:Request(assetName, assetType)
                    requestSignal:Timeout(999)

                    local success = requestSignal:Wait()
                    if success then
                        loadedAsset = waitForAssetReceived(assetName)
                    end

                    fetchingAssets[assetName] = nil
                    fetchedSignal:Fire(assetName, loadedAsset)
                end)
            end

            local fetchedName, fetchedAsset
            repeat
                fetchedName, fetchedAsset = fetchedSignal:Wait()
            until fetchedName == assetName
            loadedAsset = fetchedAsset
        end
        return loadedAsset
    else
        local assetType = assetType or Information:GetAssetType(assetName)
        local assetDirectory = ServerAssetDirectories[assetType]
        if not assetDirectory then
            return
        end

        local assetModel = assetDirectory:FindFirstChild(assetName, true)
        local template = assetDirectory:FindFirstChild("Template")
        return assetModel or template
    end
end

local function getGenericModel(assetName: string?, extraData: {}?, assetType): Model?
    local assetFolder = AssetLoader:GetAsset(assetName, extraData, assetType)
    if not assetFolder then
        return
    end

    local extraData = extraData or {}
    local isShiny = extraData.Shiny == true

    if isShiny then
        local shinyModel = assetFolder:FindFirstChild("Shiny")
        if shinyModel then
            return shinyModel
        end
    end
    return assetFolder:FindFirstChild(assetName) or assetFolder:FindFirstChild("Model") or assetFolder
end

local function getHumanoidDescriptionModel(player: Player, model: Model)
    local playerCache = cachedPlayerModels[player]
    if not playerCache then
        playerCache = {}
        cachedPlayerModels[player] = playerCache
    end

    local cachedModel = playerCache[model]
    if not cachedModel then
        local character = player.Character
        local humanoid: Humanoid = character.Humanoid
        local description = humanoid:FindFirstChildOfClass("HumanoidDescription")

        local cachedModel = model:Clone()
        local assetHumanoid = cachedModel:FindFirstChildOfClass("Humanoid")
        cachedModel.Parent = script
        assetHumanoid:ApplyDescription(description)

        playerCache[model] = cachedModel

        task.wait()
    end
    return cachedModel
end

local function getPlayerModel(userId: number, sourceModel: Model?)
    local playerCache = cachedPlayerModels[userId]
    if not playerCache then
        playerCache = {}
        cachedPlayerModels[userId] = playerCache
    end

    local cachedModel = playerCache[sourceModel]
    if not cachedModel then
        -- Getting humanoid description description
        local success, humanoidDescription = pcall(Players.GetHumanoidDescriptionFromUserIdAsync, Players, userId)
        if not success then
            return
        end

        -- Building model with humanoid description
        local success, playerModel = pcall(
            Players.CreateHumanoidModelFromDescriptionAsync,
            Players,
            humanoidDescription,
            Enum.HumanoidRigType.R6
        )
        if not success then
            return
        end

        -- Adjusting model
        local rootPart = playerModel:FindFirstChild("HumanoidRootPart")
        if rootPart then
            playerModel.PrimaryPart = rootPart
            rootPart.Anchored = true
        end

        -- Adjust Humanoid
        local humanoid = playerModel:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        end

        -- Adjust Accessories
        Utils:FixAccessories(humanoid)

        local animateScript = playerModel:FindFirstChild("Animate")
        if animateScript then
            animateScript:Destroy()
        end

        local animator = humanoid:FindFirstChildOfClass("Animator")
        if animator then
            for _, track: AnimationTrack in animator:GetPlayingAnimationTracks() do
                track:Destroy()
            end
        end

        local animations = sourceModel and sourceModel:FindFirstChild("Animations")
        if animations then
            local newAnimations = animations:Clone()
            newAnimations.Parent = playerModel
        end

        optimizeAsset(playerModel)
        cachedModel = playerModel
        playerCache[sourceModel] = cachedModel
    end
    return cachedModel
end

local function getSkinModel(assetName: string?, extraData: {}?): Model?
    local skinModel = getGenericModel(assetName, extraData)
    local skinInfo = Information:GetAsset(assetName)

    if skinInfo and skinInfo.CopyPlayerAppearance then
        local unitName = extraData.Unit
        local sourceModel = unitName and getGenericModel(unitName, extraData) or skinModel
        local extraData = extraData or {}
        local owner = extraData.Owner or Players.LocalPlayer
        local userId = owner.UserId

        local success, result = pcall(getPlayerModel, userId, sourceModel)
        if success then
            return result
        else
            warn(result)
        end
    end
    return skinModel
end

local function getUnitModel(assetName: string?, extraData: {}?, assetType): Model?
    local extraData = extraData or {}
    local skinName = extraData.Skin

    local extraData = TableUtils.Merge(extraData, { Unit = assetName })
    local skinModel = skinName and getSkinModel(skinName, extraData, assetType)
    if skinModel then
        return skinModel
    end

    return getGenericModel(assetName, extraData, assetType)
end

local Loaders = {
    Unit = getUnitModel,
    Skin = getSkinModel,
    Emote = function(assetName, extraData, assetType)
        -- Use the retained/downloaded editor path in UI Labs too.
        return AssetLoader:GetAsset(assetName, extraData, assetType)
    end,
    Enemy = getAsset,
    Payload = getAsset,
    UI = getAsset,
    Default = getGenericModel
}

function AssetLoader:GetAssetModel(
    assetName: string?,
    extraData: {}?,
    assetType: string?,
    representation: string?
): Instance?
    local assetType = assetType or Information:GetAssetType(assetName)
    local requestKey = ViewportAssetManifest.GetRequestKey(assetName, assetType, representation, extraData)
    if requestKey then
        local viewportModel = getViewportModel(assetName, assetType, requestKey)
        if viewportModel then
            return viewportModel
        end
    end

    local loader = Loaders[assetType] or Loaders.Default
    return loader(assetName, extraData, assetType)
end

function AssetLoader:GetEnemyModel(assetName: string?, ...): Instance?
    return Loaders.Enemy(assetName, nil, "Enemy")
end

function AssetLoader:GetUIAsset(assetName: string?): ModuleScript?
    return Loaders.UI(`UI_{assetName}`, nil, "UI")
end

function AssetLoader:GetMapModel(mapName: string, ...): Instance?
    local mapModel = ServerAssetDirectories.Maps:FindFirstChild(mapName)
    local mapAssetId = AssetList:GetAssetIdFromName(mapName)

    if not mapModel and mapAssetId then
        mapModel = Utils:TryDownloadAsset(mapAssetId, true)
    end

    return mapModel
end

function AssetLoader:GetAsset(assetName: string?, extraData: {}?, assetType: string?): Folder?
    -- UI Labs can use retained local assets, including mounts without an upload entry.
    if not RunService:IsRunning() then
        local resolvedType = assetType or Information:GetAssetType(assetName)
        local directory = ServerAssetDirectories[resolvedType]
        local retained = directory and directory:FindFirstChild(assetName, true)
        if retained then
            return retained
        end
        local assetId = AssetList:GetAssetIdFromName(assetName)
        if not assetId then
            return
        end

        return Utils:TryDownloadAsset(assetId, true, 1)
    end
    return getAsset(assetName, extraData, assetType)
end

function AssetLoader:GetVFXAsset(assetName: string?, skillName: string?): ModuleScript?
    local loadedAsset = Nodes.GET_LOADED_VFX_ASSET:InvokeSelf(assetName, skillName)
    if not loadedAsset then
        local fetchKey = `{assetName}{skillName}VFX`
        if not fetchingAssets[fetchKey] then
            fetchingAssets[fetchKey] = true

            task.spawn(function()
                local requestSignal = Nodes.REQUEST_UNIT_VFX:Request(assetName, skillName)
                requestSignal:Timeout(999)

                local success = requestSignal:Wait()
                if success then
                    loadedAsset = waitForVFXAssetReceived(assetName, skillName)
                end

                fetchedSignal:Fire(fetchKey, loadedAsset)
                fetchingAssets[fetchKey] = nil
            end)
        end

        local fetchedName, fetchedAsset
        repeat
            fetchedName, fetchedAsset = fetchedSignal:Wait()
        until fetchedName == fetchKey
        loadedAsset = fetchedAsset
    end
    return loadedAsset
end

Players.PlayerRemoving:Connect(function(player: Player)
    local userId = player.UserId
    if cachedPlayerModels[userId] then
        for _, cachedModel in cachedPlayerModels[userId] do
            cachedModel:Destroy()
        end
        table.clear(cachedPlayerModels[userId])
        cachedPlayerModels[userId] = nil
    end
end)

return AssetLoader
