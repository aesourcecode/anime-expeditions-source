local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")

local POOL_POSITION = Vector3.new(0, 10e8, 0)
local RENDER_DISTANCE_AHEAD = 125 -- how far ahead to keep sections
local RENDER_DISTANCE_BEHIND = 500 -- how far behind to keep sections before culling
local PLAYER_BOUND_RADIUS = 75 -- Studs away from payload to "stop" the character from being pushed
local PLAYER_BOUND_RADIUS_DEFENSE = 175
local LATENCY_COMPENSATION = 2

local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local function getAnticipationDistance(speed: number, compensationTime: number): number
    return speed * compensationTime * 0.5
end

local Effect = {}
Effect.__index = Effect

type Class = typeof(setmetatable(
    {} :: {
        Map: Instance,
        Parameters: {}?,
        SectionArrived: Signal.Signal<>,
        SectionArrivedOrigin: Signal.Signal<>,
        ValueChanged: Signal.Signal<>,

        Speed: number, -- Current lerped speed
        TargetSpeed: number, -- Static speed the payload is moving towards
        LastSpeedChangeTime: number, -- :GetServerTimeNow timestamp when speed last changed
        TraveledDistance: number, -- Total studs the map has moved since game started
        TraveledTime: number, -- Total seconds the payload was actually moving (speed > 0)
        ActivePathGroup: {}?,

        SectionsHidden: boolean, -- When domain count is changed, set boolean
        ForceSectionUpdate: boolean, -- Force all sections position to update
        DomainCount: number, -- Track domain count, so we can render them in/out

        ActiveSections: {},
        SectionPool: {},
        PendingSection: string?,
        SectionCurrentZ: {},
        Templates: {},

        MapOriginCF: CFrame?,
        BackgroundFolder: Folder,
        SectionFolder: Folder,

        Destroyed: boolean,
        Maid: Maid.Class
    },
    Effect
))

function Effect.new(params: {}?): Class
    local params = params or {}

    local sectionFolder = workspace:FindFirstChild("ExpeditionSections")
    if sectionFolder then
        sectionFolder:Destroy()
    end

    sectionFolder = Instance.new("Folder")
    sectionFolder.Name = "ExpeditionSections"
    sectionFolder.Parent = workspace

    local self = setmetatable({
        Map = nil,
        Parameters = params,
        SectionArrived = Signal.new(),
        SectionArrivedOrigin = Signal.new(),
        ValueChanged = Signal.new(),

        Speed = 0, -- Current lerped speed
        TargetSpeed = 0, -- Static speed the payload is moving towards
        LastSpeedChangeTime = workspace:GetServerTimeNow(), -- :GetServerTimeNow timestamp when speed last changed
        TraveledDistance = 0, -- Total studs the map has moved since game started
        TraveledTime = 0, -- Total seconds the payload was actually moving (speed > 0)
        ActivePathGroup = nil,
        SpeedAtChange = 0,
        SpeedChangedAt = 0,

        SectionsHidden = false,
        ForceSectionUpdate = false,
        DomainCount = 0,

        InitialCheckpointBootstrapped = false,

        ActiveSections = {},
        SpawnedSections = {},
        SectionPool = {},
        SectionCurrentZ = {},
        Templates = {},

        MapOriginCF = nil,
        BackgroundFolder = nil,
        SectionFolder = sectionFolder,

        Destroyed = false,
        Maid = Maid.new()
    }, Effect)

    self.Maid:GiveTask(self.SectionArrived)
    self.Maid:GiveTask(self.SectionArrivedOrigin)
    self.Maid:GiveTask(self.ValueChanged)
    self.Maid:GiveTask(self.SectionFolder)

    self.Maid:GiveTask(task.spawn(function()
        self:Initialize()
    end))

    return self
end

function Effect.SetValue(self: Class, key: string, value: any)
    if self[key] == value then
        return
    end
    self[key] = value
    self.ValueChanged:Fire(key, value)
end

function Effect.Listen(self: Class, key: string, callback: (value: any) -> ()): RBXScriptConnection
    return self.ValueChanged:Connect(function(changedKey: string, value: any)
        if changedKey == key then
            callback(value)
        end
    end)
end

-- Returns studs away the section is, or nil if not yet loaded
function Effect.GetNodeDistance(self: Class, nodeName: string): number?
    local originZ = self.MapOriginCF.Position.Z
    local nodes = {}

    for _, section in self.ActiveSections do
        if section.Name == nodeName and self.SectionCurrentZ[section] then
            table.insert(nodes, self.SectionCurrentZ[section])
        end
    end

    if #nodes == 0 then
        return
    end
    if #nodes == 1 then
        return nodes[1] - originZ
    end

    local closest
    for _, sectionZ in nodes do
        if sectionZ > originZ then
            local dist = sectionZ - originZ
            if not closest or dist < closest then
                closest = dist
            end
        end
    end
    return closest
end

function Effect.WaitForActiveSections(self: Class, timeout: number?)
    local deadline = os.clock() + (timeout or 5)
    while next(self) and #self.ActiveSections <= 0 and os.clock() < deadline do
        task.wait()
    end
end

function Effect.GetActiveSectionPart(self: Class, sectionName: string, partName: string): BasePart?
    -- A previous stop can still be rendered behind the payload. NPCs belong to the newest
    -- queued stop of this type, even before that section is rendered.
    local queue = self.MapReplica and self.MapReplica.Data.SectionQueue
    if queue then
        for index = #queue, 1, -1 do
            local entry = queue[index]
            if entry.Name ~= sectionName then
                continue
            end
            local section = self.SpawnedSections[entry.Id]
            return section and section:FindFirstChild(partName, true)
        end
        return nil
    end

    local originZ = self.MapOriginCF.Position.Z
    local bestSection = nil
    local bestDist = math.huge
    for _, section in self.ActiveSections do
        if section.Name ~= sectionName then
            continue
        end
        local sectionZ = self.SectionCurrentZ[section]
        if not sectionZ then
            continue
        end

        -- Only consider sections ahead of or at the origin
        local dist = math.abs(sectionZ - originZ)
        if dist >= 0 and dist < bestDist then
            bestDist = dist
            bestSection = section
        end
    end

    if not bestSection then
        return
    end
    return bestSection:FindFirstChild(partName, true)
end

function Effect.GetRenderDistanceAhead(self: Class): number
    local status = self.ActivePathGroup and self.ActivePathGroup.Group
    local nodeInfo = status and ExpeditionsInfo.NodeTypes[status]
    return (nodeInfo and nodeInfo.RenderDistanceAhead) or RENDER_DISTANCE_AHEAD
end

function Effect.GetRenderDistanceBehind(self: Class): number
    local status = self.ActivePathGroup and self.ActivePathGroup.Group
    local nodeInfo = status and ExpeditionsInfo.NodeTypes[status]
    return (nodeInfo and nodeInfo.RenderDistanceBehind) or RENDER_DISTANCE_BEHIND
end

function Effect.Initialize(self: Class)
    self.Map = workspace:WaitForChild("Map", 5)
    if not self.Map or not next(self) then
        return
    end

    self.SharedMapAssets = ReplicatedStorage:WaitForChild("SharedMapAssets")
    self.BackgroundFolder = self.SharedMapAssets:WaitForChild("Backgrounds")
    self.MapOriginCF = self.SharedMapAssets:WaitForChild("MapOrigin").CFrame

    for _, model in self.BackgroundFolder:GetChildren() do
        if string.find(model.Name, "Template") then
            table.insert(self.Templates, model)
        end
    end

    self:BuildPool()
    self:HookReplicas()
    self:StartScroll()

    self.Maid:GiveTask(Player.CharacterAdded:Connect(function(character: Model)
        self:BindCharacter(character)
    end))
    if Player.Character then
        self:BindCharacter(Player.Character)
    end

    self.Maid:GiveTask(self.SectionArrivedOrigin:Connect(function(section, triggerZ)
        local sectionName = section and section.Name

        if ExpeditionsInfo.NodeTypes[sectionName] then
            -- Only accept this as the pending stop if it's actually the current target
            -- section. Prevents an unrelated section from firing PendingStopSection while
            -- the real target's own stop is still pending.
            if self.PendingSectionName and sectionName ~= self.PendingSectionName then
                return
            end

            local origin = self.MapOriginCF
            local sectionCF = CFrame.new(origin.Position.X, origin.Position.Y, triggerZ)
                * CFrame.fromMatrix(Vector3.zero, origin.XVector, origin.YVector, origin.ZVector)
            self.LastNodeSection = section
            self.PendingStopSection = section

            Nodes.SEND_GAME_REQUEST:FireSelf("Expedition", "OnNodeArrived", sectionCF)
        end
    end))

    self.Maid:GiveTask(Nodes.DOMAIN_ADDED:Connect(function(domain)
        self.DomainCount = (self.DomainCount or 0) + 1
        self.SectionsHidden = true
    end))

    self.Maid:GiveTask(Nodes.DOMAIN_REMOVED:Connect(function(domain)
        self.DomainCount = math.max((self.DomainCount or 0) - 1, 0)
        if self.DomainCount == 0 then
            self.SectionsHidden = false
            self.ForceSectionUpdate = true
        end
    end))

    -- self.Maid:GiveTask(Nodes.PAYLOAD_SYNC_POSITION:Connect(function(authoritativeCF:
    -- CFrame) -- Find which section the host is referring to by matching the
    -- LastNodeSection local section = self.LastNodeSection if not section then return end

    --  local sectionZ = self.SectionCurrentZ[section] if not sectionZ then return end

    --  -- The authoritative Z is where this section's stop point should be local
    --  stopOffset = section:GetAttribute("StopPointOffset") or 0 local authoritativeZ =
    --  authoritativeCF.Position.Z + stopOffset local currentZ = sectionZ

    --  local drift = currentZ - authoritativeZ if math.abs(drift) < 0.1 then return end

    --  -- Apply correction directly to TraveledDistance -- Speed is at/near 0 at this
    --  point so no visual snap self:SetValue("TraveledDistance", self.TraveledDistance +
    --  drift) end))
end

function Effect.OnStatusChanged(self: Class, newStatus: string)
    if self.Destroyed or self.CurrentStatus == newStatus then
        return
    end

    local previousStatus = self.CurrentStatus
    self.CurrentStatus = newStatus
    self.StatusChangeId = (self.StatusChangeId or 0) + 1
    local changeId = self.StatusChangeId

    if previousStatus then
        local method = Effect[`Toggle{previousStatus}`]
        if method then
            method(self, false)
        end
    end

    if self.Destroyed or self.StatusChangeId ~= changeId then
        return
    end

    local method = Effect[`Toggle{newStatus}`]
    if method then
        method(self, true)
    end
end

function Effect.ToggleEncounter(self: Class, isEnabled: boolean)
    if isEnabled then
        self:CleanupCamera()
    else
        self:SetupCamera()
    end
end

function Effect.ToggleGateParts(self: Class, isEnabled: boolean)
    local parts = CollectionService:GetTagged("ExpeditionGate")
    for _, part in parts do
        part.Transparency = isEnabled and 0 or 1
        part.CanCollide = isEnabled
    end
end

function Effect.ToggleCheckpoint(self: Class, isEnabled: boolean)
    if isEnabled then
        self:ToggleGateParts(true)
        self:CleanupCamera()
    else
        self:ToggleGateParts(false)
        self:SetupCamera()
    end
end

function Effect.ToggleDefense(self: Class, isEnabled: boolean)
    if isEnabled then
        self:CleanupCamera()
    else
        self:SetupCamera()
    end
end
function Effect.ToggleElite(self: Class, isEnabled: boolean)
    if isEnabled then
        self:CleanupCamera()
    else
        self:SetupCamera()
    end
end

function Effect.ToggleTravel(self: Class, isEnabled: boolean)
    if isEnabled then
        self:SetupCamera()
        self:ToggleGateParts(false)
    end
end

function Effect.ToggleAssault(self: Class, isEnabled: boolean)
    if isEnabled then
        self:SetupCamera()
    end
end

function Effect.ToggleBoss(self: Class, isEnabled: boolean)
    if isEnabled then
        self:SetupCamera()
    end
end

function Effect.GetPayloadModel(self: Class)
    if self.PayloadModel and self.PayloadModel.Parent then
        return self.PayloadModel
    end

    local payload = self.Map and self.Map:FindFirstChild("PayloadModel")
    return payload
end

function Effect.HookReplicas(self: Class)
    -- Game Replica
    local gameReplica = Nodes.GET_GAME_REPLICA:InvokeSelf()

    -- self.Maid:GiveTask(gameReplica:OnSet({"TotalNodes"}, function(totalNodes) if
    -- totalNodes == 0 and self.HasBuiltFirstSections then self:Reset() end end))

    self.Maid:GiveTask(gameReplica:OnSet({ "TotalNodes" }, function(totalNodes)
        if
            totalNodes == 0
            and self.HasBuiltFirstSections
            and not gameReplica.Data.Active
            and self.HasPlayedAtLeastOneGame
        then
            task.defer(function()
                if not next(self) then
                    return
                end
                self:Reset()
            end)
        end
    end))

    self.Maid:GiveTask(gameReplica:OnSet({ "Active" }, function(isActive)
        if isActive then
            self.HasPlayedAtLeastOneGame = true
        end
    end))

    self.Maid:GiveTask(gameReplica:OnSet({ "Status" }, function(newStatus)
        if self.Destroyed then
            return
        end

        self:OnStatusChanged(newStatus)
    end))

    local initialStatus = gameReplica.Data.Status
    if initialStatus then
        self:OnStatusChanged(initialStatus)
    end

    -- Map Replica
    local function wireMapReplica(replica)
        self.MapReplica = replica

        self.PathGroups = replica.Data.PathGroups or {}
        self.Maid:GiveTask(replica:OnSet({ "PathGroups" }, function(newGroups)
            self.PathGroups = newGroups or {}
            for _, section in self.ActiveSections do
                self:ApplyPathGroup(section, self.ActivePathGroup)
            end
        end))

        self.PendingSectionName = replica.Data.PendingSection
        self.Maid:GiveTask(replica:OnSet({ "PendingSection" }, function(name)
            self.PendingSectionName = name
        end))

        self:SetValue("TargetSpeed", replica.Data.Speed or 0)
        self:SetValue("SpeedAtChange", self.TargetSpeed)
        self.SpeedChangedAt = replica.Data.SpeedChangedAt or workspace:GetServerTimeNow()

        self.Maid:GiveTask(replica:OnSet({ "Speed" }, function(newSpeed)
            self:SetValue("SpeedAtChange", self.Speed) -- capture current lerped speed
            self:SetValue("TargetSpeed", newSpeed)
            self.SpeedChangedAt = replica.Data.SpeedChangedAt
        end))

        self.Maid:GiveTask(replica:OnSet({ "AuthoritativeStopDistance" }, function(dist)
            if not dist then
                return
            end

            if math.abs(self.TraveledDistance - dist) > 1 then
                self:SetValue("TraveledDistance", dist)
            end

            self.LastTraveled = dist

            -- Fire any ArrivedOrigin triggers missed on lagging clients
            local originZ = self.MapOriginCF.Position.Z
            for _, section in self.ActiveSections do
                if section:GetAttribute("ArrivedOrigin") then
                    continue
                end
                local stopOffset = section:GetAttribute("StopPointOffset")
                if not stopOffset then
                    continue
                end
                local sectionZ = self.SectionCurrentZ[section]
                if not sectionZ then
                    continue
                end
                if sectionZ + stopOffset <= originZ then
                    section:SetAttribute("ArrivedOrigin", true)
                    self.SectionArrivedOrigin:Fire(section, originZ - stopOffset)
                end
            end
        end))

        self.Maid:GiveTask(self.Map.ChildAdded:Connect(function(child)
            if child.Name == "PayloadModel" then
                self:OnPayloadChanged(child)
            end
        end))

        self.Maid:GiveTask(self.Map.ChildRemoved:Connect(function(child)
            if child == self.PayloadModel then
                self:OnPayloadChanged(nil)
            end
        end))

        if not self.PayloadModel then
            local payloadModel = self:GetPayloadModel()
            if payloadModel then
                self:OnPayloadChanged(payloadModel)
            end
        end

        self.ActivePathGroup = replica.Data.ActivePathGroup
        self.Maid:GiveTask(replica:OnSet({ "ActivePathGroup" }, function(data)
            self.ActivePathGroup = data
            for _, section in self.ActiveSections do
                self:ApplyPathGroup(section, data)
            end
        end))

        if not self.HasBuiltFirstSections then
            self.HasBuiltFirstSections = true
            task.defer(function()
                if not next(self) then
                    return
                end
                local queue = replica.Data.SectionQueue or {}
                for _, entry in queue do
                    if entry.Name == "Checkpoint" then
                        local origin = self.MapOriginCF
                        local sectionCF = CFrame.new(origin.Position.X, origin.Position.Y, entry.PlacementZ)
                            * CFrame.fromMatrix(Vector3.zero, origin.XVector, origin.YVector, origin.ZVector)
                        Nodes.SEND_GAME_REQUEST:FireSelf("Expedition", "OnNodeArrived", sectionCF)
                        break
                    end
                end
            end)
        end
    end

    for _, replica in Nodes.GET_ALL_MAP_REPLICAS:InvokeSelf() or {} do
        wireMapReplica(replica)
    end
    self.Maid:GiveTask(Nodes.MAP_REPLICA_READY:Connect(wireMapReplica))
end

-- // Camera
function Effect.SetupCamera(self: Class)
    if not self.Maid or self.Maid.CameraMaid or self.Destroyed then
        return
    end

    local ownerMaid = self.Maid
    local map = self.Map
    self.CameraRequestId = (self.CameraRequestId or 0) + 1
    local requestId = self.CameraRequestId
    local payloadPart = map:WaitForChild("PayloadOrigin", 3)
    local attachment = payloadPart and payloadPart:WaitForChild("Attachment", 3)

    if
        not payloadPart
        or not attachment
        or self.Destroyed
        or self.Maid ~= ownerMaid
        or self.Map ~= map
        or self.CameraRequestId ~= requestId
        or ownerMaid.CameraMaid
    then
        return
    end

    local cameraMaid = Maid.new()
    self.Maid.CameraMaid = cameraMaid

    self.CameraSessionId = (self.CameraSessionId or 0) + 1
    local sessionId = self.CameraSessionId

    Nodes.EXPEDITION_CAMERA_ENABLED:Set(true)
    Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(false, { "ToggleShiftLock" })
    Nodes.TOGGLE_SHIFTLOCK:InvokeSelf(false)

    cameraMaid:Add(function()
        -- Nodes.EXPEDITION_CAMERA_ENABLED:Set(nil)
        Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(true, { "ToggleShiftLock" })
    end)

    local camera = workspace.CurrentCamera
    local baseCFrame = camera.CFrame
    local head = Player.Character and Player.Character:FindFirstChild("Head")
    local baseCFrameRelative = head and CFrame.new(head.Position):ToObjectSpace(baseCFrame)

    Player.CameraMinZoomDistance = 3
    camera.CameraType = Enum.CameraType.Scriptable
    cameraMaid:Add(function()
        Player.CameraMinZoomDistance = 0.5

        if not next(self) or self.Destroyed then
            if self.CameraSessionId == sessionId or self.Destroyed then
                camera.CameraType = Enum.CameraType.Custom
                Nodes.EXPEDITION_CAMERA_ENABLED:Set(nil)
            end
            return
        end

        local currentHead = Player.Character and Player.Character:FindFirstChild("Head")
        local targetCFrame
        if currentHead and baseCFrameRelative then
            targetCFrame = CFrame.new(currentHead.Position):ToWorldSpace(baseCFrameRelative)
        else
            targetCFrame = baseCFrame
        end

        local tween = TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            CFrame = targetCFrame
        })
        tween:Play()
        tween.Completed:Once(function()
            if self.CameraSessionId ~= sessionId then
                return
            end
            camera.CameraType = Enum.CameraType.Custom
            Nodes.EXPEDITION_CAMERA_ENABLED:Set(nil)
        end)
    end)

    local PAN_INFLUENCE = 0.7
    local PAN_LERP_SPEED = 2
    local ZOOM_MIN = 35
    local ZOOM_MAX = 90
    local ZOOM_STEP = 3
    local ZOOM_LERP_SPEED = 6

    local attachmentPos = attachment.WorldPosition
    local baseOffset = attachment:GetAttribute("Offset") or Vector3.new(0, 60, 15)
    local offsetDir = baseOffset.Unit
    local currentZoom = baseOffset.Magnitude -- + 1000
    local targetZoom = baseOffset.Magnitude

    cameraMaid:Add(UserInputService.InputChanged:Connect(function(input, gameProcessed)
        if gameProcessed then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            targetZoom = math.clamp(targetZoom - input.Position.Z * ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)
        end
    end))

    local initialPinchZoom
    cameraMaid:Add(UserInputService.TouchPinch:Connect(function(_, scale, _, state, gameProcessed)
        if gameProcessed then
            return
        end
        if state == Enum.UserInputState.Begin then
            initialPinchZoom = targetZoom
        elseif state == Enum.UserInputState.Change then
            if not initialPinchZoom then
                initialPinchZoom = targetZoom
            end
            targetZoom = math.clamp(initialPinchZoom / scale, ZOOM_MIN, ZOOM_MAX)
        end
    end))

    local fixedRotation = CFrame.lookAt(attachmentPos + baseOffset, attachmentPos).Rotation
    local currentPanOffset = Vector3.zero
    local firstFrame = true

    RunService:BindToRenderStep("ExpeditionCamera", Enum.RenderPriority.Camera.Value, function(dt)
        if Player:GetAttribute("Freecam") then
            return
        end
        if Player:GetAttribute("Spectating") then
            return
        end

        local character = Player and Player.Character
        local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
        if not character or not character.Parent then
            return
        end
        if not humanoidRootPart or not humanoidRootPart.Parent then
            return
        end

        currentZoom = math.lerp(currentZoom, targetZoom, math.min(dt * ZOOM_LERP_SPEED, 1))

        local zoomedOffset = offsetDir * currentZoom
        local baseCamPosition = attachmentPos + zoomedOffset

        local charOffset = humanoidRootPart.Position - attachmentPos
        local targetPanOffset = Vector3.new(charOffset.X * PAN_INFLUENCE, 0, charOffset.Z * PAN_INFLUENCE)

        if firstFrame and (humanoidRootPart.Position - attachmentPos).Magnitude < 200 then
            firstFrame = false
            currentPanOffset = targetPanOffset
        end

        currentPanOffset = targetPanOffset -- currentPanOffset:Lerp(targetPanOffset, math.min(dt * PAN_LERP_SPEED, 1))
        camera.CFrame = CFrame.new(baseCamPosition + currentPanOffset) * fixedRotation
    end)
    cameraMaid:Add(function()
        RunService:UnbindFromRenderStep("ExpeditionCamera")
    end)
end

function Effect.CleanupCamera(self: Class)
    self.CameraRequestId = (self.CameraRequestId or 0) + 1
    self.Maid.CameraMaid = nil
end

-- // Character movement
function Effect.GetBoundRadius(self: Class)
    if self.ActivePathGroup and self.ActivePathGroup.Group == "Defense" then
        return PLAYER_BOUND_RADIUS_DEFENSE
    end
    return PLAYER_BOUND_RADIUS
end

function Effect.BindCharacter(self: Class, character: Model)
    local rootPart = character and character:FindFirstChild("HumanoidRootPart")
    if not rootPart then
        return
    end

    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Include
    local filteredPayload: Model? = nil

    local lastTraveled = self.TraveledDistance
    local function isCharacterOnPayload(): boolean
        if not rootPart or not rootPart.Parent then
            return false
        end
        if not self.PayloadModel then
            return false
        end

        local origin = rootPart.Position
        local direction = Vector3.new(0, -6.5, 0)

        local result = workspace:Raycast(origin, direction, raycastParams)
        return result ~= nil
    end

    self.Maid.CharacterBind = RunService.RenderStepped:Connect(function(delta: number)
        local currentTraveled = self.TraveledDistance
        local delta = currentTraveled - lastTraveled
        lastTraveled = currentTraveled

        if not rootPart or not rootPart.Parent then
            return
        end

        if filteredPayload ~= self.PayloadModel then
            filteredPayload = self.PayloadModel
            raycastParams.FilterDescendantsInstances = if filteredPayload then { filteredPayload } else {}
        end

        local origin = self.MapOriginCF
        local originPos = origin.Position
        local rootPos = rootPart.Position
        local radius = self:GetBoundRadius()

        -- Always apply scroll push first
        local newPos = rootPos - Vector3.new(0, 0, delta > 0 and delta or 0)

        -- Clamp X within radius
        local dx = newPos.X - originPos.X
        if math.abs(dx) > radius then
            newPos = Vector3.new(originPos.X + math.clamp(dx, -radius, radius), newPos.Y, newPos.Z)
        end

        -- Clamp Z so player can't fall behind
        local dz = newPos.Z - originPos.Z
        if math.abs(dz) > radius then
            newPos = Vector3.new(newPos.X, newPos.Y, originPos.Z + math.clamp(dz, -radius, radius))
        end

        if newPos == rootPos or isCharacterOnPayload() then
            return
        end
        rootPart.CFrame = CFrame.new(newPos) * rootPart.CFrame.Rotation
    end)
end

function Effect.UnbindCharacter(self: Class)
    self.Maid.CharacterBind = nil
end

-- // Payload
function Effect.OnPayloadChanged(self: Class, payloadModel: Model)
    local currentModel = self.PayloadModel
    if currentModel == payloadModel then
        return
    end

    self.Maid.PayloadAnimTrack = nil
    self.PayloadAnimationTrack = nil
    self.PayloadSoundTrack = nil
    self.PayloadModel = payloadModel

    if payloadModel ~= nil then
        self.PayloadSoundTrack = payloadModel.Sounds:FindFirstChild("Idle")
        if self.PayloadSoundTrack then
            self.PayloadSoundTrack.Volume = 0
            self.PayloadSoundTrack:Play()
        end

        local animationController = payloadModel:WaitForChild("AnimationController", 3)
        if not animationController then
            return
        end
        local track = animationController:LoadAnimation(payloadModel.Animations.Idle)
        track.Priority = Enum.AnimationPriority.Action
        track.Looped = true
        track:Play()
        track:AdjustSpeed(0)
        self.PayloadAnimationTrack = track
        self.Maid.PayloadAnimTrack = track
    end
end

-- // Section Management
function Effect.GetSectionSize(self: Class, section: Model): number
    return section:GetAttribute("SectionSize")
        or (section.PrimaryPart and section.PrimaryPart.Size.Z)
        or select(2, section:GetBoundingBox()).Z
end

function Effect.WeldToPrimary(self: Class, model: Model)
    local primary = model.PrimaryPart
    if not primary then
        return
    end
    model.Parent = self.SectionFolder

    primary.Anchored = true
    for _, part in model:GetDescendants() do
        if part:IsA("BasePart") and part ~= primary then
            part.Anchored = false
            local weld = Instance.new("WeldConstraint")
            weld.Part0 = primary
            weld.Part1 = part
            weld.Parent = primary
        end
    end

    model:PivotTo(CFrame.new(POOL_POSITION))
    model:SetAttribute("SectionSize", primary.Size.Z)
    model:SetAttribute("IsTemplate", string.find(model.Name, "Template") ~= nil)

    local stopPoint = model:FindFirstChild("StopPoint")
    if stopPoint then
        local localZ = model:GetPivot():PointToObjectSpace(stopPoint.Position).Z
        model:SetAttribute("StopPointOffset", localZ)
    end
end

function Effect.GetSection(self: Class, sectionName: string): Model
    local name = sectionName
    if not name then
        name = self.Templates[1] and self.Templates[1].Name or "Template1"
    end

    if self.SectionPool[name] and #self.SectionPool[name] > 0 then
        return table.remove(self.SectionPool[name])
    end
    local source = self.BackgroundFolder:FindFirstChild(name)
    if not source then
        source = self.Templates[1]
    end
    local clone = source:Clone()
    self:WeldToPrimary(clone)
    return clone
end

function Effect.BuildPool(self: Class)
    for _, template in self.Templates do
        local clone = template:Clone()
        self:WeldToPrimary(clone)
        clone:PivotTo(CFrame.new(POOL_POSITION))
        clone.Parent = self.SectionFolder
        self.SectionPool[template.Name] = self.SectionPool[template.Name] or {}
        table.insert(self.SectionPool[template.Name], clone)
    end

    for _, model in self.BackgroundFolder:GetChildren() do
        if not string.find(model.Name, "Template") then
            local clone = model:Clone()
            self:WeldToPrimary(clone)
            clone:PivotTo(CFrame.new(POOL_POSITION))
            clone.Parent = self.SectionFolder
            self.SectionPool[model.Name] = self.SectionPool[model.Name] or {}
            table.insert(self.SectionPool[model.Name], clone)
        end
    end
end

function Effect.RecycleSection(self: Class, section: Model)
    self.SectionCurrentZ[section] = nil
    section:SetAttribute("Arrived", nil)
    section:SetAttribute("ArrivedOrigin", nil)
    section:SetAttribute("SeenAboveTrigger", nil)

    local index = table.find(self.ActiveSections, section)
    if index then
        table.remove(self.ActiveSections, index)
    end

    self:ApplyPathGroup(section, nil)
    section:PivotTo(CFrame.new(POOL_POSITION))
    self.SectionPool[section.Name] = self.SectionPool[section.Name] or {}
    table.insert(self.SectionPool[section.Name], section)
end

function Effect.ApplyPathGroup(self: Class, section: Model, activePathGroup: {}?)
    for _, child in section:GetChildren() do
        local pathIndex = tonumber(child.Name) or child.Name
        if not pathIndex or not ExpeditionsInfo:IsPathGroup(self.PathGroups or {}, pathIndex) then
            continue
        end

        local isActive = activePathGroup ~= nil and table.find(activePathGroup.Paths, pathIndex) ~= nil
        for _, part in child:GetDescendants() do
            if not part:IsA("BasePart") then
                continue
            end
            if not part:GetAttribute("Transparent") then
                part.Transparency = isActive and 0 or 1
            end
            part.CanCollide = isActive
            part.CanQuery = isActive
        end
    end
end

function Effect.PayloadStopped(self: Class)
    local section = self.LastNodeSection
    if not section then
        return
    end

    local origin = self.MapOriginCF

    local sectionZ = self.SectionCurrentZ[section]
    if not sectionZ then
        local stopOffset = section:GetAttribute("StopPointOffset") or 0
        sectionZ = origin.Position.Z - stopOffset
        -- return
    end

    warn(
        string.format(
            "PayloadStopped fired, section=%s time=%.2f",
            self.LastNodeSection and self.LastNodeSection.Name or "nil",
            workspace:GetServerTimeNow()
        )
    )

    local sectionCF = CFrame.new(origin.Position.X, origin.Position.Y, sectionZ)
        * CFrame.fromMatrix(Vector3.zero, origin.XVector, origin.YVector, origin.ZVector)
    self.LastNodeSection = nil
    Nodes.SEND_GAME_REQUEST:FireSelf("Expedition", "PayloadStopped", sectionCF)
end

-- // Scroll Engine

function Effect.GetSectionSizeByName(self: Class, name: string): number
    local pool = self.SectionPool[name]
    if pool and pool[1] then
        return self:GetSectionSize(pool[1])
    end
    local source = self.BackgroundFolder:FindFirstChild(name)
    if source then
        return self:GetSectionSize(source)
    end
    return 0
end

function Effect.SyncSectionsFromQueue(self: Class)
    if not self.MapReplica then
        return
    end
    local queue = self.MapReplica.Data.SectionQueue or {}
    local originZ = self.MapOriginCF.Position.Z
    local traveled = self.TraveledDistance
    local renderAhead = self:GetRenderDistanceAhead()
    local renderBehind = self:GetRenderDistanceBehind()

    local activeIds = {}

    for _, entry in queue do
        local size = self:GetSectionSizeByName(entry.Name)
        local currentZ = entry.PlacementZ - traveled

        -- Skip outside render bounds
        if currentZ + size / 2 < originZ - renderBehind then
            continue
        end
        if currentZ - size / 2 > originZ + renderAhead then
            continue
        end

        activeIds[entry.Id] = true

        -- Spawn section model if not already spawned
        if not self.SpawnedSections[entry.Id] then
            local section = self:GetSection(entry.Name)
            self.SpawnedSections[entry.Id] = section
            local playerPos = Player.Character
                and Player.Character.PrimaryPart
                and Player.Character.PrimaryPart.Position
            self:ApplyPathGroup(section, self.ActivePathGroup)

            -- Mark initial sections (StopDistance == 0) as already arrived
            if entry.StopDistance and entry.StopDistance <= 0 and not self.InitialCheckpointBootstrapped then
                section:SetAttribute("Arrived", true)
                section:SetAttribute("ArrivedOrigin", true)
                if entry.Name == "Checkpoint" then
                    self.LastNodeSection = section
                    self.PendingStopSection = section
                    self.InitialCheckpointBootstrapped = true
                end
            end

            table.insert(self.ActiveSections, section)
        end

        local section = self.SpawnedSections[entry.Id]
        self.SectionCurrentZ[section] = currentZ
    end

    -- Recycle sections no longer in view
    for entryId, section in self.SpawnedSections do
        if not activeIds[entryId] then
            self.SpawnedSections[entryId] = nil
            self:RecycleSection(section)
        end
    end

    local sectionToEntry = {}
    for _, entry in queue do
        local section = self.SpawnedSections[entry.Id]
        if section then
            sectionToEntry[section] = entry
        end
    end
    return sectionToEntry
end

function Effect.UpdateSections(self: Class)
    local originZ = self.MapOriginCF.Position.Z
    -- Domain hidden: move all sections to pool position
    if self.SectionsHidden then
        local hiddenParts = {}
        local hiddenCFrames = {}
        for _, section in self.ActiveSections do
            if section and section.PrimaryPart then
                table.insert(hiddenParts, section.PrimaryPart)
                table.insert(hiddenCFrames, CFrame.new(POOL_POSITION))
            end
        end
        if #hiddenParts > 0 then
            workspace:BulkMoveTo(hiddenParts, hiddenCFrames, Enum.BulkMoveMode.FireCFrameChanged)
        end
        return
    end

    -- Force restore all section positions (after domain removed)
    if self.ForceSectionUpdate then
        self.ForceSectionUpdate = false
    end

    -- Sync which sections should exist from server queue
    local sectionToEntry = self:SyncSectionsFromQueue()

    -- Build BulkMoveTo batch and fire arrival triggers
    local parts = {}
    local cframes = {}
    local traveled = self.TraveledDistance
    local queue = self.MapReplica and self.MapReplica.Data.SectionQueue or {}

    for _, section in self.ActiveSections do
        if not section or not section.PrimaryPart then
            continue
        end
        local z = self.SectionCurrentZ[section]
        if not z then
            continue
        end

        table.insert(parts, section.PrimaryPart)
        table.insert(
            cframes,
            CFrame.new(self.MapOriginCF.Position.X, self.MapOriginCF.Position.Y, z)
                * CFrame.fromMatrix(
                    Vector3.zero,
                    self.MapOriginCF.XVector,
                    self.MapOriginCF.YVector,
                    self.MapOriginCF.ZVector
                )
        )

        -- Arrival triggers
        local size = self:GetSectionSize(section)
        local backEdge = z - size / 2

        if backEdge < originZ and not section:GetAttribute("Arrived") then
            section:SetAttribute("Arrived", true)
            self.SectionArrived:Fire(section)
        end

        local entry = sectionToEntry[section]
        if entry and entry.StopOffset and not section:GetAttribute("ArrivedOrigin") then
            local stopOffset = entry.StopOffset
            local triggerZ = originZ - stopOffset

            local anticipation = getAnticipationDistance(self.Speed, LATENCY_COMPENSATION)
            local earlyTriggerZ = triggerZ + anticipation + 2

            if z > earlyTriggerZ then
                section:SetAttribute("SeenAboveTrigger", true)
            elseif section:GetAttribute("SeenAboveTrigger") then
                section:SetAttribute("ArrivedOrigin", true)
                self.SectionArrivedOrigin:Fire(section, triggerZ)
            end
        end
    end

    if #parts > 0 then
        workspace:BulkMoveTo(parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
    end
end

function Effect.StartScroll(self: Class)
    local originZ = self.MapOriginCF.Position.Z
    self.LastTraveled = 0
    local lastAnimSpeed = -1
    local ANIM_SPEED_SCALE = 0.035

    local MOVEMENT_EPSILON = 0.05 -- studs of change below which we treat TraveledDistance as noise
    local STILLNESS_CONFIRM = 1 -- seconds both gates must independently hold before firing
    local lastTraveledCheckValue = nil
    local lastTraveledChangeTime = os.clock()
    local lastZeroSpeedSince = nil -- how long TargetSpeed has been continuously 0; nil while nonzero

    self.Maid:GiveTask(RunService.Heartbeat:Connect(function(dt)
        -- Speed lerp
        local currentSpeed = self.Speed
        local targetSpeed = self.TargetSpeed
        local decayRate = 2.5 -- higher = snappier, lower = smoother

        local newSpeed = currentSpeed + (targetSpeed - currentSpeed) * math.min(dt * decayRate, 1)
        if math.abs(newSpeed - targetSpeed) < 0.05 then
            newSpeed = targetSpeed
        end
        self:SetValue("Speed", newSpeed)

        -- Distance from SpeedRecord
        local traveled = self.TraveledDistance
        if self.MapReplica then
            traveled =
                ExpeditionsInfo:ComputeTraveledDistance(self.MapReplica.Data.SpeedRecord, workspace:GetServerTimeNow())
            self:SetValue("TraveledDistance", traveled)
        end

        if self.Speed > 0 then
            self:SetValue("TraveledTime", self.TraveledTime + dt)
        end

        -- Stopped detection
        if lastTraveledCheckValue == nil or math.abs(traveled - lastTraveledCheckValue) > MOVEMENT_EPSILON then
            lastTraveledCheckValue = traveled
            lastTraveledChangeTime = os.clock()
        end

        if targetSpeed == 0 then
            if lastZeroSpeedSince == nil then
                lastZeroSpeedSince = os.clock()
            end
        else
            lastZeroSpeedSince = nil
        end

        local speedHasBeenZeroLongEnough = lastZeroSpeedSince ~= nil
            and (os.clock() - lastZeroSpeedSince) >= STILLNESS_CONFIRM
        local positionHasBeenFlatLongEnough = (os.clock() - lastTraveledChangeTime) >= STILLNESS_CONFIRM

        if self.PendingStopSection and speedHasBeenZeroLongEnough and positionHasBeenFlatLongEnough then
            local section = self.PendingStopSection
            local currentZ = self.SectionCurrentZ[section]

            if currentZ then
                local stopOffset = section:GetAttribute("StopPointOffset") or 0
                local triggerZ = originZ - stopOffset
                local drift = currentZ - triggerZ

                -- Corrects whatever the anticipation buffer didn't perfectly cancel.
                if math.abs(drift) > 0.01 then
                    self:SetValue("TraveledDistance", self.TraveledDistance + drift)
                end
            end

            self.PendingStopSection = nil
            self:PayloadStopped()
        end

        -- Animation
        if self.PayloadAnimationTrack and self.PayloadAnimationTrack.IsPlaying then
            local animSpeed = self.Speed * ANIM_SPEED_SCALE
            if math.abs(animSpeed - lastAnimSpeed) > 0.01 then
                self.PayloadAnimationTrack:AdjustSpeed(animSpeed)
                lastAnimSpeed = animSpeed
            end
        end
    end))

    self.Maid:GiveTask(RunService.PreRender:Connect(function()
        self:UpdateSections()
    end))
end

-- // Destroy / Reset
function Effect.Reset(self: Class)
    self.LastReset = os.clock()

    for i = #self.ActiveSections, 1, -1 do
        local section = self.ActiveSections[i]
        if section then
            self.SectionCurrentZ[section] = nil
            section:SetAttribute("Arrived", nil)
            section:SetAttribute("ArrivedOrigin", nil)
            section:SetAttribute("SeenAboveTrigger", nil)
            section:PivotTo(CFrame.new(POOL_POSITION))
            self.SectionPool[section.Name] = self.SectionPool[section.Name] or {}
            table.insert(self.SectionPool[section.Name], section)
        end
    end

    table.clear(self.ActiveSections)
    table.clear(self.SpawnedSections)
    self.SectionCurrentZ = {}
    self.TraveledDistance = 0
    self.LastTraveled = 0
    self.TraveledTime = 0
    self.Speed = 0
    self.TargetSpeed = 0
    self.SpeedAtChange = 0
    self.SpeedChangedAt = workspace:GetServerTimeNow()
    self.LastNodeSection = nil
    self.PendingStopSection = nil

    self.CurrentStatus = nil
    local gameReplica = Nodes.GET_GAME_REPLICA:InvokeSelf()
    local currentStatus = gameReplica and gameReplica.Data.Status
    if currentStatus then
        self:OnStatusChanged(currentStatus)
    end
    -- No BuildFirstSections — server queue handles initial state
end

function Effect.Destroy(self: Class)
    self.Destroyed = true

    for _, section in self.ActiveSections do
        if section and section.Parent then
            section:Destroy()
        end
    end
    for _, pool in self.SectionPool do
        for _, section in pool do
            section:Destroy()
        end
    end

    self.Maid:Destroy()

    task.delay(1, function()
        local gamemodeEffectClass = Nodes.GET_GAMEMODE_EFFECT_CLASS:InvokeSelf()
        if gamemodeEffectClass and gamemodeEffectClass:GetEffect(script.Name) then
            return
        end

        RunService:UnbindFromRenderStep("ExpeditionCamera")
        Camera.CameraType = Enum.CameraType.Custom
    end)

    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
