local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local EnemyAnimations = Assets:WaitForChild("Animations"):WaitForChild("EnemyAnimations")
local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

local ALMOST_ONE = 1 - 1e-3
local LAST_UPDATE_TIME = os.clock()

local activeEnemies = {}
local activeEnemyModels = {}

local toUpdate = table.create(500)
local partsToMove = table.create(500)
local cframesToMove = table.create(500)

local _boundingBoxParams = OverlapParams.new()

local function getWalkAnimationSpeed(Speed: number, enemyModel: Model): number
    local baseSpeed = 5
    local baseMultiplier = 1.35

    local maxMulti = 1.5
    local minMulti = 1

    local speed = Speed
    local animSpeedMulti = math.clamp((speed / baseSpeed) * baseMultiplier, minMulti, maxMulti)
    local walkAnimSpeedMulti = enemyModel:GetAttribute("WalkAnimationSpeed") or 1

    return animSpeedMulti * walkAnimSpeedMulti
end

local function getUpdateRate()
    local enemyCount = Utils:GetDictLength(activeEnemies)
    if enemyCount >= 200 then
        return 1 / 30
    elseif enemyCount >= 100 then
        return 1 / 40
    else
        return 1 / 60
    end
end

local function getRunAnimationSpeed(Speed: number): number
    return 1
end

local function playWalkAnimation(enemyModel, replicaData)
    local isSprinter = EnemyUtils:IsType(replicaData.Modifiers, "Sprinter")
    local isStationary = EnemyUtils:IsType(replicaData.Modifiers, "Stationary")
    local animationName = replicaData.WalkAnimationName or "Walk"
    local walkAnimation = EnemyUtils:GetAnimation(enemyModel, "Walk") or EnemyAnimations.Walk

    if isStationary then
        walkAnimation = EnemyUtils:GetAnimation(enemyModel, "Stun") or walkAnimation
    elseif isSprinter then
        walkAnimation = EnemyUtils:GetAnimation(enemyModel, "Run") or walkAnimation
    else
        walkAnimation = EnemyUtils:GetAnimation(enemyModel, animationName) or walkAnimation
    end

    local animationTrack = Utils:PlayAnimation(enemyModel, walkAnimation, Enum.AnimationPriority.Action, true)
    local speed = replicaData.Speed
    local speedScale = replicaData.WalkAnimationSpeed

    if isSprinter then
        local scale = getRunAnimationSpeed(speed, enemyModel)
        animationTrack:AdjustSpeed(speedScale or scale)
    else
        local scale = getWalkAnimationSpeed(speed, enemyModel)
        animationTrack:AdjustSpeed(speedScale or scale)
    end

    return animationTrack
end

local function getEnemyCFrame(enemyId: string)
    local model = activeEnemyModels[enemyId]
    return model and model.PrimaryPart.CFrame
end

local function getEnemyPosition(enemyId: string)
    local model = activeEnemyModels[enemyId]
    return model and model.PrimaryPart.Position
end

local function getCurrentPosition(replica, enemyModel)
    local replicaData = replica.Data
    local enemyId = tostring(replica.Id)
    local isReversed = EnemyUtils:IsReversed(replicaData)
    local pathIndex = replicaData.PathIndex
    local currentWaypoint = replicaData.WaypointIndex
    local forcedCFrame = replicaData.ForcedCFrame
    local mapId = replicaData.MapID

    local initialProgress = 0
    if not activeEnemies[enemyId] then
        initialProgress = replicaData.PathProgress or 0
    end

    local goalCFrame = forcedCFrame
        or EnemyUtils:GetModelCFrame(enemyModel, mapId, pathIndex, currentWaypoint, initialProgress, isReversed)

    return goalCFrame
end

local function updatePosition(replica, enemyModel, mapId, pathProgress, forceUpdate)
    local replicaData = replica.Data or {}
    if not next(replicaData) then
        return
    end
    if replicaData.ForcedCFrame then
        return
    end

    local enemyId = tostring(replica.Id)
    local isReversed = EnemyUtils:IsReversed(replicaData)
    local pathIndex = replicaData.PathIndex or 1
    local currentWaypoint = replicaData.WaypointIndex or 1
    local forcedCFrame = replicaData.ForcedCFrame

    local goalCFrame =
        EnemyUtils:GetModelCFrame(enemyModel, mapId, pathIndex, currentWaypoint, pathProgress, isReversed)

    if not goalCFrame then
        toUpdate[enemyId] = nil
        return
    end

    local startPos = enemyModel.PrimaryPart.CFrame
    local goalPos = goalCFrame

    local distance = Utils:GetMagnitude(startPos, goalPos, true)
    local speed = replicaData.Speed
    if speed <= 0 then
        toUpdate[enemyId] = nil
        return
    end
    if distance == 0 then
        enemyModel.PrimaryPart.CFrame = goalPos
        toUpdate[enemyId] = nil
        return
    end
    local travelTime = distance / speed

    toUpdate[enemyId] = {
        Model = enemyModel,
        StartPos = startPos,
        GoalPos = goalPos,
        TravelTime = travelTime,
        StartTime = os.clock(),

        StartRot = startPos.Rotation,
        GoalRot = goalPos.Rotation,

        Progress = pathProgress,
        MapId = mapId,
        Replica = replica,
        ForceUpdate = forceUpdate
    }
end

local function forceUpdate(replica, enemyModel)
    local initialCFrame = getCurrentPosition(replica, enemyModel)
    local pivot = enemyModel:GetPivot()
    local enemyId = tostring(replica.Id)
    local oldRotation = CFrame.Angles(pivot:ToEulerAnglesXYZ())
    local goalCFrame = CFrame.new(initialCFrame.Position) * oldRotation

    enemyModel:PivotTo(goalCFrame)
    toUpdate[enemyId] = nil
end

local function isReplicaValid(replica)
    if not replica or not next(replica) then
        return
    end
    if not replica.Data or not next(replica.Data) then
        return
    end
    return true
end

ReplicaClient.OnNew("GameSpawnedSummon", function(replica: ReplicaClient.Replica)
    if not isReplicaValid(replica) then
        return
    end

    local replicaData = replica.Data
    local enemyModel = EnemyUtils:BuildEnemyClient(replicaData)
    local enemyId = tostring(replica.Id)
    enemyModel:SetAttribute("EnemyID", enemyId)

    if not isReplicaValid(replica) then
        enemyModel:Destroy()
        return
    end

    local mapId = replicaData.MapID
    local pathIndex = replicaData.PathIndex
    local currentWaypoint = replicaData.WaypointIndex

    local initialProgress = replicaData.PathProgress or 0
    local initialCFrame = replicaData.ForcedCFrame
        or EnemyUtils:GetModelCFrame(enemyModel, mapId, pathIndex, currentWaypoint, initialProgress)
    -- print(initialCFrame)

    enemyModel.PrimaryPart.CFrame = initialCFrame
    enemyModel.Parent = workspace.Summons
    local currentAnimation = playWalkAnimation(enemyModel, replicaData)

    updatePosition(replica, enemyModel, mapId, ALMOST_ONE)

    replica.Maid:Add(replica:OnSet({ "WaypointIndex" }, function()
        forceUpdate(replica, enemyModel)
        updatePosition(replica, enemyModel, mapId, ALMOST_ONE)
    end))

    replica.Maid:Add(replica:OnSet({ "Speed" }, function()
        updatePosition(replica, enemyModel, mapId, ALMOST_ONE)
    end))

    replica.Maid:Add(replica:OnSet({ "Reversed" }, function(newValue)
        updatePosition(replica, enemyModel, mapId, ALMOST_ONE)
    end))

    replica.Maid:Add(replica:OnSet({ "WalkAnimationName" }, function()
        if currentAnimation then
            currentAnimation:Stop()
            currentAnimation = nil
        end
        currentAnimation = playWalkAnimation(enemyModel, replicaData)
    end))

    replica.Maid:Add(replica:OnSet({ "WalkAnimationSpeed" }, function(newSpeed)
        currentAnimation:AdjustSpeed(newSpeed)
    end))

    replica.Maid:Add(function()
        activeEnemies[enemyId] = nil
        toUpdate[enemyId] = nil
    end)

    replicaData.Progress = 0
    activeEnemies[enemyId] = replica
    activeEnemyModels[enemyId] = enemyModel

    enemyModel.Destroying:Once(function()
        activeEnemyModels[enemyId] = nil
    end)

    Nodes.CLIENT_SUMMON_MODEL_LOADED:FireSelf(enemyModel, replica)
end)

-- "EnemyMovement" collided with ReplicateEnemyModel's bind of the same name;
-- BindToRenderStep errors on duplicate names, so whichever script loaded second lost its
-- movement loop entirely.
RunService:BindToRenderStep("SummonMovement", Enum.RenderPriority.Camera.Value + 1, function()
    if not next(toUpdate) then
        return
    end

    local now = os.clock()
    local count = 0
    local updateRate = getUpdateRate()
    if now - LAST_UPDATE_TIME < updateRate then
        return
    end

    table.clear(partsToMove)
    table.clear(cframesToMove)

    for enemyId, updateData in toUpdate do
        local enemyModel = updateData.Model
        local elapsed = now - updateData.StartTime
        local alpha = math.min(elapsed / updateData.TravelTime, 1)
        local primaryPart = enemyModel.PrimaryPart

        if alpha >= 1 then
            primaryPart.CFrame = updateData.GoalPos
            toUpdate[enemyId] = nil
            continue
        end

        if updateData.ForceUpdate then
            primaryPart.CFrame = updateData.GoalPos
            toUpdate[enemyId] = nil
            continue
        end

        -- Interpolated position
        local rotationAlpha = math.min(elapsed * 5, 1)
        local interPosition = updateData.StartPos.Position:Lerp(updateData.GoalPos.Position, alpha)
        local newCFrame = CFrame.new(interPosition) * updateData.StartRot:Lerp(updateData.GoalRot, rotationAlpha)

        -- Store results
        count += 1
        partsToMove[count] = primaryPart
        cframesToMove[count] = newCFrame

        updateData.LastPos = interPosition
        updateData.Replica.CFrame = newCFrame
    end

    LAST_UPDATE_TIME = now
    workspace:BulkMoveTo(partsToMove, cframesToMove, Enum.BulkMoveMode.FireCFrameChanged)
end)

-- NODES
Nodes.GET_SUMMON_MODEL:Connect(function(enemyId: string)
    return activeEnemies[enemyId]
end)

Nodes.GET_SUMMON_INFO:Connect(function(enemyId: string)
    return activeEnemies[enemyId] and activeEnemies[enemyId].Data
end)

Nodes.GET_SUMMON_POSITION:Connect(getEnemyPosition)

Nodes.GET_SUMMON_CFRAME:Connect(getEnemyCFrame)

Nodes.GET_SUMMON_GOAL_CFRAME:Connect(function(enemyId: string)
    local updateData = toUpdate[enemyId]
    return updateData and updateData.GoalPos
end)

Nodes.GET_SUMMON_TRAVELED_DISTANCE:Connect(function(enemyId: string)
    local replicaData = activeEnemies[enemyId] and activeEnemies[enemyId].Data
    if replicaData then
        return EnemyUtils:GetDistanceTraveled(
            replicaData.MapID,
            replicaData.PathIndex,
            replicaData.WaypointIndex,
            replicaData.Progress,
            EnemyUtils:IsReversed(replicaData)
        )
    end
end)
