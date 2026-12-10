local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))

local GROUND_RECHECK_DISTANCE = 0.5
local GROUND_RECHECK_INTERVAL = 0.25
local OBSTACLE_RECHECK_INTERVAL = 0.1
local POSITION_EPSILON = 1e-4
local SystemMaid = Maid.new()
local RaycastRevision = 0
local IsDestroyed = false

local UNIT_FOLLOW_ENABLED = true
local FOLLOW_MODE = "All"
local OTHER_UNITS_ENABLED = true
local PlayerConnections = {}

local ActiveFolder = Instance.new("Folder")
ActiveFolder.Name = "UnitFollowers"
ActiveFolder.Parent = workspace

-- RaycastParams snapshots its filter. Refresh after tagged geometry changes, without
-- rebuilding every player's filter for each follower add/remove.
local function invalidateRaycastIgnore()
    RaycastRevision += 1
end

for _, tag in
    {
        "UnitCollision",
        "EnemyCollision",
        "SummonCollision",
        "UnitFollower",
        "IgnoreRaycast",
        "IgnoreRays",
        "HighlightGroup_Selectable",
        "HighlightGroup_UnitPlacement",
        "HighlightGroup_Hoverable"
    }
do
    SystemMaid:GiveTask(CollectionService:GetInstanceAddedSignal(tag):Connect(invalidateRaycastIgnore))
    SystemMaid:GiveTask(CollectionService:GetInstanceRemovedSignal(tag):Connect(invalidateRaycastIgnore))
end
SystemMaid:GiveTask(workspace.ChildAdded:Connect(invalidateRaycastIgnore))
SystemMaid:GiveTask(workspace.ChildRemoved:Connect(invalidateRaycastIgnore))
SystemMaid:GiveTask(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(invalidateRaycastIgnore))

local FORMATION = {
    baseRadius = 5,
    ringGap = 0.2,
    depthScale = 0.95,
    centerPull = 0,
    ringPull = 0,
    minBehind = 0,
    minRingSpanDeg = 80,
    angleScale = 0.9
}

local DEFAULTS = {
    mode = "ground",
    hoverHeight = 3,
    smoothK = 10,
    teleportDist = 70,
    snapDist = 30,
    maxUpProbe = 20,
    maxDownProbe = 120,
    faceMode = "move",
    faceBlend = 0.4,
    turnK = 10,
    settleRadius = 2,
    settleSpeed = 1.5,
    settleTurnK = 10,
    minFaceSpeed = 0.4,
    settleHold = 0.15,
    finalSnapAngleDeg = 10,
    hardFaceAtRest = true,
    followLagK = 6,
    maxFollowSpeed = 80,
    deadZone = 0.5,
    snapAlphaFar = 0.6,
    yAlphaScale = 0.3,
    jitterEps = 0.03,
    runThreshold = 8,
    footClearance = 0.05
}

local function getEffectiveModeForPlayer(owner)
    if not UNIT_FOLLOW_ENABLED then
        return "None"
    end
    if owner ~= Player and not OTHER_UNITS_ENABLED then
        return "None"
    end
    if FOLLOW_MODE == "Local" and owner ~= Player then
        return "None"
    end
    return FOLLOW_MODE
end

local function getSlotOffset(seqIndex, totalCount)
    local cap = tonumber(FORMATION.ringCapacity) or 6
    if cap < 1 then
        cap = 1
    end

    local baseR = FORMATION.baseRadius or 7
    local gap = FORMATION.ringGap or 1.5
    local center = FORMATION.arcCenterDeg or 180
    local span = FORMATION.arcSpanDeg or 220
    local minSp = FORMATION.minRingSpanDeg or math.min(span, 80)
    local aScale = FORMATION.angleScale or 1

    local ringIndex = math.floor((seqIndex - 1) / cap)
    local ringFirst = ringIndex * cap + 1
    local nInRing = math.clamp((totalCount or 1) - ringIndex * cap, 0, cap)
    local iInRing = seqIndex - ringFirst + 1
    local radius = baseR + ringIndex * gap

    local fill = (cap > 1) and math.clamp((nInRing - 1) / (cap - 1), 0, 1) or 0
    local rSpan = (nInRing <= 1) and 0 or (minSp + (span - minSp) * fill)
    rSpan *= aScale

    local start = center - rSpan * 0.5
    local step = (nInRing > 1) and (rSpan / (nInRing - 1)) or 0
    local theta = math.rad(start + step * (iInRing - 1))

    local x = math.sin(theta) * radius
    local z = math.cos(theta) * radius

    local dS = FORMATION.depthScale or 1
    local cP = FORMATION.centerPull or 0
    local rP = FORMATION.ringPull or 0
    local mB = FORMATION.minBehind

    z = z * dS + cP + ringIndex * rP
    if mB then
        z = math.min(z, -mB)
    end

    return Vector3.new(x, 0, z)
end

local function setupPlayerConnection(p)
    local pc = PlayerConnections[p]
    if pc then
        return pc
    end

    local rp = RaycastParams.new()
    rp.IncludeInstances = nil
    pc = {
        UnitModels = {},
        PendingUnits = {},
        RP = rp,
        count = 0,
        raycastRevision = -1
    }
    PlayerConnections[p] = pc
    return pc
end

local function refreshRaycastIgnore(p, pc)
    pc.RP.ExcludeInstances = {
        ActiveFolder,
        workspace:FindFirstChild("Players"),
        workspace:FindFirstChild("Enemies"),
        workspace:FindFirstChild("Units"),
        UnitUtils:GetRaycastIgnoreList(),
        p.Character
    }
    pc.raycastRevision = RaycastRevision
    for _, meta in pc.UnitModels do
        meta.cachedGroundY = nil
        meta.cachedObstaclePos = nil
    end
end

local function recomputeIndexes(p)
    local pc = PlayerConnections[p]
    if not pc then
        return
    end

    local list = {}
    for _, meta in pc.UnitModels do
        list[#list + 1] = meta
    end

    table.sort(list, function(a, b)
        local aSlot = a.slotIndex or 1e9
        local bSlot = b.slotIndex or 1e9
        if aSlot == bSlot then
            return a.unitId < b.unitId
        end
        return aSlot < bSlot
    end)

    local total = #list

    for i, meta in ipairs(list) do
        meta.seqIndex = i
        meta.cachedOffset = getSlotOffset(i, total)
    end

    pc.count = total
end

local function groundAtXZ(x, z, currentY, up, down, rp)
    local hit = workspace:Raycast(Vector3.new(x, currentY + up, z), Vector3.new(0, -(up + down), 0), rp)
    return hit and hit.Position.Y or currentY
end

local function nudgeForObstacles(rootPos, targetPos, rp)
    local d = targetPos - rootPos
    if d.Magnitude < 1e-3 then
        return targetPos
    end

    local hit = workspace:Raycast(rootPos, d, rp)
    if not hit then
        return targetPos
    end
    return hit.Position + hit.Normal * 1.5
end

local function getAnimator(model)
    local ac = model:FindFirstChildOfClass("AnimationController")
    if ac then
        return ac:FindFirstChildOfClass("Animator") or Instance.new("Animator", ac)
    end

    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then
        return hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
    end

    return nil
end

local function loadAnim(model, name, animator)
    local folder = model:FindFirstChild("Animations", true)
    local anim = folder and folder:FindFirstChild(name)
    if not anim and name == "Idle" then
        local assets = ReplicatedStorage:FindFirstChild("Assets")
        local animations = assets and assets:FindFirstChild("Animations")
        local placeholders = animations and animations:FindFirstChild("Placeholders")
        anim = placeholders and placeholders:FindFirstChild("Idle")
    end
    if not (anim and anim:IsA("Animation")) then
        return nil
    end

    local ok, track = pcall(function()
        return animator:LoadAnimation(anim)
    end)
    if not ok then
        return nil
    end
    track.Looped = true
    track.Priority = if name == "Idle" then Enum.AnimationPriority.Idle else Enum.AnimationPriority.Movement
    return track
end

local function loadUnitAnim(model, name)
    local unitAnimationRigs = {}
    for _, descendant in model:GetDescendants() do
        if descendant:IsA("Model") and descendant:HasTag("UnitAnimationRig") then
            table.insert(unitAnimationRigs, descendant)
        end
    end

    if #unitAnimationRigs <= 0 then
        local animator = getAnimator(model)
        return animator and loadAnim(model, name, animator) or nil
    end

    local tracks = {}
    for _, rig in unitAnimationRigs do
        local animator = getAnimator(rig)
        local track = animator and loadAnim(rig, name, animator) or nil
        if track then
            table.insert(tracks, track)
        end
    end
    return tracks
end

local function forAnimationTrack(animationTracks, callback)
    if not animationTracks then
        return
    end

    if typeof(animationTracks) ~= "table" then
        callback(animationTracks)
        return
    end

    for _, animationTrack in animationTracks do
        callback(animationTrack)
    end
end

local function playAnimationTracks(animationTracks, fadeTime)
    forAnimationTrack(animationTracks, function(animationTrack)
        if not animationTrack.IsPlaying then
            animationTrack:Play(fadeTime)
        end
    end)
end

local function stopAnimationTracks(animationTracks, fadeTime)
    forAnimationTrack(animationTracks, function(animationTrack)
        if animationTrack.IsPlaying then
            animationTrack:Stop(fadeTime)
        end
    end)
end

local function destroyAnimationTracks(animationTracks)
    forAnimationTrack(animationTracks, function(animationTrack)
        animationTrack:Stop(0)
        animationTrack:Destroy()
    end)
end

local function hideUnit(meta)
    if meta.isVisible then
        meta.model.Parent = nil
        meta.isVisible = false
        stopAnimationTracks(meta.idleTrack, 0)
        stopAnimationTracks(meta.runTrack, 0)
    end
    meta.isUpdated = false
    meta.isSettled = false
    meta.smoothedPos = nil
    meta.cachedGroundY = nil
    meta.cachedObstaclePos = nil
end

local function yawOnly(v)
    local flat = Vector3.new(v.X, 0, v.Z)
    return if flat.Magnitude > 1e-4 then flat.Unit else Vector3.new(0, 0, -1)
end

local function updateAnim(meta, speed)
    if not meta.idleTrack and not meta.runTrack then
        return
    end
    local thr = meta.runThreshold or 1

    if speed > thr then
        stopAnimationTracks(meta.idleTrack, 0.35)
        playAnimationTracks(meta.runTrack, 0.35)
    else
        stopAnimationTracks(meta.runTrack, 0.35)
        playAnimationTracks(meta.idleTrack, 0.2)
    end
end

local function updateUnitFollow(pc, meta, dt, rootPos, forward, right, now)
    local model = meta.model
    local rp = pc.RP
    if not meta.isVisible then
        model.Parent = ActiveFolder
        meta.isVisible = true
    end

    local total = pc.count > 0 and pc.count or 1
    local idx = meta.seqIndex or meta.slotIndex or 1
    local off = meta.explicitOffset or meta.cachedOffset or getSlotOffset(idx, total)
    local desired = rootPos + right * off.X + forward * off.Z + Vector3.new(0, off.Y, 0)

    local gdx = meta.cachedGroundX and (desired.X - meta.cachedGroundX) or math.huge
    local gdz = meta.cachedGroundZ and (desired.Z - meta.cachedGroundZ) or math.huge
    local groundMovedEnough = (gdx * gdx + gdz * gdz) > (GROUND_RECHECK_DISTANCE * GROUND_RECHECK_DISTANCE)

    local gY
    local rootMovedVertically = not meta.cachedRootY or math.abs(rootPos.Y - meta.cachedRootY) > GROUND_RECHECK_DISTANCE
    if groundMovedEnough or rootMovedVertically or not meta.cachedGroundY or now >= (meta.nextGroundCheck or 0) then
        gY = groundAtXZ(desired.X, desired.Z, rootPos.Y, meta.maxUpProbe, meta.maxDownProbe, rp)
        meta.cachedGroundY = gY
        meta.cachedGroundX = desired.X
        meta.cachedGroundZ = desired.Z
        meta.cachedRootY = rootPos.Y
        meta.nextGroundCheck = now + GROUND_RECHECK_INTERVAL
    else
        gY = meta.cachedGroundY
    end

    local pivotY = gY + meta.pivotToBottomY + (meta.mode == "ground" and meta.footClearance or meta.hoverHeight)
    desired = Vector3.new(desired.X, pivotY, desired.Z)
    -- Moving endpoints still probe every frame; stationary followers reuse a short-lived
    -- result so doors and other moving obstacles remain detectable.
    if
        not meta.cachedObstaclePos
        or meta.obstacleRoot ~= rootPos
        or meta.obstacleTarget ~= desired
        or now >= (meta.nextObstacleCheck or 0)
    then
        meta.cachedObstaclePos = nudgeForObstacles(rootPos, desired, rp)
        meta.obstacleRoot = rootPos
        meta.obstacleTarget = desired
        meta.nextObstacleCheck = now + OBSTACLE_RECHECK_INTERVAL
    end
    desired = meta.cachedObstaclePos

    local cur = model:GetPivot()
    if not meta.isUpdated or (cur.Position - desired).Magnitude > meta.teleportDist then
        model:PivotTo(CFrame.lookAt(desired, desired + forward))
        meta.lastPos = desired
        meta.smoothedPos = desired
        meta.isUpdated = true
        meta.isSettled = false
        meta.settledAt = now
        updateAnim(meta, 0)
        return
    end

    local followAlpha = 1 - math.exp(-meta.followLagK * math.clamp(dt, 0, 0.1))
    meta.smoothedPos = (meta.smoothedPos or desired):Lerp(desired, followAlpha)

    local toTarget = meta.smoothedPos - cur.Position
    local dist = toTarget.Magnitude

    local alpha = 1 - math.exp(-meta.smoothK * math.clamp(dt, 0, 0.1))
    if dist > meta.snapDist then
        alpha = math.max(alpha, meta.snapAlphaFar)
    end

    local t = 0
    local dz = meta.deadZone
    if dist > dz then
        local tt = math.clamp((dist - dz) / math.max(1e-6, (meta.snapDist - dz)), 0, 1)
        t = tt * tt * (3 - 2 * tt)
    end

    local maxStep = meta.maxFollowSpeed * math.max(dt, 1 / 240)
    local stepLen = math.min(maxStep, dist * (0.35 + 0.65 * t))
    local posLerped = (dist > meta.jitterEps) and (cur.Position + toTarget.Unit * stepLen) or cur.Position

    posLerped = Vector3.new(
        posLerped.X,
        cur.Position.Y + (meta.smoothedPos.Y - cur.Position.Y) * (alpha * (meta.yAlphaScale or 0.25)),
        posLerped.Z
    )

    local moveVec = posLerped - cur.Position
    local estSpeed = moveVec.Magnitude / math.max(dt, 1 / 240)
    local moveDir = (moveVec.Magnitude > 1e-4) and moveVec.Unit or forward

    if meta.mode == "ground" then
        moveDir = Vector3.new(moveDir.X, 0, moveDir.Z)
        moveDir = (moveDir.Magnitude > 1e-4) and moveDir.Unit or forward
    end

    local blend = math.clamp(1 - (meta.faceBlend or 0.25), 0, 1)
    local travelDir = forward * (1 - blend) + moveDir * blend
    travelDir = (travelDir.Magnitude < 1e-4) and forward or travelDir.Unit
    if estSpeed < (meta.minFaceSpeed or 0.15) then
        travelDir = forward
    end

    local enter = (dist <= (meta.settleRadiusIn or 1.2)) and (estSpeed <= (meta.settleSpeedIn or 0.6))
    local leave = (dist >= (meta.settleRadiusOut or ((meta.settleRadiusIn or 1.2) + 0.5)))
        or (estSpeed >= (meta.settleSpeedOut or ((meta.settleSpeedIn or 0.6) + 0.3)))

    if not meta.isSettled and enter then
        meta.isSettled = true
        meta.settledAt = now
    elseif meta.isSettled and leave then
        meta.isSettled = false
    end

    local desiredDir = meta.isSettled and forward or travelDir

    local k = meta.isSettled and (meta.settleTurnK or 10) or (meta.turnK or 8)
    local rotAlpha = 1 - math.exp(-k * math.clamp(dt, 0, 0.1))
    if meta.isSettled and meta.hardFaceAtRest and now - meta.settledAt >= (meta.settleHold or 0.15) then
        local dot = yawOnly(cur.LookVector):Dot(yawOnly(forward))
        if dot >= math.cos(math.rad(meta.finalSnapAngleDeg or 6)) then
            rotAlpha = 1
        end
    end

    local rotLerped = cur:Lerp(CFrame.lookAt(posLerped, posLerped + desiredDir, Vector3.yAxis), rotAlpha)
    local newCF = CFrame.fromMatrix(posLerped, rotLerped.XVector, rotLerped.YVector)

    if
        (newCF.Position - cur.Position).Magnitude > POSITION_EPSILON
        or (newCF.LookVector - cur.LookVector).Magnitude > POSITION_EPSILON
        or (newCF.UpVector - cur.UpVector).Magnitude > POSITION_EPSILON
    then
        model:PivotTo(newCF)
    end

    local speed = (newCF.Position - meta.lastPos).Magnitude / math.max(dt, 1 / 240)
    meta.lastPos = newCF.Position
    updateAnim(meta, speed)
end

SystemMaid:GiveTask(RunService.Heartbeat:Connect(function(dt)
    local now = time()
    for player, pc in PlayerConnections do
        if pc.count == 0 then
            continue
        end
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local visible = getEffectiveModeForPlayer(player) ~= "None" and root ~= nil
        if not visible then
            if pc.isVisible then
                for _, meta in pc.UnitModels do
                    hideUnit(meta)
                end
            end
            pc.isVisible = false
            continue
        end

        if pc.root ~= root then
            pc.root = root
            pc.raycastRevision = -1
            for _, meta in pc.UnitModels do
                hideUnit(meta)
            end
        end
        if pc.raycastRevision ~= RaycastRevision then
            refreshRaycastIgnore(player, pc)
        end
        pc.isVisible = true
        local rootCF = root.CFrame
        local rootPos = rootCF.Position
        local forward = yawOnly(rootCF.LookVector)
        local right = forward:Cross(Vector3.yAxis)
        for _, meta in pc.UnitModels do
            updateUnitFollow(pc, meta, dt, rootPos, forward, right, now)
        end
    end
end))

local function pivotToBottomY(model)
    local attrSize = model:GetAttribute("BoundingBoxSize")
    if typeof(attrSize) == "Vector3" then
        return attrSize.Y * 0.5
    end
    local cf, size = model:GetBoundingBox()

    local pivotY = model:GetPivot().Position.Y
    return pivotY - (cf.Position.Y - size.Y * 0.5)
end

local function destroyUnit(meta)
    destroyAnimationTracks(meta.idleTrack)
    destroyAnimationTracks(meta.runTrack)
    meta.maid:Destroy()
    meta.model:Destroy()
end

local function removeUnitForPlayer(player, unitId)
    local pc = PlayerConnections[player]
    if not pc then
        return
    end
    pc.PendingUnits[unitId] = nil
    local meta = pc.UnitModels[unitId]
    if not meta then
        return
    end
    pc.UnitModels[unitId] = nil
    destroyUnit(meta)
    recomputeIndexes(player)
end

local function cleanupUnitsForPlayer(player)
    local pc = PlayerConnections[player]
    if not pc then
        return
    end
    table.clear(pc.PendingUnits)
    for id, meta in pc.UnitModels do
        pc.UnitModels[id] = nil
        destroyUnit(meta)
    end
    pc.count = 0
    pc.isVisible = false
    pc.root = nil
    pc.RP.ExcludeInstances = nil
    pc.raycastRevision = -1
end

local function applyExtraToMeta(meta, extra)
    if not extra then
        return
    end

    if extra.HotbarSlot ~= nil then
        meta.slotIndex = tonumber(extra.HotbarSlot) or meta.slotIndex or 1
    end
    if extra.Mode ~= nil then
        meta.mode = (extra.Mode == "hover") and "hover" or "ground"
    end
    if extra.HoverHeight ~= nil then
        meta.hoverHeight = extra.HoverHeight
    end
    if extra.FormationOffset ~= nil then
        meta.explicitOffset = extra.FormationOffset
    end
    if extra.UnitData ~= nil then
        meta.unitData = extra.UnitData
    end
    if extra.SkinData ~= nil then
        meta.skinData = extra.SkinData
    end
    if extra.AccessoryData ~= nil then
        meta.AccessoryData = extra.AccessoryData
    end

    meta.settleRadiusIn = extra.SettleRadiusIn or meta.settleRadiusIn or (meta.settleRadius or 1.2)
    meta.settleRadiusOut = extra.SettleRadiusOut or meta.settleRadiusOut or (meta.settleRadiusIn + 0.5)
    meta.settleSpeedIn = extra.SettleSpeedIn or meta.settleSpeedIn or (meta.settleSpeed or 0.6)
    meta.settleSpeedOut = extra.SettleSpeedOut or meta.settleSpeedOut or (meta.settleSpeedIn + 0.3)
end

local function addUnitToPlayer(player, unitId: string?, extra)
    if IsDestroyed or not UNIT_FOLLOW_ENABLED then
        return
    end
    if not player or player.Parent ~= Players or not unitId then
        return
    end

    local pc = setupPlayerConnection(player)
    if pc.UnitModels[unitId] or pc.PendingUnits[unitId] then
        return
    end

    -- Reserve before BuildUnitClient can yield. Removal invalidates this exact request; a
    -- late result must never overwrite a newer build for the same ID.
    local request = { extra = table.clone(extra or {}) }
    pc.PendingUnits[unitId] = request
    local function isCurrent()
        return not IsDestroyed
            and UNIT_FOLLOW_ENABLED
            and player.Parent == Players
            and PlayerConnections[player] == pc
            and pc.PendingUnits[unitId] == request
    end

    local model
    local meta
    local success, failure = xpcall(function()
        local unitData = request.extra.UnitData or {}
        local skinData = request.extra.SkinData or {}
        local accessoryData = request.extra.AccessoryData or {}
        local unitName = unitData.Asset or string.split(unitId, "#")[1]
        for attempt = 1, 3 do
            if not isCurrent() then
                return
            end
            model = UnitUtils:BuildUnitClient(unitName, {
                Trait = unitData.Trait,
                Shiny = unitData.Shiny,
                Skin = skinData.Asset,
                Accessory = accessoryData.Asset,
                Owner = player,
                SetupBillboard = true,
                IgnoreIdle = true
            })
            if not isCurrent() or model then
                break
            end
            if attempt < 3 then
                task.wait(1)
            end
        end
        if not model or not isCurrent() then
            return
        end
        model.Name = unitId
        model:AddTag("UnitFollower")
        if player ~= Player then
            for _, descendant in model:GetDescendants() do
                if descendant:IsA("ParticleEmitter") or descendant:IsA("Beam") or descendant:IsA("Trail") then
                    descendant:Destroy()
                end
            end
        end
        local ownerHolder = Instance.new("ObjectValue")
        ownerHolder.Name = "Owner"
        ownerHolder.Value = player
        ownerHolder.Parent = model

        meta = table.clone(DEFAULTS)
        meta.model = model
        meta.maid = Maid.new()
        meta.unitId = unitId
        meta.slotIndex = 1
        meta.pivotToBottomY = pivotToBottomY(model)
        meta.lastPos = model:GetPivot().Position
        meta.isVisible = false
        meta.isUpdated = false
        meta.isSettled = false
        meta.settledAt = 0
        applyExtraToMeta(meta, request.extra)

        -- Animator loading requires a model in Workspace. Only publish the completed
        -- metadata after both owned tracks have been initialized.
        model.Parent = ActiveFolder
        meta.idleTrack = loadUnitAnim(model, "Idle")
        meta.runTrack = loadUnitAnim(model, "Run")
        model.Parent = nil
    end, debug.traceback)

    local current = isCurrent()
    if pc.PendingUnits[unitId] == request then
        pc.PendingUnits[unitId] = nil
    end
    if not success or not current or not meta then
        if meta then
            destroyUnit(meta)
        elseif model then
            model:Destroy()
        end
        if not success then
            warn(`Unable to build follower {unitId}: {failure}`)
        end
        return
    end
    pc.UnitModels[unitId] = meta
    recomputeIndexes(player)
end

local function updateUnitForPlayer(player, unitId, extra)
    local pc = PlayerConnections[player]
    extra = extra or {}
    local meta = pc and pc.UnitModels[unitId]
    local pending = pc and pc.PendingUnits[unitId]
    if extra.Rebuild or pending then
        local merged = table.clone(pending and pending.extra or {})
        if meta then
            merged.UnitData = meta.unitData
            merged.SkinData = meta.skinData
            merged.AccessoryData = meta.AccessoryData
            merged.HotbarSlot = meta.slotIndex
            merged.Mode = meta.mode
            merged.HoverHeight = meta.hoverHeight
            merged.FormationOffset = meta.explicitOffset
        end
        for key, value in extra do
            merged[key] = value
        end
        removeUnitForPlayer(player, unitId)
        addUnitToPlayer(player, unitId, merged)
        return
    end
    if not meta then
        addUnitToPlayer(player, unitId, extra)
        return
    end
    local oldSlot = meta.slotIndex
    applyExtraToMeta(meta, extra)
    if oldSlot ~= meta.slotIndex then
        recomputeIndexes(player)
    end
end

local function getPlayerFollowers(player)
    local pc = PlayerConnections[player]
    if not pc then
        return
    end
    return pc.UnitModels
end

local function setFollowEnabled(enabled)
    UNIT_FOLLOW_ENABLED = enabled
    if not enabled then
        for player in PlayerConnections do
            cleanupUnitsForPlayer(player)
        end
    end
end

local function setFollowMode(mode)
    if mode ~= "All" and mode ~= "Local" and mode ~= "None" then
        return
    end
    if FOLLOW_MODE == mode then
        return
    end

    FOLLOW_MODE = mode

    if FOLLOW_MODE == "None" then
        for _, pc in PlayerConnections do
            for _, meta in pc.UnitModels do
                hideUnit(meta)
            end
        end
    end
end

SystemMaid:GiveTask(Nodes.GET_PLAYER_FOLLOWERS:Connect(getPlayerFollowers))
SystemMaid:GiveTask(Nodes.UNIT_ADD_TO_PLAYER:Connect(addUnitToPlayer))
SystemMaid:GiveTask(Nodes.UNIT_REMOVE_FOR_PLAYER:Connect(removeUnitForPlayer))
SystemMaid:GiveTask(Nodes.REMOVE_ALL_UNITS_FOR_PLAYER:Connect(cleanupUnitsForPlayer))
SystemMaid:GiveTask(Nodes.UNIT_UPDATE_FOR_PLAYER:Connect(updateUnitForPlayer))

local settingConnection = Nodes.BIND_SETTING:InvokeSelf("OtherUnitsEnabled", function(isEnabled: boolean)
    OTHER_UNITS_ENABLED = isEnabled

    for player, pc in PlayerConnections do
        if player == Player then
            continue
        end
        if getEffectiveModeForPlayer(player) ~= "None" then
            continue
        end

        for _, meta in pc.UnitModels do
            hideUnit(meta)
        end
    end
end)

if settingConnection then
    SystemMaid:GiveTask(settingConnection)
end

local ok, mode = pcall(function()
    return Nodes.CLIENT_UNIT_FOLLOW_MODE:Get()
end)
if ok and typeof(mode) == "string" then
    setFollowMode(mode)
end

if Nodes.CLIENT_UNIT_FOLLOW_MODE and Nodes.CLIENT_UNIT_FOLLOW_MODE.Connect then
    SystemMaid:GiveTask(Nodes.CLIENT_UNIT_FOLLOW_MODE:Connect(function()
        local ok2, m = pcall(function()
            return Nodes.CLIENT_UNIT_FOLLOW_MODE:Get()
        end)
        if ok2 and typeof(m) == "string" then
            setFollowMode(m)
        end
    end))
end

local teleportData = Nodes.CLIENT_TELEPORT_DATA:Get()
if teleportData and (teleportData.QueueData or teleportData.JoinedFriend) then
    setFollowEnabled(false)
end

SystemMaid:GiveTask(Nodes.CLIENT_TELEPORT_DATA:Connect(function()
    local data = Nodes.CLIENT_TELEPORT_DATA:Get()
    if data and (data.QueueData or data.JoinedFriend) then
        setFollowEnabled(false)
    end
end))

local function onPlayerRemoved(p)
    local pc = PlayerConnections[p]
    if not pc then
        return
    end

    cleanupUnitsForPlayer(p)
    PlayerConnections[p] = nil
end

SystemMaid:GiveTask(Players.PlayerRemoving:Connect(onPlayerRemoved))

SystemMaid:GiveTask(script.Destroying:Connect(function()
    IsDestroyed = true
    SystemMaid:Destroy()
    for player in PlayerConnections do
        cleanupUnitsForPlayer(player)
    end
    table.clear(PlayerConnections)
    ActiveFolder:Destroy()
end))
