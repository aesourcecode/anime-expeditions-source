local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

local localPlayer = Players.LocalPlayer
local positionUpdateTime = 1 / 10
local targetUpdateTime = 1 / 10
local cooldownDuration = 1 / 10
local targetIds = {}
local targetPositions = {}
local updateCooldowns = {}
local unitMaids = {}

type GroundCacheEntry = {
    Map: Instance?,
    Position: Vector3,
    GroundPosition: Vector3?
}

type GroundCache = { [string]: GroundCacheEntry }

-- One shared render-step iterates every registered unit instead of binding two RunService
-- callbacks per unit; each unit still refreshes at 10 Hz internally.
local registeredUnits: { [Model]: { UpdateTarget: (boolean?) -> (), UpdateTargetPosition: (boolean?, GroundCache?) -> () } } =
    {}

local function getTargetGroundPosition(
    targetId: string?,
    map: Instance?,
    targetPosition: Vector3,
    cache: GroundCache?
): Vector3?
    if not cache or not targetId then
        return Utils:GetPositionOnGround(targetPosition, { map })
    end

    local entry = cache[targetId]
    if entry and entry.Map == map and entry.Position == targetPosition then
        return entry.GroundPosition
    end

    local groundPosition = Utils:GetPositionOnGround(targetPosition, { map })
    cache[targetId] = {
        Map = map,
        Position = targetPosition,
        GroundPosition = groundPosition
    }
    return groundPosition
end

local function getHitboxType(replica: ReplicaClient.Replica)
    return replica.Data and replica.Data.CurrentStats and replica.Data.CurrentStats.HitboxType or "Circle"
end

local function isValidHitboxType(replica: ReplicaClient.Replica): boolean
    local hitboxType = getHitboxType(replica)
    if hitboxType == "Radial" then
        return false
    end
    if hitboxType == "Farm" then
        return false
    end
    return true
end

Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local _gameUnitId = tostring(replica.Id)

    local deferCFrameUpdate = nil
    local prevTargetPosition = nil
    local prevTargetId = nil
    unitMaids[unitModel] = Maid.new()

    local lastTargetUpdate = 0
    local lastPositionUpdate = 0

    local function updateTarget(forceUpdate: boolean?)
        if not isValidHitboxType(replica) then
            return
        end

        local now = os.clock()
        local shouldUpdate = forceUpdate or now - lastTargetUpdate >= targetUpdateTime

        if replicaData.TargetID then
            targetIds[unitModel] = replicaData.TargetID
        elseif not replicaData.TargetPosition and shouldUpdate then
            local unitName = replicaData.UnitData.Asset
            local currentUpgrade = replicaData.Upgrade
            local baseStats = UnitUtils:GetUpgradeStats(unitName, currentUpgrade)
            local currentStats = replicaData.CurrentStats
            local currentRange = UnitUtils:GetStat("TargetRange", currentStats, baseStats)
                or UnitUtils:GetStat("Range", currentStats, baseStats)
                or 0

            lastTargetUpdate = now
            targetIds[unitModel] =
                UnitUtils:FindTargetID(replicaData.TargetPriority, replicaData.CFrame, currentRange, replicaData.GameID)

            if prevTargetId ~= targetIds[unitModel] then
                Nodes.UNIT_TARGET_ID_CHANGED_CLIENT:FireSelf(unitModel, targetIds[unitModel], forceUpdate)
            end
        end
        prevTargetId = targetIds[unitModel]
    end

    local function updateTargetPosition(forceUpdate: boolean?, groundCache: GroundCache?)
        if not isValidHitboxType(replica) then
            return
        end

        local now = os.clock()
        local shouldUpdate = forceUpdate or now - lastPositionUpdate >= positionUpdateTime

        if replicaData.TargetPosition then
            targetPositions[unitModel] = replicaData.TargetPosition
            shouldUpdate = true
        elseif shouldUpdate then
            local map = Nodes.GET_MAP:InvokeSelf(replicaData.MapID)
            local targetId = targetIds[unitModel]
            local targetPosition = UnitUtils:GetTargetPosition(targetId)
            local groundPosition = targetPosition
                and getTargetGroundPosition(targetId, map, targetPosition, if forceUpdate then nil else groundCache)

            if groundPosition then
                targetPositions[unitModel] = groundPosition
            end
            lastPositionUpdate = now
        end

        if shouldUpdate and targetPositions[unitModel] and prevTargetPosition ~= targetPositions[unitModel] then
            Nodes.UNIT_TARGET_POSITION_CHANGED_CLIENT:FireSelf(
                replica,
                unitModel,
                targetPositions[unitModel],
                forceUpdate
            )
        end
        prevTargetPosition = targetPositions[unitModel]
    end

    registeredUnits[unitModel] = {
        UpdateTarget = updateTarget,
        UpdateTargetPosition = updateTargetPosition
    }

    replica:OnSet({ "CFrame" }, function(newCFrame)
        local owner = replica.Data and replica.Data.Owner
        if owner ~= localPlayer and not Nodes.GET_SETTING_VALUE:InvokeSelf("OtherUnitsEnabled") then
            return
        end

        if deferCFrameUpdate then
            pcall(task.cancel, deferCFrameUpdate)
            deferCFrameUpdate = nil
        end

        deferCFrameUpdate = task.defer(function()
            local unitMaid = unitMaids[unitModel]
            if unitMaid then
                unitMaid:Destroy()
            end

            updateCooldowns[unitModel] = tick()
            unitModel:PivotTo(newCFrame)

            -- reset AOE to unit's new position immediately
            prevTargetPosition = nil
            targetPositions[unitModel] = nil
            targetIds[unitModel] = nil

            Nodes.UNIT_TARGET_POSITION_CHANGED_CLIENT:FireSelf(replica, unitModel, newCFrame.Position, true)

            updateTarget(true)
            updateTargetPosition(true)
            deferCFrameUpdate = nil
        end)
    end)

    -- Rotation is skipped while moving (MoveTo owns it), so face the target again once
    -- the move ends. Units whose attacks release their target right away (e.g. Starrk's
    -- overlapping attacks) never get a new server target to turn them otherwise
    replica:OnSet({ "IsMoving" }, function(isMoving)
        if isMoving then
            return
        end
        prevTargetPosition = nil
        updateTarget(true)
        updateTargetPosition(true)
    end)

    replica.Maid:Add(function()
        registeredUnits[unitModel] = nil

        if deferCFrameUpdate then
            pcall(task.cancel, deferCFrameUpdate)
            deferCFrameUpdate = nil
        end

        targetIds[unitModel] = nil
        targetPositions[unitModel] = nil
        updateCooldowns[unitModel] = nil

        local unitMaid = unitMaids[unitModel]
        if unitMaid then
            unitMaid:Destroy()
        end
        unitMaids[unitModel] = nil
    end)
end)

-- The per-unit updates gate their real work to 10 Hz internally, so entering every
-- closure at render rate was pure overhead; ticking the scheduler at 20 Hz preserves the
-- effective 10 Hz update rate (worst case +50ms latency on a target switch) while cutting
-- per-frame scheduler cost ~3x. Forced updates (relocation) bypass the scheduler entirely
-- and stay instant.
local SCHEDULER_INTERVAL = 1 / 20
local lastSchedulerTick = 0

RunService:BindToRenderStep("UnitTargetingUpdate", Enum.RenderPriority.Last.Value + 2, function()
    local now = os.clock()
    if now - lastSchedulerTick < SCHEDULER_INTERVAL then
        return
    end
    lastSchedulerTick = now

    local groundCache: GroundCache = {}
    for _, entry in registeredUnits do
        -- Target must resolve before position, matching the old per-unit bind order
        entry.UpdateTarget()
        entry.UpdateTargetPosition(nil, groundCache)
    end
end)

Nodes.GET_UNIT_TARGET_POSITION:Connect(function(unitModel: Model)
    return targetPositions[unitModel]
end)

Nodes.GET_UNIT_TARGET_ID:Connect(function(unitModel: Model)
    return targetIds[unitModel]
end)

Nodes.GET_UNIT_TARGET:Connect(function(unitModel: Model)
    local targetId = targetIds[unitModel]
    if targetId then
        return Nodes.GET_ENEMY_MODEL:InvokeSelf(targetId)
    end
end)

Nodes.UNIT_TARGET_POSITION_CHANGED_CLIENT:Connect(function(
    replica: ReplicaClient.Replica,
    unitModel: Model,
    targetPosition: Vector3?,
    forceUpdate: boolean?
)
    if not targetPosition then
        return
    end
    if not isValidHitboxType(replica) then
        return
    end

    local unitMaid = unitMaids[unitModel]
    if not unitMaid then
        return
    end

    local replicaData = replica.Data
    if not replicaData then
        return
    end

    -- MoveTo owns rotation for the length of a walk
    if replicaData.IsMoving then
        return
    end

    local owner = replicaData.Owner
    if owner ~= localPlayer and not Nodes.GET_SETTING_VALUE:InvokeSelf("OtherUnitsEnabled") then
        return
    end

    local isCooldown = updateCooldowns[unitModel] and tick() - updateCooldowns[unitModel] < cooldownDuration
    local shouldUpdate = not isCooldown or forceUpdate
    if not shouldUpdate then
        return
    end

    -- Cleanup prev stuff
    unitMaid:Destroy()

    local visualModel = unitModel:FindFirstChild("VisualModel")
    if not visualModel or not visualModel.PrimaryPart then
        return
    end

    local root = visualModel.PrimaryPart
    local rootPosition = root.Position
    if rootPosition == targetPosition then
        return
    end
    local goalRotation = UnitUtils:GetFacingTargetCFrame(rootPosition, targetPosition).Rotation

    -- Rotation only. Tween a rotation value and compose it with the root's live position
    -- on every step, so a dash, return pivot or restore that lands mid-tween is never
    -- undone. Position is owned by CFrame replication, MoveTo and skill VFX, never by
    -- targeting.
    local rotationValue = Instance.new("CFrameValue")
    rotationValue.Value = root.CFrame.Rotation

    local connection = rotationValue.Changed:Connect(function(rotation: CFrame)
        if not root.Parent then
            return
        end
        root.CFrame = CFrame.new(root.Position) * rotation
    end)

    local tween = TweenService:Create(rotationValue, TweenInfo.new(0.1), { Value = goalRotation })
    tween:Play()

    unitMaid:Add(connection)
    unitMaid:Add(function()
        tween:Cancel()
        tween:Destroy()
        rotationValue:Destroy()
    end)
end)
