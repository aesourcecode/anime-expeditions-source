local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local SurfaceBillboard = require(script.Parent.SurfaceBillboard)
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {}

local MAX_VISIBLE_DISTANCE = 50
local MAX_DETAILED_DISTANCE = 40
local MAX_VISIBLE_BILLBOARDS = 150
local MAX_DETAILED_BILLBOARDS = 75

local SELECTION_INTERVAL = 1 / 10
local MAX_SCAN_COUNT = 128
local SCAN_TIME_BUDGET = 0.0005
local MAX_REACTIVE_CHANGES = 2
local MAX_RECONCILE_ATTEMPTS = 16
local MAX_DISTANCE_CHANGES = 4
local MAX_DISTANCE_CHECKS = 16

local RENDER_STEP_NAME = "MockBillboardGui/" .. script:GetFullName()
local RENDER_PRIORITY = Enum.RenderPriority.Last.Value + 10

type BillboardState = {
    Surface: Fusion.UsedAs<any>?,
    Gui: Fusion.UsedAs<GuiObject?>,
    Visible: Fusion.Value<boolean>,
    Detailed: Fusion.Value<boolean>?,
    Offset: Fusion.UsedAs<Vector3>?,
    Distance: Fusion.Value<number>?,
    ScaleFactor: number?,
    ScaleMultiplier: Fusion.UsedAs<number>?,
    UIScale: UIScale?,
    MaxVisibleDistance: Fusion.UsedAs<number>?,
    MaxDetailedDistance: number?,
    DisableScaling: boolean?
}

type Record = {
    Alive: boolean,
    Owner: any,
    OwnerIndex: number,
    RegistryIndex: number,
    ActiveIndex: number?,
    Key: any,
    State: BillboardState?,

    SelectedGeneration: number,
    DetailedGeneration: number,
    CandidateDistanceSq: number,

    LastDistance: number?,
    PendingDistance: number?,
    DistanceDirty: boolean,
    LastGui: GuiObject?,
    CachedUIScale: UIScale?,
    LastGuiX: number?,
    LastGuiY: number?,
    LastScale: number?,
    LastZIndex: number?
}

type Owner = {
    Alive: boolean,
    Records: { Record },
    ByKey: { [any]: Record }
}

type Manager = {
    NewOwner: (Fusion.Scope) -> { [any]: BillboardState }
}

local sharedManager: Manager? = nil

local function getMaxVisibleDistance(state: BillboardState): number
    local maxDistance = state.MaxVisibleDistance
    if maxDistance == nil then
        return MAX_VISIBLE_DISTANCE
    end
    return peek(maxDistance) or MAX_VISIBLE_DISTANCE
end

local function isFinite(value: Vector3): boolean
    return math.isfinite(value.X) and math.isfinite(value.Y) and math.isfinite(value.Z)
end

local function setBoolean(value: Fusion.Value<boolean>?, newValue: boolean)
    if value and peek(value) ~= newValue then
        value:set(newValue)
    end
end

local function resetGuiCache(record: Record)
    record.LastGui = nil
    record.CachedUIScale = nil
    record.LastGuiX = nil
    record.LastGuiY = nil
    record.LastScale = nil
    record.LastZIndex = nil
end

local function getGui(record: Record): GuiObject?
    local state = record.State
    local gui = state and peek(state.Gui) or nil

    if gui ~= record.LastGui then
        resetGuiCache(record)
        record.LastGui = gui
    end

    return gui
end

local function hideGui(record: Record)
    local surface = record.State and peek(record.State.Surface)
    if surface then
        SurfaceBillboard.Hide(surface)
    end
    local gui = getGui(record)

    if not surface and gui and gui.Visible then
        gui.Visible = false
    end
end

local function renderGui(record: Record, gui: GuiObject, x: number, y: number, depth: number, deviceScale: number)
    local state = record.State
    if not state then
        return
    end

    if not gui.Visible then
        gui.Visible = true
    end

    if not state.DisableScaling then
        local uiScale = state.UIScale or record.CachedUIScale
        if not uiScale then
            uiScale = gui:FindFirstChild("UIScale") :: UIScale?
            record.CachedUIScale = uiScale
        end

        if uiScale then
            local scaleFactor = state.ScaleFactor or 1
            local scale = (1 - scaleFactor) + (12 / depth * deviceScale) * scaleFactor

            if math.isfinite(scale) and (record.LastScale == nil or math.abs(record.LastScale - scale) > 0.02) then
                record.LastScale = scale
                uiScale.Scale = scale
            end
        end
    end

    if record.LastGuiX ~= x or record.LastGuiY ~= y then
        record.LastGuiX = x
        record.LastGuiY = y
        gui.Position = UDim2.fromOffset(x, y)
    end

    local zIndex = -math.floor(depth * 100 + 0.5)
    if record.LastZIndex ~= zIndex then
        record.LastZIndex = zIndex
        gui.ZIndex = zIndex
    end
end

local function heapUp(records: { Record }, index: number)
    while index > 1 do
        local parent = math.floor(index / 2)
        if records[parent].CandidateDistanceSq >= records[index].CandidateDistanceSq then
            break
        end

        records[parent], records[index] = records[index], records[parent]
        index = parent
    end
end

local function heapDown(records: { Record }, index: number)
    while index * 2 <= #records do
        local child = index * 2
        if child < #records and records[child + 1].CandidateDistanceSq > records[child].CandidateDistanceSq then
            child += 1
        end

        if records[index].CandidateDistanceSq >= records[child].CandidateDistanceSq then
            break
        end

        records[index], records[child] = records[child], records[index]
        index = child
    end
end

local function offerCandidate(records: { Record }, record: Record, distanceSq: number)
    record.CandidateDistanceSq = distanceSq

    if #records < MAX_VISIBLE_BILLBOARDS then
        table.insert(records, record)
        heapUp(records, #records)
    elseif distanceSq < records[1].CandidateDistanceSq then
        records[1] = record
        heapDown(records, 1)
    end
end

local function compareCandidates(left: Record, right: Record): boolean
    return left.CandidateDistanceSq < right.CandidateDistanceSq
end

local function createManager(): Manager
    local managerScope = scoped(Fusion, State, Components)
    local deviceScaleValue = managerScope:DeviceScale()

    local registry: { Record } = {}
    local candidates: { Record } = table.create(MAX_VISIBLE_BILLBOARDS)
    local active: { Record } = table.create(MAX_VISIBLE_BILLBOARDS)
    local pendingHide: { Record } = table.create(MAX_VISIBLE_BILLBOARDS)
    local pendingShow: { Record } = table.create(MAX_VISIBLE_BILLBOARDS)
    local pendingDetail: { Record } = table.create(MAX_DETAILED_BILLBOARDS)

    local generation = 0
    local ownerCount = 0
    local activeCount = 0
    local distanceCursor = 1
    local dirtyDistanceCount = 0

    local scanActive = false
    local scanValid = false
    local scanIndex = 1
    local nextScanTime = 0
    local scanCameraPosition = Vector3.zero
    local scanLookVector = Vector3.zAxis
    local scanRightVector = Vector3.xAxis
    local scanUpVector = Vector3.yAxis
    local scanTanHalfFov = 1
    local scanAspectRatio = 1

    local heartbeatConnection: RBXScriptConnection
    local managerAlive = true
    local manager: Manager

    local function removeActive(record: Record)
        local index = record.ActiveIndex
        if not index then
            return
        end

        local lastRecord = active[activeCount]
        active[activeCount] = nil
        activeCount -= 1

        if index <= activeCount then
            active[index] = lastRecord
            lastRecord.ActiveIndex = index
        end

        record.ActiveIndex = nil
        if record.DistanceDirty then
            record.DistanceDirty = false
            dirtyDistanceCount -= 1
        end
        distanceCursor = math.min(distanceCursor, math.max(index, 1))
    end

    local function unregister(record: Record, updateStates: boolean)
        if not record.Alive then
            return
        end

        local owner = record.Owner :: Owner
        local key = record.Key
        local state = record.State

        record.Alive = false
        hideGui(record)
        removeActive(record)

        local lastRegistryRecord = registry[#registry]
        registry[#registry] = nil
        if record.RegistryIndex <= #registry then
            registry[record.RegistryIndex] = lastRegistryRecord
            lastRegistryRecord.RegistryIndex = record.RegistryIndex
        end

        local lastOwnerRecord = owner.Records[#owner.Records]
        owner.Records[#owner.Records] = nil
        if record.OwnerIndex <= #owner.Records then
            owner.Records[record.OwnerIndex] = lastOwnerRecord
            lastOwnerRecord.OwnerIndex = record.OwnerIndex
        end

        if owner.ByKey[key] == record then
            owner.ByKey[key] = nil
        end

        if updateStates and state then
            local detailedValue = state.Detailed
            local visibleValue = state.Visible
            task.defer(function()
                pcall(setBoolean, detailedValue, false)
                pcall(setBoolean, visibleValue, false)
            end)
        end

        record.Owner = nil
        record.Key = nil
        record.State = nil
        record.RegistryIndex = 0
        record.OwnerIndex = 0
        record.LastDistance = nil
        record.PendingDistance = nil
        resetGuiCache(record)

        if #registry == 0 then
            scanActive = false
            table.clear(candidates)
            table.clear(pendingHide)
            table.clear(pendingShow)
            table.clear(pendingDetail)
        end
    end

    local function register(owner: Owner, key: any, state: BillboardState)
        local oldRecord = owner.ByKey[key]
        if oldRecord then
            if oldRecord.State == state then
                return
            end
            unregister(oldRecord, true)
        end

        local record: Record = {
            Alive = true,
            Owner = owner,
            OwnerIndex = #owner.Records + 1,
            RegistryIndex = #registry + 1,
            ActiveIndex = nil,
            Key = key,
            State = state,
            SelectedGeneration = 0,
            DetailedGeneration = 0,
            CandidateDistanceSq = 0,
            LastDistance = nil,
            PendingDistance = nil,
            DistanceDirty = false,
            LastGui = nil,
            CachedUIScale = nil,
            LastGuiX = nil,
            LastGuiY = nil,
            LastScale = nil,
            LastZIndex = nil
        }

        owner.Records[record.OwnerIndex] = record
        owner.ByKey[key] = record
        registry[record.RegistryIndex] = record

        setBoolean(state.Detailed, false)
        setBoolean(state.Visible, false)

        if #registry == 1 then
            nextScanTime = 0
        end
    end

    local function finishScan(now: number)
        generation += 1
        table.clear(pendingHide)
        table.clear(pendingShow)
        table.clear(pendingDetail)

        table.sort(candidates, compareCandidates)

        local detailedCount = 0
        for _, record in candidates do
            local state = record.State
            if not record.Alive or not state then
                continue
            end

            record.SelectedGeneration = generation

            local maxDetailedDistance = state.MaxDetailedDistance or MAX_DETAILED_DISTANCE
            if
                state.Detailed
                and detailedCount < MAX_DETAILED_BILLBOARDS
                and record.CandidateDistanceSq <= maxDetailedDistance * maxDetailedDistance
            then
                record.DetailedGeneration = generation
                detailedCount += 1
            end

            if
                record.ActiveIndex
                and state.Detailed
                and peek(state.Detailed) ~= (record.DetailedGeneration == generation)
            then
                table.insert(pendingDetail, record)
            end
        end

        -- Pop the nearest inactive candidate first.
        for index = #candidates, 1, -1 do
            local record = candidates[index]
            if record.Alive and not record.ActiveIndex then
                table.insert(pendingShow, record)
            end
        end

        for index = 1, activeCount do
            local record = active[index]
            if record.SelectedGeneration ~= generation then
                hideGui(record)
                table.insert(pendingHide, record)
            end
        end

        table.clear(candidates)
        scanActive = false
        nextScanTime = now + SELECTION_INTERVAL
    end

    local function startScan(camera: Camera?)
        table.clear(candidates)
        scanIndex = 1
        scanActive = true
        scanValid = false

        if not camera or camera.ViewportSize.X <= 0 or camera.ViewportSize.Y <= 0 then
            return
        end

        local cameraCFrame = camera.CFrame
        scanCameraPosition = cameraCFrame.Position
        scanLookVector = cameraCFrame.LookVector
        scanRightVector = cameraCFrame.RightVector
        scanUpVector = cameraCFrame.UpVector
        scanTanHalfFov = math.tan(math.rad(camera.FieldOfView * 0.5))
        scanAspectRatio = camera.ViewportSize.X / camera.ViewportSize.Y
        scanValid = math.isfinite(scanTanHalfFov) and math.isfinite(scanAspectRatio)
    end

    local function scanRegistry()
        if #registry == 0 then
            return
        end

        local now = os.clock()
        if not scanActive then
            if now < nextScanTime then
                return
            end
            startScan(workspace.CurrentCamera)
        end

        if not scanValid then
            finishScan(now)
            return
        end

        local processed = 0
        local deadline = now + SCAN_TIME_BUDGET

        while scanIndex <= #registry and processed < MAX_SCAN_COUNT do
            local record = registry[scanIndex]
            local state = record.State
            local rootPart = record.Alive and peek(record.Key) :: BasePart?

            scanIndex += 1
            processed += 1

            if state and rootPart then
                local rootPosition = rootPart.Position
                local offset = peek(state.Offset) or Vector3.zero
                local relativeX = rootPosition.X + offset.X - scanCameraPosition.X
                local relativeY = rootPosition.Y + offset.Y - scanCameraPosition.Y
                local relativeZ = rootPosition.Z + offset.Z - scanCameraPosition.Z
                local distanceSq = relativeX * relativeX + relativeZ * relativeZ
                local maxDistance = getMaxVisibleDistance(state)
                local depth = relativeX * scanLookVector.X + relativeY * scanLookVector.Y + relativeZ * scanLookVector.Z

                if math.isfinite(distanceSq) and distanceSq <= maxDistance * maxDistance and depth > 0 then
                    local halfHeight = depth * scanTanHalfFov
                    local horizontal = relativeX * scanRightVector.X
                        + relativeY * scanRightVector.Y
                        + relativeZ * scanRightVector.Z
                    local vertical = relativeX * scanUpVector.X
                        + relativeY * scanUpVector.Y
                        + relativeZ * scanUpVector.Z

                    if math.abs(horizontal) <= halfHeight * scanAspectRatio and math.abs(vertical) <= halfHeight then
                        offerCandidate(candidates, record, distanceSq)
                    end
                end
            end

            if processed % 16 == 0 and os.clock() >= deadline then
                break
            end
        end

        if scanIndex > #registry then
            finishScan(os.clock())
        end
    end

    local function canActivate(record: Record, camera: Camera): boolean
        local state = record.State
        local rootPart = record.Alive and peek(record.Key) :: BasePart?
        if not state or not rootPart then
            return false
        end

        local worldPosition = rootPart.Position + (peek(state.Offset) or Vector3.zero)
        if not isFinite(worldPosition) then
            return false
        end

        local cameraPosition = camera.CFrame.Position
        local deltaX = cameraPosition.X - worldPosition.X
        local deltaZ = cameraPosition.Z - worldPosition.Z
        local maxDistance = getMaxVisibleDistance(state)
        if deltaX * deltaX + deltaZ * deltaZ > maxDistance * maxDistance then
            return false
        end

        local viewportPosition, onScreen = camera:WorldToViewportPoint(worldPosition)
        return onScreen and viewportPosition.Z > 0 and isFinite(viewportPosition)
    end

    local function deactivateOne(): (boolean, number)
        local attempts = 0

        while #pendingHide > 0 and attempts < MAX_RECONCILE_ATTEMPTS do
            local record = pendingHide[#pendingHide]
            pendingHide[#pendingHide] = nil
            attempts += 1

            if record.Alive and record.ActiveIndex and record.SelectedGeneration ~= generation then
                local state = record.State
                hideGui(record)
                removeActive(record)

                if state then
                    setBoolean(state.Detailed, false)
                    setBoolean(state.Visible, false)
                    record.LastDistance = nil
                    resetGuiCache(record)
                end

                return true, attempts
            end
        end

        return false, attempts
    end

    local function activateOne(camera: Camera): (boolean, number)
        local attempts = 0

        while #pendingShow > 0 and attempts < MAX_RECONCILE_ATTEMPTS do
            local record = pendingShow[#pendingShow]
            pendingShow[#pendingShow] = nil
            local state = record.State
            attempts += 1

            if activeCount >= MAX_VISIBLE_BILLBOARDS then
                table.insert(pendingShow, record)
                return false, attempts
            end

            if
                record.Alive
                and state
                and not record.ActiveIndex
                and record.SelectedGeneration == generation
                and canActivate(record, camera)
            then
                activeCount += 1
                active[activeCount] = record
                record.ActiveIndex = activeCount
                setBoolean(state.Detailed, record.DetailedGeneration == generation)

                if record.Alive and record.State == state then
                    setBoolean(state.Visible, true)
                    getGui(record)
                end

                return true, attempts
            end
        end

        return false, attempts
    end

    local function updateDetailOne(): (boolean, number)
        local attempts = 0

        while #pendingDetail > 0 and attempts < MAX_RECONCILE_ATTEMPTS do
            local record = pendingDetail[#pendingDetail]
            pendingDetail[#pendingDetail] = nil
            local state = record.State
            attempts += 1

            if record.Alive and state and record.ActiveIndex and state.Detailed then
                local detailed = record.DetailedGeneration == generation
                if peek(state.Detailed) ~= detailed then
                    state.Detailed:set(detailed)
                    getGui(record)
                    return true, attempts
                end
            end
        end

        return false, attempts
    end

    local function reconcile()
        if #pendingHide == 0 and #pendingShow == 0 and #pendingDetail == 0 then
            return
        end

        local camera = workspace.CurrentCamera
        local changes = 0
        local attempts = 0

        while changes < MAX_REACTIVE_CHANGES and attempts < MAX_RECONCILE_ATTEMPTS do
            local changed, used = deactivateOne()
            attempts += used
            if changed then
                changes += 1
            end

            if changes >= MAX_REACTIVE_CHANGES or attempts >= MAX_RECONCILE_ATTEMPTS then
                break
            end

            if camera then
                changed, used = activateOne(camera)
                attempts += used
                if changed then
                    changes += 1
                end
            end

            if changes >= MAX_REACTIVE_CHANGES or attempts >= MAX_RECONCILE_ATTEMPTS then
                break
            end

            if #pendingHide == 0 and #pendingShow == 0 then
                changed, used = updateDetailOne()
                attempts += used
                if changed then
                    changes += 1
                end
            end

            if not changed and used == 0 then
                break
            end
        end
    end

    local function publishDistances()
        local changes = 0
        local checks = 0

        while dirtyDistanceCount > 0 and changes < MAX_DISTANCE_CHANGES and checks < MAX_DISTANCE_CHECKS do
            if distanceCursor > activeCount then
                distanceCursor = 1
            end

            local record = active[distanceCursor]
            local state = record.State
            local pendingDistance = record.PendingDistance
            distanceCursor += 1
            checks += 1

            if not record.DistanceDirty then
                continue
            end
            record.DistanceDirty = false
            dirtyDistanceCount -= 1

            if
                state
                and state.Distance
                and pendingDistance
                and (record.LastDistance == nil or math.abs(record.LastDistance - pendingDistance) > 0.1)
            then
                record.LastDistance = pendingDistance
                state.Distance:set(pendingDistance)
                changes += 1
            end
        end
    end

    local function updateRendered()
        if activeCount == 0 then
            return
        end

        local camera = workspace.CurrentCamera
        if not camera or camera.ViewportSize.X <= 0 or camera.ViewportSize.Y <= 0 then
            for index = 1, activeCount do
                hideGui(active[index])
            end
            return
        end

        local cameraPosition = camera.CFrame.Position
        local deviceScale = peek(deviceScaleValue) or 1
        local surfaceFrameStarted = false

        for index = 1, activeCount do
            local record = active[index]
            local state = record.State

            if not record.Alive or not state or record.SelectedGeneration ~= generation then
                hideGui(record)
                continue
            end

            local gui = getGui(record)
            if not gui then
                continue
            end

            local rootPart = peek(record.Key) :: BasePart?
            if not rootPart then
                hideGui(record)
                continue
            end

            local worldPosition = rootPart.Position + (peek(state.Offset) or Vector3.zero)
            local delta = cameraPosition - worldPosition
            local maxDistance = getMaxVisibleDistance(state)

            if not isFinite(worldPosition) or delta.X * delta.X + delta.Z * delta.Z > maxDistance * maxDistance then
                hideGui(record)
                continue
            end

            local viewportPosition, onScreen = camera:WorldToViewportPoint(worldPosition)
            if not onScreen or viewportPosition.Z <= 0 or not isFinite(viewportPosition) then
                hideGui(record)
                continue
            end

            if state.Distance then
                local depth = viewportPosition.Z
                record.PendingDistance = depth
                if
                    not record.DistanceDirty
                    and (record.LastDistance == nil or math.abs(record.LastDistance - depth) > 0.1)
                then
                    record.DistanceDirty = true
                    dirtyDistanceCount += 1
                end
            end

            local surface = peek(state.Surface)
            if surface then
                if not surfaceFrameStarted then
                    SurfaceBillboard.BeginFrame(camera, deviceScale)
                    surfaceFrameStarted = true
                end
                local scaleMultiplier = if state.ScaleMultiplier then peek(state.ScaleMultiplier) else 1
                SurfaceBillboard.Render(
                    surface,
                    worldPosition,
                    viewportPosition,
                    state.ScaleFactor or 1,
                    state.DisableScaling,
                    scaleMultiplier
                )
            else
                renderGui(record, gui, viewportPosition.X, viewportPosition.Y, viewportPosition.Z, deviceScale)
            end
        end

        if surfaceFrameStarted then
            SurfaceBillboard.EndFrame()
        end
    end

    local function destroyOwner(owner: Owner)
        if not owner.Alive then
            return
        end

        owner.Alive = false

        -- Individual registrations normally unregister first. This fallback guarantees
        -- that cleaning the owner removes anything they missed.
        while #owner.Records > 0 do
            unregister(owner.Records[#owner.Records], false)
        end

        table.clear(owner.ByKey)
        table.clear(candidates)
        table.clear(pendingHide)
        table.clear(pendingShow)
        table.clear(pendingDetail)
        scanActive = false
        nextScanTime = 0

        ownerCount -= 1
        if ownerCount == 0 then
            managerAlive = false
            heartbeatConnection:Disconnect()
            RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
            table.clear(active)
            table.clear(registry)
            activeCount = 0
            managerScope:doCleanup()

            if sharedManager == manager then
                sharedManager = nil
            end
        end
    end

    local function newOwner(externalScope: Fusion.Scope): { [any]: BillboardState }
        local owner: Owner = {
            Alive = true,
            Records = {},
            ByKey = {}
        }

        ownerCount += 1

        local function iterate(_: any, previousKey: any)
            local key, record = next(owner.ByKey, previousKey)
            if key ~= nil then
                return key, record.State
            end
        end

        local proxy = setmetatable({}, {
            __index = function(_: any, key: any)
                local record = owner.ByKey[key]
                return record and record.State or nil
            end,
            __newindex = function(_: any, key: any, value: BillboardState?)
                if not owner.Alive then
                    if value == nil then
                        return
                    end
                    error("cannot register a billboard after its scope was cleaned", 2)
                end

                local record = owner.ByKey[key]
                if value then
                    register(owner, key, value)
                elseif record then
                    unregister(record, true)
                end
            end,
            __len = function()
                return #owner.Records
            end,
            __iter = function()
                return iterate, nil, nil
            end,
            __pairs = function()
                return iterate, nil, nil
            end
        }) :: { [any]: BillboardState }

        table.insert(externalScope, function()
            destroyOwner(owner)
        end)

        return proxy
    end

    heartbeatConnection = RunService.Heartbeat:Connect(function()
        if managerAlive and #registry > 0 then
            scanRegistry()
            reconcile()
            publishDistances()
        end
    end)

    RunService:BindToRenderStep(RENDER_STEP_NAME, RENDER_PRIORITY, updateRendered)

    manager = {
        NewOwner = newOwner
    }

    return manager
end

return function(scope: Fusion.Scope): { [any]: BillboardState }
    local manager = sharedManager
    if not manager then
        manager = createManager()
        sharedManager = manager
    end

    return manager.NewOwner(scope)
end
