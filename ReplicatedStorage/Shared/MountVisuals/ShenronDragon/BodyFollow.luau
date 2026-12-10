local BodyFollow = {}
BodyFollow.__index = BodyFollow

local EPSILON = 0.0001

local function response(rate: number, deltaTime: number): number
    return 1 - math.exp(-rate * deltaTime)
end

local function rotateTowards(from: Vector3, to: Vector3, maxAngle: number, up: Vector3): Vector3
    local angle = math.acos(math.clamp(from:Dot(to), -1, 1))
    if angle < EPSILON then
        return to
    end
    local axis = from:Cross(to)
    if axis.Magnitude < EPSILON then
        axis = up - from * up:Dot(from)
        if axis.Magnitude < EPSILON then
            axis = from:Cross(Vector3.xAxis)
        end
    end
    return CFrame.fromAxisAngle(axis.Unit, math.min(angle, maxAngle)):VectorToWorldSpace(from).Unit
end

local function facingBack(position: Vector3, back: Vector3, up: Vector3): CFrame
    local projectedUp = up - back * up:Dot(back)
    if projectedUp.Magnitude < EPSILON then
        local fallback = math.abs(back.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis
        projectedUp = fallback - back * fallback:Dot(back)
    end
    return CFrame.lookAt(position, position - back, projectedUp.Unit)
end

local function transportRotation(rotation: CFrame, back: Vector3): CFrame
    local from = rotation.ZVector
    local axis = from:Cross(back)
    local angle = math.acos(math.clamp(from:Dot(back), -1, 1))
    if angle < EPSILON then
        return rotation
    end
    if axis.Magnitude < EPSILON then
        axis = rotation.UpVector
    end
    return CFrame.fromAxisAngle(axis.Unit, angle) * rotation
end

function BodyFollow.new(model: Model, settings)
    local root = model:FindFirstChild("RootPart")
    local tail = root and root:FindFirstChild("tail", true)
    local head = root and root:FindFirstChild("head", true)
    if not root or not root:IsA("BasePart") or not tail or not tail:IsA("Bone") or not head or not head:IsA("Bone") then
        return nil
    end

    -- Reconstruct the bind pose; world bone frames can already include a parent's
    -- animation.
    local bindFrames = {}
    local function bindFrame(bone: Bone): CFrame
        if bindFrames[bone] then
            return bindFrames[bone]
        end
        local parent = bone.Parent
        local parentFrame = parent:IsA("Bone") and bindFrame(parent) or root.CFrame:ToObjectSpace(parent.CFrame)
        local frame = parentFrame * bone.CFrame
        bindFrames[bone] = frame
        return frame
    end

    local self = setmetatable({
        Root = root,
        Settings = settings,
        Tail = {},
        Neck = {},
        Arms = {},
        Fingers = {},
        OriginalTransforms = {},
        HeadMotors = {},
        Head = head,
        HeadRest = bindFrame(head),
        History = {},
        HistoryHead = 0,
        HistoryCount = 0,
        Distance = 0,
        SampleRemainder = 0,
        Phase = 0,
        SpeedRatio = 0,
        IdleTime = 0,
        Age = 0,
        HeadPitch = 0,
        HeadYaw = 0
    }, BodyFollow)

    local current = tail
    local length = 0
    local maxLength = 0
    while current do
        local nextBone = nil
        for _, child in current:GetChildren() do
            if child:IsA("Bone") and child.Name:match("^tail%.%d+$") then
                nextBone = child
                break
            end
        end
        local restWorld = root.CFrame * bindFrame(current)
        local offset = nextBone and ((root.CFrame * bindFrame(nextBone)).Position - restWorld.Position)
        local segmentLength = offset and offset.Magnitude or maxLength
        if segmentLength < EPSILON then
            return nil
        end
        local back = offset and offset.Unit or self.Tail[#self.Tail].Direction
        local restFrame = facingBack(restWorld.Position, back, root.CFrame.UpVector)
        table.insert(self.Tail, {
            Bone = current,
            Distance = length,
            Length = segmentLength,
            Rotation = restFrame.Rotation:ToObjectSpace(restWorld.Rotation),
            Direction = back
        })
        self.OriginalTransforms[current] = current.Transform
        length += segmentLength
        maxLength = math.max(maxLength, segmentLength)
        current = nextBone
    end

    self.Length = length
    self.Scale = model:GetScale()
    self.Spacing = math.max(settings.TrailSpacing * self.Scale, 0.1)
    self.Capacity = math.ceil((length + maxLength * 3) / self.Spacing) + 4
    self.AnchorRest = bindFrame(tail)

    for _, name in { "neck", "neck.001", "head" } do
        local bone = root:FindFirstChild(name, true)
        if bone and bone:IsA("Bone") then
            self.OriginalTransforms[bone] = bone.Transform
            table.insert(self.Neck, { Bone = bone, Rotation = bindFrame(bone).Rotation })
        end
    end

    for _, side in { "R", "L" } do
        for index, name in { "upperarm", "lowerarm", "hand" } do
            local bone = root:FindFirstChild(side .. "." .. name, true)
            if bone and bone:IsA("Bone") then
                self.OriginalTransforms[bone] = bone.Transform
                table.insert(self.Arms, { Bone = bone, Index = index, Side = side == "R" and 1 or -1 })
            end
        end
        for _, finger in { "index", "thumb", "pinky", "middle" } do
            for segment = 0, 3 do
                local suffix = segment == 0 and "" or string.format(".%03d", segment)
                local bone = root:FindFirstChild(side .. "." .. finger .. suffix, true)
                if bone and bone:IsA("Bone") then
                    self.OriginalTransforms[bone] = bone.Transform
                    table.insert(self.Fingers, bone)
                end
            end
        end
    end

    for _, name in { "gg", "gg.001" } do
        local mesh = model:FindFirstChild(name)
        local motor = mesh and mesh:FindFirstChildOfClass("Motor6D")
        if motor and motor.Part0 then
            table.insert(self.HeadMotors, { Motor = motor, C0 = motor.C0 })
        end
    end

    self:Reset()
    return self
end

function BodyFollow.PushSample(self, frame: CFrame, distance: number)
    self.HistoryHead = self.HistoryHead % self.Capacity + 1
    self.History[self.HistoryHead] = { Frame = frame, Distance = distance }
    self.HistoryCount = math.min(self.HistoryCount + 1, self.Capacity)
end

function BodyFollow.Reset(self)
    local rootFrame = self.Root.CFrame
    local anchor = rootFrame * self.AnchorRest.Position
    local frame = CFrame.new(anchor) * rootFrame.Rotation
    self.HistoryHead = 0
    self.HistoryCount = 0
    self.Distance = 0
    self.SampleRemainder = 0
    self.SpeedRatio = 0
    self.IdleTime = 0
    self.IdleCurve = nil
    self.IdleRelaxation = 1
    self.Age = 0
    self.HeadYaw = 0
    self.HeadPitch = 0
    self.LastFrame = frame
    for index = self.Capacity - 1, 0, -1 do
        local distance = index * self.Spacing
        self:PushSample(frame + frame.ZVector * distance, -distance)
    end
    for _, segment in self.Tail do
        segment.Direction = frame.ZVector
    end
end

function BodyFollow.TranslateHistory(self, offset: Vector3)
    self.LastFrame += offset
    for _, sample in self.History do
        sample.Frame += offset
    end
end

-- Presentation turns carry the existing trail rigidly instead of simulating flight.
function BodyFollow.TransformHistory(self, delta: CFrame)
    self.LastFrame = delta * self.LastFrame
    for _, sample in self.History do
        sample.Frame = delta * sample.Frame
    end
    for _, segment in self.Tail do
        segment.Direction = delta:VectorToWorldSpace(segment.Direction)
    end
end

function BodyFollow.StraightenHistory(self, deltaTime: number)
    local frame = self.LastFrame
    if not self.IdleCurve then
        self.IdleCurve = {}
        local previous = frame.Position
        local rotation = frame.Rotation
        for offset = 0, self.HistoryCount - 1 do
            local index = (self.HistoryHead - offset - 1) % self.Capacity + 1
            local sample = self.History[index]
            local delta = sample.Frame.Position - previous
            local direction = delta.Magnitude > EPSILON and delta.Unit or rotation.ZVector
            local nextRotation = transportRotation(rotation, direction)
            table.insert(self.IdleCurve, {
                Sample = sample,
                Bend = rotation:ToObjectSpace(nextRotation),
                Orientation = nextRotation:ToObjectSpace(sample.Frame.Rotation)
            })
            previous = sample.Frame.Position
            rotation = nextRotation
        end
    end
    self.IdleRelaxation *= math.exp(-self.Settings.IdleStraightenResponse * deltaTime)
    local previous = frame.Position
    local previousDistance = self.Distance
    local rotation = frame.Rotation
    for _, entry in self.IdleCurve do
        local sample = entry.Sample
        local span = previousDistance - sample.Distance
        rotation *= CFrame.identity:Lerp(entry.Bend, self.IdleRelaxation)
        -- Relax successive bends to preserve the winding of a coil, then rebuild at
        -- unchanged arc lengths.
        local position = previous + rotation.ZVector * span
        sample.Frame = CFrame.new(position) * rotation * CFrame.identity:Lerp(entry.Orientation, self.IdleRelaxation)
        previous = position
        previousDistance = sample.Distance
    end
end

function BodyFollow.Record(self, frame: CFrame)
    local delta = frame.Position - self.LastFrame.Position
    local distance = delta.Magnitude
    if distance > EPSILON then
        local nextDistance = self.Spacing - self.SampleRemainder
        while nextDistance <= distance do
            self:PushSample(self.LastFrame:Lerp(frame, nextDistance / distance), self.Distance + nextDistance)
            nextDistance += self.Spacing
        end
        self.SampleRemainder = (self.SampleRemainder + distance) % self.Spacing
        self.Distance += distance
    end
    self.LastFrame = frame
end

-- Distances are measured along the traveled path, so spacing is independent of speed and
-- frame rate.
function BodyFollow.Sample(self, distance: number, startOffset: number?): (CFrame, number)
    local target = self.Distance - distance
    local newerFrame = self.LastFrame
    local newerDistance = self.Distance
    local first = startOffset or 0
    if first > 0 then
        local newer = self.History[(self.HistoryHead - first) % self.Capacity + 1]
        newerFrame = newer.Frame
        newerDistance = newer.Distance
    end
    for offset = first, self.HistoryCount - 1 do
        local index = (self.HistoryHead - offset - 1) % self.Capacity + 1
        local sample = self.History[index]
        if sample.Distance <= target then
            local span = newerDistance - sample.Distance
            local alpha = span > EPSILON and math.clamp((target - sample.Distance) / span, 0, 1) or 0
            return sample.Frame:Lerp(newerFrame, alpha), offset
        end
        newerFrame = sample.Frame
        newerDistance = sample.Distance
    end
    return newerFrame, self.HistoryCount - 1
end

function BodyFollow.Step(self, deltaTime: number, mountSpeed: number, focusDirection: Vector3?)
    if deltaTime <= 0 or not self.Root.Parent then
        return
    end
    local settings = self.Settings
    local rootFrame = self.Root.CFrame
    local anchor = rootFrame * self.AnchorRest.Position
    local frame = CFrame.new(anchor) * rootFrame.Rotation
    local displacement = anchor - self.LastFrame.Position
    local distance = displacement.Magnitude
    if
        deltaTime > settings.ResetAfterSeconds
        or distance > math.max(settings.TeleportDistance * self.Scale, mountSpeed * deltaTime * 4)
    then
        self:Reset()
        displacement = Vector3.zero
        distance = 0
    end
    local horizontalSpeed = Vector3.new(displacement.X, 0, displacement.Z).Magnitude / deltaTime
    local hovering = horizontalSpeed < settings.IdleSpeedThreshold * math.max(mountSpeed, 1)
    if hovering then
        -- Automatic hover lift and tiny corrections carry the whole body; they are not a
        -- flight trail.
        self:TranslateHistory(displacement)
        distance = 0
    end
    self:Record(frame)
    self.IdleTime = hovering and self.IdleTime + deltaTime or 0
    if not hovering then
        self.IdleCurve = nil
        self.IdleRelaxation = 1
    end
    if self.IdleTime > settings.IdleDelay then
        self:StraightenHistory(deltaTime)
    end
    self.Age += deltaTime
    local startAlpha = math.clamp(self.Age / settings.MountBlendTime, 0, 1)
    local poseBlend = startAlpha * startAlpha * (3 - 2 * startAlpha)
    local speedRatio = math.clamp(distance / deltaTime / math.max(mountSpeed, 1), 0, 1)
    self.SpeedRatio += (speedRatio - self.SpeedRatio) * response(settings.SpeedResponse, deltaTime)
    self.Phase = (
        self.Phase
        + deltaTime * (settings.BaseFrequency + settings.MaxFrequencyBoost * self.SpeedRatio) * 2 * math.pi
    ) % (2 * math.pi)

    local targetPitch, targetYaw = 0, 0
    if focusDirection then
        local localLook = rootFrame:VectorToObjectSpace(focusDirection)
        targetPitch = math.clamp(
            math.asin(math.clamp(localLook.Y, -1, 1)),
            -math.rad(settings.HeadTrackMaxPitchDegrees),
            math.rad(settings.HeadTrackMaxPitchDegrees)
        )
        targetYaw = math.clamp(
            math.atan2(-localLook.X, -localLook.Z),
            -math.rad(settings.HeadTrackMaxYawDegrees),
            math.rad(settings.HeadTrackMaxYawDegrees)
        )
    end
    local headAlpha = response(settings.HeadResponse, deltaTime)
    self.HeadPitch += (targetPitch - self.HeadPitch) * headAlpha
    self.HeadYaw += (targetYaw - self.HeadYaw) * headAlpha
    for index, segment in self.Neck do
        local bone = segment.Bone
        local parent = bone.Parent
        local parentFrame = parent:IsA("Bone") and parent.TransformedWorldCFrame or rootFrame
        local base = parentFrame * bone.CFrame
        local weight = index / #self.Neck * poseBlend
        local sway = math.sin(self.Phase - weight * 0.8) * math.rad(settings.NeckAmplitudeDegrees) * weight
        local rotation = rootFrame.Rotation
            * CFrame.Angles(self.HeadPitch * weight, self.HeadYaw * weight + sway, 0)
            * segment.Rotation
        bone.Transform = base:ToObjectSpace(CFrame.new(base.Position) * rotation)
    end

    local amplitude = (settings.IdleAmplitudeRatio + (1 - settings.IdleAmplitudeRatio) * self.SpeedRatio)
        * self.Scale
        * poseBlend
    local previousDirection = frame.ZVector
    local previousRotation = frame.Rotation
    local directionAlpha = response(settings.FollowResponse, deltaTime)
    local sampleCursor = 0
    for index, segment in self.Tail do
        local bone = segment.Bone
        local parent = bone.Parent
        local parentFrame = parent:IsA("Bone") and parent.TransformedWorldCFrame or rootFrame
        local base = parentFrame * bone.CFrame
        local behind = segment.Distance + segment.Length
        local pathFrame
        pathFrame, sampleCursor = self:Sample(behind, sampleCursor)
        local alpha = math.clamp(behind / self.Length, 0, 1)
        local envelope = alpha * alpha * (3 - 2 * alpha)
        local wavePhase = self.Phase - alpha * settings.WaveCount * 2 * math.pi
        local target = pathFrame.Position
            + pathFrame.RightVector * math.sin(wavePhase) * settings.LateralAmplitude * amplitude * envelope
            + pathFrame.UpVector * math.sin(wavePhase + 0.8) * settings.VerticalAmplitude * amplitude * envelope
        local offset = target - base.Position
        local desired = offset.Magnitude > EPSILON and offset.Unit or previousDirection
        local angle = math.acos(math.clamp(segment.Direction:Dot(desired), -1, 1))
        local direction = rotateTowards(segment.Direction, desired, angle * directionAlpha, pathFrame.UpVector)
        local bendLimit = math.rad(index == 1 and settings.MaxRootBendDegrees or settings.MaxJointBendDegrees)
        direction = rotateTowards(previousDirection, direction, bendLimit, pathFrame.UpVector)
        -- Transport the preceding frame to avoid 180-degree roll flips on steep portions
        -- of the trail.
        local rotation = transportRotation(previousRotation, direction)
        local world = CFrame.new(base.Position) * rotation * segment.Rotation
        -- Cancel the parent's turn in world space instead of adding the same bend at
        -- every joint.
        bone.Transform = base:ToObjectSpace(world)
        segment.Direction = direction
        previousDirection = direction
        previousRotation = rotation
    end

    for _, arm in self.Arms do
        local alpha = (arm.Index - 1) / 2
        local swing = math.sin(self.Phase - arm.Index * 0.55)
            * math.rad(settings.ArmAmplitudeDegrees)
            * (1 - alpha * 0.65)
        local bias = math.rad(settings.ArmRestBiasDegrees) * (1 - alpha)
        arm.Bone.Transform = self.OriginalTransforms[arm.Bone]
            * CFrame.Angles(bias * poseBlend, 0, swing * arm.Side * poseBlend)
    end
    for _, bone in self.Fingers do
        bone.Transform = self.OriginalTransforms[bone]
            * CFrame.Angles(math.rad(settings.FingerCurlDegrees) * poseBlend, 0, 0)
    end

    local headDelta = self.Head.TransformedWorldCFrame * (rootFrame * self.HeadRest):Inverse()
    for _, entry in self.HeadMotors do
        local motor = entry.Motor
        if motor.Part0 then
            local partFrame = motor.Part0.CFrame
            motor.C0 = partFrame:ToObjectSpace(headDelta * partFrame * entry.C0)
        end
    end
end

function BodyFollow.Destroy(self)
    for bone, original in self.OriginalTransforms do
        if bone.Parent then
            bone.Transform = original
        end
    end
    for _, entry in self.HeadMotors do
        if entry.Motor.Parent then
            entry.Motor.C0 = entry.C0
        end
    end
    table.clear(self.History)
    self.IdleCurve = nil
end

return BodyFollow
