local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local EnemyAnimations = Assets:WaitForChild("Animations"):WaitForChild("EnemyAnimations")
local EnemyTargetBounds = require(ReplicatedStorage.Shared.EnemyTargetBounds)
local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local Utils = require(Shared:WaitForChild("Utils"))
local CthulhuIdle = require(script.CthulhuIdle)
local Camera = game.Workspace.CurrentCamera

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

local function isVisible(enemyModel: Model)
    local primaryPart = enemyModel.PrimaryPart
    if not primaryPart then
        return false
    end

    local screenPoint, onScreen = Camera:WorldToViewportPoint(primaryPart.Position)
    if not onScreen then
        return false
    end

    return true
end

local function playWalkAnimation(enemyModel, replicaData)
    -- This stationary boss owns a match-clock idle, separate from movement speed.
    if enemyModel:GetAttribute("CthulhuPresentation") == true then
        if enemyModel:GetAttribute("CthulhuIdleActive") ~= true then
            for _, bone in enemyModel:GetDescendants() do
                if bone:IsA("Bone") and bone:GetAttribute("CthulhuRestTransform") then
                    bone.Transform = bone:GetAttribute("CthulhuRestTransform")
                end
            end
        end
        return nil
    end
    -- Suppressed modifiers don't count (Stationary is never suppressed)
    local activeModifiers = EnemyUtils:GetActiveModifiers(replicaData)
    local isSprinter = EnemyUtils:IsType(activeModifiers, "Sprinter")
    local isStationary = EnemyUtils:IsType(activeModifiers, "Stationary")

    local animationName = replicaData.WalkAnimationName or "Walk"
    local walkAnimation = EnemyUtils:GetAnimation(enemyModel, "Walk", true) or EnemyAnimations.Walk

    if isStationary then
        walkAnimation = EnemyUtils:GetAnimation(enemyModel, "Stun", true) or walkAnimation
    elseif isSprinter then
        walkAnimation = EnemyUtils:GetAnimation(enemyModel, "Run", true) or walkAnimation
    else
        walkAnimation = EnemyUtils:GetAnimation(enemyModel, animationName, true) or walkAnimation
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

local function getCurrentCFrame(replica, enemyModel, progressOverride: number?)
    local replicaData = replica.Data
    local enemyId = tostring(replica.Id)
    local isReversed = EnemyUtils:IsReversed(replicaData)
    local pathIndex = replicaData.PathIndex
    local currentWaypoint = replicaData.WaypointIndex
    local forcedCFrame = replicaData.ForcedCFrame
    local mapId = replicaData.MapID

    local initialProgress = 0
    if progressOverride then
        initialProgress = progressOverride
    elseif not activeEnemies[enemyId] then
        initialProgress = replicaData.PathProgress or 0
    end

    local goalCFrame = forcedCFrame
        or EnemyUtils:GetModelCFrame(enemyModel, mapId, pathIndex, currentWaypoint, initialProgress, isReversed)

    return goalCFrame
end

local function updatePosition(replica, enemyModel, mapId, pathProgress, forceUpdate)
    local replicaData = replica.Data
    local enemyId = tostring(replica.Id)
    local isReversed = EnemyUtils:IsReversed(replicaData)

    if not replicaData then
        return
    end
    local pathIndex = replicaData.PathIndex
    local currentWaypoint = replicaData.WaypointIndex
    local forcedCFrame = replicaData.ForcedCFrame

    if forcedCFrame then
        return
    end
    if replicaData.Finished then
        return
    end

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

local function forceUpdate(replica, enemyModel, progressOverride: number?)
    local initialCFrame = getCurrentCFrame(replica, enemyModel, progressOverride)

    -- if initialCFrame == CFrame.new() then toUpdate[tostring(replica.Id)] = nil return
    -- end

    local pivot = enemyModel:GetPivot()
    local enemyId = tostring(replica.Id)
    local oldRotation = CFrame.Angles(pivot:ToEulerAnglesXYZ())
    local goalCFrame = CFrame.new(initialCFrame.Position) * oldRotation

    enemyModel:PivotTo(goalCFrame)
    toUpdate[enemyId] = nil
end

local function buildEnemyModel(replica: ReplicaClient.Replica)
    if not replica or not next(replica) then
        return
    end
    if not replica.Data or not next(replica.Data) then
        return
    end
    local replicaData = replica.Data
    local enemyId = tostring(replica.Id)
    local enemyModel = EnemyUtils:BuildEnemyClient(replicaData)

    if not next(replica) then
        enemyModel:Destroy()
        return
    end

    enemyModel:SetAttribute("EnemyID", enemyId)
    local mapId = replicaData.MapID
    local pathIndex = replicaData.PathIndex
    local currentWaypoint = replicaData.WaypointIndex

    local initialProgress = replicaData.PathProgress or 0

    local initialCFrame = replicaData.ForcedCFrame
        or EnemyUtils:GetModelCFrame(enemyModel, mapId, pathIndex, currentWaypoint, initialProgress)
    -- print(initialCFrame)

    enemyModel.PrimaryPart.CFrame = initialCFrame
    enemyModel.Parent = workspace.Enemies
    local currentAnimation = playWalkAnimation(enemyModel, replicaData)
    local currentIdle = CthulhuIdle.new(enemyModel, replica)

    updatePosition(replica, enemyModel, mapId, ALMOST_ONE)

    replica.Maid:Add(replica:OnSet({ "ModelName" }, function()
        local newModel = EnemyUtils:BuildEnemyClient(replicaData)

        -- Same yield race as the initial build: the replica may have been destroyed while
        -- the new model's asset was being fetched.
        if not next(replica) then
            newModel:Destroy()
            return
        end

        newModel:PivotTo(enemyModel:GetPivot())
        newModel.Parent = workspace.Enemies

        -- Play Animation
        if currentAnimation then
            currentAnimation:Destroy()
            currentAnimation = nil
        end
        if currentIdle then
            currentIdle:Destroy()
        end
        currentAnimation = playWalkAnimation(newModel, replicaData)
        currentIdle = CthulhuIdle.new(newModel, replica)

        -- Send model loaded event again
        Nodes.CLIENT_ENEMY_MODEL_LOADED:FireSelf(newModel, replica)

        -- replce model in current update
        if toUpdate[enemyId] then
            toUpdate[enemyId].Model = newModel
        end

        -- Start updating
        updatePosition(replica, newModel, mapId, ALMOST_ONE)

        -- Set active model
        activeEnemyModels[enemyId] = newModel

        enemyModel:Destroy()
        enemyModel = newModel
    end))

    replica.Maid:Add(replica:OnSet({ "WaypointIndex" }, function()
        forceUpdate(replica, enemyModel)
        updatePosition(replica, enemyModel, mapId, ALMOST_ONE)
    end))

    -- Server-side teleport (e.g. Hypnosis expiry): snap to the exact path progress.
    replica.Maid:Add(replica:OnSet({ "PathProgress" }, function(newProgress)
        forceUpdate(replica, enemyModel, newProgress or 0)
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
            currentAnimation:Destroy()
            currentAnimation = nil
        end
        currentAnimation = playWalkAnimation(enemyModel, replicaData)
    end))

    -- A suppressed Sprinter walks instead of running; only Sprinter's choice can change
    replica.Maid:Add(replica:OnSet({ "ModifiersSuppressed" }, function()
        if not EnemyUtils:IsType(replicaData.Modifiers, "Sprinter") then
            return
        end
        if currentAnimation then
            currentAnimation:Destroy()
            currentAnimation = nil
        end
        currentAnimation = playWalkAnimation(enemyModel, replicaData)
    end))

    replica.Maid:Add(replica:OnSet({ "WalkAnimationSpeed" }, function(newSpeed)
        if currentAnimation then
            currentAnimation:AdjustSpeed(newSpeed)
        end
    end))

    replica.Maid:Add(function()
        activeEnemies[enemyId] = nil
        toUpdate[enemyId] = nil
        if currentAnimation then
            currentAnimation:Destroy()
        end
        if currentIdle then
            currentIdle:Destroy()
        end
    end)

    replicaData.Progress = 0
    activeEnemies[enemyId] = replica
    activeEnemyModels[enemyId] = enemyModel
    enemyModel.Destroying:Once(function()
        activeEnemyModels[enemyId] = nil
    end)

    Nodes.CLIENT_ENEMY_MODEL_LOADED:FireSelf(enemyModel, replica)
end

-- Wave spawns arrive as one creation packet; building every enemy model (asset clone +
-- rig scans + animation load) inside that single frame caused the 100-300ms hitches at
-- wave start seen in the microprofiler. Queue the builds and spend a bounded time budget
-- per frame instead: replication and enemy data flow immediately, and the models appear
-- over the following frames as they are built. Enemies destroyed before their turn are
-- skipped via queuedBuilds.
local BUILD_BUDGET_PER_FRAME = 0.003 -- seconds of model building per frame

local buildQueue = {} -- FIFO of replicas awaiting a model build
local buildQueueHead = 1
local buildQueueTail = 0
local queuedBuilds = {} -- [replica] = true while waiting

ReplicaClient.OnNew("GameSpawnedEnemy", function(replica: ReplicaClient.Replica)
    if not replica or not replica.Data or not next(replica.Data) then
        return
    end

    buildQueueTail += 1
    buildQueue[buildQueueTail] = replica
    queuedBuilds[replica] = true

    replica.Maid:Add(function()
        queuedBuilds[replica] = nil
    end)
end)

RunService.Heartbeat:Connect(function()
    if buildQueueHead > buildQueueTail then
        return
    end

    local deadline = os.clock() + BUILD_BUDGET_PER_FRAME

    while buildQueueHead <= buildQueueTail do
        local replica = buildQueue[buildQueueHead]
        buildQueue[buildQueueHead] = nil
        buildQueueHead += 1

        if queuedBuilds[replica] then
            queuedBuilds[replica] = nil
            buildEnemyModel(replica)
        end

        if os.clock() >= deadline then
            break
        end
    end

    if buildQueueHead > buildQueueTail then
        buildQueueHead = 1
        buildQueueTail = 0
    end
end)

RunService:BindToRenderStep("EnemyMovement", Enum.RenderPriority.Camera.Value + 1, function()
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

-- EXPEREMENTAL stop enemies from rendering
local function setVisible(model: Model, state: boolean)
    for _, d in model:GetDescendants() do
        if d:IsA("BasePart") then
            d.LocalTransparencyModifier = state and 0 or 1
            d.CastShadow = state
        end
    end
end

-- RunService.Heartbeat:Connect(function() if not activeEnemies or not next(activeEnemies)
-- then return end

--  for _, enemyModel: Model in activeEnemyModels do if not isVisible(enemyModel) then
--  setVisible(enemyModel, false) continue end setVisible(enemyModel, true) end end)

Nodes.PLAY_ANIMATION_CLIENT:Connect(function(...)
    Utils:PlayAnimation(...)
end)

Nodes.STOP_ALL_ANIMATIONS_CLIENT:Connect(function(...)
    Utils:StopAllAnimations(...)
end)

Nodes.CLEAR_ENEMY_CACHE:Connect(function(mapId: string)
    EnemyUtils:ClearMapCachedValues(mapId)
end)

Nodes.GET_ENEMY_MODEL:Connect(function(enemyId: string)
    return activeEnemyModels[enemyId]
end)

Nodes.GET_ENEMY_INFO:Connect(function(enemyId: string)
    return activeEnemies[enemyId] and activeEnemies[enemyId].Data
end)

Nodes.GET_ENEMY_INFOS:Connect(function(enemyIds: { string })
    local result = {}

    for _, enemyId in enemyIds do
        local enemyReplica = activeEnemies[enemyId]
        if not enemyReplica then
            continue
        end
        result[enemyId] = enemyReplica.Data
    end

    return result
end)

Nodes.GET_ENEMY_REPLICA_CLIENT:Connect(function(enemyId: string)
    return activeEnemies[enemyId]
end)

Nodes.GET_ENEMY_POSITION:Connect(getEnemyPosition)
Nodes.GET_ENEMY_CFRAME:Connect(getEnemyCFrame)

Nodes.GET_ACTIVE_ENEMIES:Connect(function()
    return activeEnemies
end)

Nodes.GET_ENEMY_GOAL_CFRAME:Connect(function(enemyId: string)
    local updateData = toUpdate[enemyId]
    return updateData and updateData.GoalPos
end)

Nodes.GET_ENEMY_TRAVELED_DISTANCE:Connect(function(enemyId: string)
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

local function getArrayOfEnemyModels(baseParts: { BasePart }): { [Model]: CFrame }
    local result = {}
    for _, part in baseParts do
        local enemyId = part.Parent and part.Parent:GetAttribute("EnemyID")
        if enemyId and not result[enemyId] then
            result[enemyId] = part.Parent:GetPivot()
        end
    end
    return result
end

-- Iterating the tracked enemy models directly is far cheaper than the old
-- CollectionService:GetTagged("Enemy") + GetPartBoundsInRadius physics query, which
-- allocated a full tag list on every call. Units query this at ~10 Hz each, so this path
-- is one of the hottest in the game. Downstream consumers (HitboxFunctions) use the same
-- optional target volume as this candidate filter. Ordinary enemies retain the existing
-- center-distance check.
Nodes.GET_ENEMY_CFRAMES:Connect(function(params: {}?): ({ [string]: CFrame }, { [string]: EnemyTargetBounds.Bounds }?)
    local params = params or {}
    local range = params.Range
    local originCFrame = params.OriginCFrame
    local cframes = {}
    local targetBounds

    if range and originCFrame then
        local originPosition = originCFrame.Position

        for enemyId, model in activeEnemyModels do
            local enemyReplica = activeEnemies[enemyId]
            if not enemyReplica or enemyReplica.Data.Untargetable then
                continue
            end

            local primaryPart = model.PrimaryPart
            local pivot = if primaryPart then primaryPart.CFrame else model:GetPivot()
            local bounds = enemyReplica.Data.TargetBounds
                and EnemyTargetBounds.FromReplica(enemyReplica.Data, pivot, true)
            if bounds then
                if not EnemyTargetBounds.InRadius(bounds, originPosition, range) then
                    continue
                end
            elseif (pivot.Position - originPosition).Magnitude > range then
                continue
            end

            cframes[enemyId] = pivot
            if bounds then
                targetBounds = targetBounds or {}
                targetBounds[enemyId] = bounds
            end
        end
    else
        for enemyId, model in activeEnemyModels do
            local enemyReplica = activeEnemies[enemyId]
            if not enemyReplica or enemyReplica.Data.Untargetable then
                continue
            end

            local primaryPart = model.PrimaryPart
            local pivot = if primaryPart then primaryPart.CFrame else model:GetPivot()
            cframes[enemyId] = pivot
            local bounds = enemyReplica.Data.TargetBounds
                and EnemyTargetBounds.FromReplica(enemyReplica.Data, pivot, true)
            if bounds then
                targetBounds = targetBounds or {}
                targetBounds[enemyId] = bounds
            end
        end
    end
    return cframes, targetBounds
end)
