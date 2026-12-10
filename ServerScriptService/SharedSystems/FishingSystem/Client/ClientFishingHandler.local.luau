local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local BaseFishingRod = require(ReplicatedStorage.Shared.Information.FishingRodInfo.BaseFishingRod)
local ItemUtils = require(Shared:WaitForChild("ItemUtils"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Types = require(Shared:WaitForChild("Types"))
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

local maid = Maid.new()
local camera = workspace.CurrentCamera
local localPlayer = Players.LocalPlayer
local mouse = localPlayer:GetMouse()

local currentRod: BaseFishingRod.Class?
local equippedRodId: Types.FishingRodID
local lastCastPosition: Vector3?

local movementCleanup: (() -> ())? = nil
local currentStage: string? = nil
local pendingStage: string? = nil
local pendingPreviousStage: string? = nil

local isNearWater: boolean = false
local isActive = false
local isHolding = false
local holdStartTime: number? = nil
local windTrack: AnimationTrack? = nil

local ACTIVE_CHECK_INTERVAL = 1

local rodClassCache = {}
local remoteRods: { [Player]: any } = {}

local function destroyRemoteRod(otherPlayer: Player)
    local rod = remoteRods[otherPlayer]
    if rod then
        rod:Destroy()
        remoteRods[otherPlayer] = nil
    end
end

local function getEquippedRodAssetName(): string?
    if not equippedRodId then
        return
    end
    return Nodes.GET_DATA_VALUE:InvokeSelf({ "FishingRodData", equippedRodId, "Asset" })
end

local function getRodClass(assetFolder: Folder): {}
    if rodClassCache[assetFolder] then
        return rodClassCache[assetFolder]
    end

    local rodClass = BaseFishingRod
    local classModule = assetFolder:FindFirstChild("RodClass")

    if classModule and classModule:IsA("ModuleScript") then
        local success, result = pcall(require, classModule)
        if success then
            rodClass = result
        else
            warn(`Failed to load RodClass for {assetFolder.Name}:`, result)
        end
    end

    rodClassCache[assetFolder] = rodClass
    return rodClass
end

local function getInventoryEquippedRodId(): Types.FishingRodID?
    local fishingRodData = Nodes.GET_DATA_VALUE:InvokeSelf({ "FishingRodData" })
    if not fishingRodData then
        return
    end

    for fishingRodId, rodData in fishingRodData do
        if rodData.Equipped then
            return fishingRodId
        end
    end
end

local function setEquippedRod(rodId: Types.FishingRodID?)
    equippedRodId = rodId
    if currentRod then
        currentRod:Destroy()
        currentRod = nil
    end

    local character = localPlayer.Character
    if not rodId or not character then
        return
    end

    local rodModel = character:FindFirstChild(rodId)
    local assetName = getEquippedRodAssetName()
    local assetFolder = assetName and AssetLoader:GetAsset(assetName, nil, "FishingRod")

    if not rodModel or not assetFolder then
        return
    end

    local animationsFolder = rodModel:FindFirstChild("Animations")
    if animationsFolder then
        ContentProvider:PreloadAsync(animationsFolder:GetChildren())
    end

    local rodClass = getRodClass(assetFolder)
    currentRod = rodClass.new(character, rodModel, assetFolder)

    if pendingStage then
        local stage, previousStage = pendingStage, pendingPreviousStage
        pendingStage = nil
        pendingPreviousStage = nil
        currentRod:OnStageChanged(stage, previousStage, lastCastPosition)
    end
end

local function updatePlayerMovement(stage: string?)
    if movementCleanup then
        movementCleanup()
        movementCleanup = nil
    end

    local character = localPlayer.Character
    if stage == "Waiting" or stage == "Reeling" then
        movementCleanup = Utils:DisableMovement({ "Sprint", "Dash", "InteractPrompt" })
    end
end

local function setStage(stage: string?, previousStage: string?, fishingState: Types.FishingState)
    currentStage = stage
    Nodes.CLIENT_FISHING_STATE:Set(stage)

    if currentRod then
        currentRod:OnStageChanged(stage, previousStage, lastCastPosition)
    else
        pendingStage = stage
        pendingPreviousStage = previousStage
    end

    updatePlayerMovement(stage)

    if stage == "Reeling" then
        -- Start the minigame stuff
        local parameters: Types.FishingParameters = fishingState and fishingState.Parameters or {}
        -- print(`Fishing Parameters: `, parameters)

        if parameters.SkipMinigame then
            Nodes.FISHING_RESULT:FireServer(true)
            return
        end

        Nodes.CLOSE_ALL_MENUS:FireSelf()
        Nodes.FISHING_START_MINIGAME:InvokeSelf(parameters, function(result: boolean)
            Nodes.FISHING_RESULT:FireServer(result)
        end)
    end
end

-- testing local function tryCastingRod(holdDuration: number?): (boolean, string) local
-- hit = mouse.Hit if not hit then return false, `Could not find water source!` end

--  local head = localPlayer.Character and localPlayer.Character:FindFirstChild("Head") if
--  not head then return false, `Can't fish without being alive!` end

--  local waterResult = ItemUtils:RaycastToWater(camera.CFrame.Position, hit.Position) or
--  ItemUtils:RaycastToWater(head.Position, hit.Position) if not waterResult then return
--  false, `Could not find water source!` end

--  lastCastPosition = waterResult.Position
--  Nodes.FISH_CAST_REEL:FireServer(waterResult.Position, holdDuration) return true end

local MOUSE_RAY_DISTANCE = 1000
local castIgnoreList: { Instance } = {}
local castRaycastParams = RaycastParams.new()
castRaycastParams.ExcludeInstances = UnitUtils:GetRaycastIgnoreList()

local function getMouseHitPosition(): Vector3
    local ray = camera:ScreenPointToRay(mouse.X, mouse.Y)

    local filter = table.clone(castIgnoreList)
    if localPlayer.Character then
        table.insert(filter, localPlayer.Character)
    end
    castRaycastParams.FilterDescendantsInstances = filter

    local result = workspace:Raycast(ray.Origin, ray.Direction * MOUSE_RAY_DISTANCE, castRaycastParams)
    return if result then result.Position else ray.Origin + ray.Direction * MOUSE_RAY_DISTANCE
end

local function tryCastingRod(holdDuration: number?): (boolean, string?)
    local head = localPlayer.Character and localPlayer.Character:FindFirstChild("Head")
    if not head then
        return false, `Can't fish without being alive!`
    end

    local hitPosition = getMouseHitPosition()
    if not hitPosition then
        return false, `Unable to cast here!`
    end

    local waterResult = ItemUtils:RaycastToWater(camera.CFrame.Position, hitPosition)
        or ItemUtils:RaycastToWater(head.Position, hitPosition)
    if not waterResult then
        return false, `Could not find water source!`
    end

    lastCastPosition = waterResult.Position
    Nodes.FISH_CAST_REEL:FireServer(waterResult.Position, holdDuration)
    return true
end

local function canStartHold(): (boolean, string?)
    if isHolding then
        return false
    end
    if equippedRodId == nil then
        return false, `No equipped rod detected, try to re-equip!`
    end
    if currentStage and currentStage ~= "Idle" then
        print(`Current Stage is not Idle! - {currentStage}`)
        return false
    end
    return true
end

local function startHold()
    local canHold, reason = canStartHold()
    if not canHold then
        if reason then
            Nodes.CLIENT_WARN:FireSelf(reason)
        end
        return
    end

    isHolding = true
    holdStartTime = os.clock()

    if currentRod then
        movementCleanup = Utils:DisableMovement({ "Sprint", "Dash", "InteractPrompt" })
        windTrack = currentRod:PlayStageAnimation("Wind", Enum.AnimationPriority.Action4)
    end
end

local function releaseHold()
    if not isHolding then
        return
    end
    isHolding = false

    if windTrack then
        windTrack:Stop()
        windTrack = nil
    end

    updatePlayerMovement(currentStage)

    local holdDuration = holdStartTime and (os.clock() - holdStartTime) or 0
    holdStartTime = nil

    local success, reason = tryCastingRod(holdDuration)
    if not success then
        print(reason)
    end
end

local function setActive(active: boolean)
    if active == isActive then
        return
    end
    isActive = active
    Nodes.FISHING_ACTIVE:Set(active)
    Nodes.FISHING_ACTIVE_CHANGED:FireSelf(active)
end

local function setNearWater(nearWater: boolean)
    if nearWater == isNearWater then
        return
    end
    isNearWater = nearWater
    Nodes.IS_NEAR_WATER:Set(nearWater)
end

local function updateActiveState()
    local character = localPlayer.Character
    if not character then
        setNearWater(false)
        setActive(false)
        return
    end

    setNearWater(ItemUtils:IsPlayerNearWater(localPlayer))

    -- if localPlayer.UserId ~= 2446781379 then return end -- remove this latr

    -- isNearWater = ItemUtils:IsPlayerNearWater(localPlayer)

    -- if isNearWater and not currentRod then local requestSignal =
    -- Nodes.FISH_EQUIP:Request() requestSignal:Timeout(1) local success =
    -- requestSignal:Wait() setActive(success == true and currentRod ~= nil) return end

    -- if not isNearWater and currentRod then local requestSignal =
    -- Nodes.FISH_UNEQUIP:Request() requestSignal:Timeout(1) requestSignal:Wait()
    -- setActive(false) return end

    -- setActive(isNearWater and currentRod ~= nil)
end

maid:Add(task.spawn(function()
    while true do
        task.wait(ACTIVE_CHECK_INTERVAL)
        updateActiveState()
    end
end))

Nodes.BIND_INPUT_BEGAN:InvokeSelf("FishInput", function()
    if not isActive then
        return
    end
    startHold()
end)

Nodes.BIND_INPUT_ENDED:InvokeSelf("FishInput", function()
    releaseHold()
end)

maid:Add(localPlayer.CharacterAdded:Connect(function(character)
    if movementCleanup then
        movementCleanup()
        movementCleanup = nil
    end

    if isHolding then
        isHolding = false
        holdStartTime = nil
        windTrack = nil
    end

    if equippedRodId then
        setEquippedRod(equippedRodId)
    end
    setActive(equippedRodId ~= nil)
end))

Nodes.FISHING_VISUAL_STAGE_CHANGED:Connect(function(
    otherPlayer: Player,
    stage: string,
    castPosition: Vector3?,
    fishingRodId: string?,
    assetName: string?
)
    if otherPlayer == localPlayer then
        return
    end

    if stage == "Idle" or not stage then
        destroyRemoteRod(otherPlayer)
        return
    end

    local rod = remoteRods[otherPlayer]
    if not rod and stage == "Waiting" then
        local character = otherPlayer.Character
        if not character or not fishingRodId or not assetName then
            return
        end

        local rodModel = character:FindFirstChild(fishingRodId)
        local assetFolder = AssetLoader:GetAsset(assetName, nil, "FishingRod")
        if not rodModel or not assetFolder then
            return
        end

        rod = getRodClass(assetFolder).new(character, rodModel, assetFolder)
        remoteRods[otherPlayer] = rod
    end

    if rod then
        rod:OnStageChanged(stage, nil, castPosition)
    end
end)
Players.PlayerRemoving:Connect(destroyRemoteRod)

Nodes.FISHING_STATE_CHANGED:Connect(function(fishingState: Types.FishingState?, path: {}, newValue: any, oldValue: any)
    if path[2] == "EquippedRodId" then
        setEquippedRod(newValue)
        setActive(newValue ~= nil)
    end

    if path[2] == "Stage" then
        setStage(newValue, oldValue, fishingState)
    end
end)

Nodes.FISHING_TOGGLE_ROD:Connect(function()
    local isUnequip = equippedRodId ~= nil
    local node = if isUnequip then Nodes.FISH_UNEQUIP else Nodes.FISH_EQUIP
    local inventoryRodId = if isUnequip then nil else getInventoryEquippedRodId()

    local requestSignal = node:Request()
    requestSignal:Timeout(1)
    local result = requestSignal:Wait()
    if result then
        local expectedRodId = if isUnequip then nil else inventoryRodId
        setEquippedRod(expectedRodId)
        setActive(expectedRodId ~= nil)
    end
end)

Nodes.FISHING_IS_REELING:Connect(function()
    return currentStage == "Reeling"
end)
