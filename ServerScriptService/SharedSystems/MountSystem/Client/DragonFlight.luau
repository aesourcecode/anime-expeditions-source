local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage.Nodes)

local DragonFlight = {}

-- Camera-steered free flight shared by dragon mounts. Body animation (bones, procedural
-- follow) is left to each mount; this only moves, turns and leans the rider's root.
-- getSpeed is read every frame so mounts with a sprint speed can change it mid-flight.
function DragonFlight.Setup(
    maid,
    player: Player,
    humanoid: Humanoid,
    root: BasePart,
    settings: { Flight: {}, Turning: {}, Lean: {} },
    getSpeed: () -> number
)
    DragonFlight.SetupMovement(maid, player, humanoid, root, settings, getSpeed)
    DragonFlight.SetupTurning(maid, player, humanoid, root, settings, getSpeed)
end

function DragonFlight.SetupMovement(
    maid,
    player: Player,
    humanoid: Humanoid,
    root: BasePart,
    settings: { Flight: {}, Lean: {} },
    getSpeed: () -> number
)
    local FlightSettings = settings.Flight
    local LeanSettings = settings.Lean

    local TORSO_LEAN_MAX = math.rad(LeanSettings.TorsoLeanMaxDegrees)
    local MIN_HOVER_HEIGHT = FlightSettings.MinHoverHeight
    local MAX_FLIGHT_HEIGHT = FlightSettings.MaxFlightHeight
    local GROUND_RAY_DISTANCE = FlightSettings.GroundRayDistance
    local EASE_ZONE = FlightSettings.EaseZone
    local CORRECTION_GAIN = FlightSettings.CorrectionGain

    local attachment = Instance.new("Attachment")
    attachment.Name = "FlightAttachment"
    attachment.Parent = root

    local flightVelocity = Instance.new("LinearVelocity")
    flightVelocity.Name = "FlightVelocity"
    flightVelocity.Attachment0 = attachment
    flightVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
    flightVelocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
    flightVelocity.MaxAxesForce = Vector3.new(0, math.max(root.AssemblyMass * workspace.Gravity * 3, 20000), 0)
    flightVelocity.VectorVelocity = Vector3.zero
    flightVelocity.Parent = attachment

    maid:GiveTasks(attachment, flightVelocity)

    local forwardAttachment = Instance.new("Attachment")
    forwardAttachment.Name = "ForwardFlightAttachment"
    forwardAttachment.Parent = root

    local forwardVelocity = Instance.new("LinearVelocity")
    forwardVelocity.Name = "ForwardFlightVelocity"
    forwardVelocity.Attachment0 = forwardAttachment
    forwardVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
    forwardVelocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
    forwardVelocity.MaxAxesForce = Vector3.new(math.huge, 0, math.huge)
    forwardVelocity.VectorVelocity = Vector3.zero
    forwardVelocity.Parent = forwardAttachment

    maid:GiveTasks(forwardAttachment, forwardVelocity)
    maid:GiveTask(function()
        player:SetAttribute("Momentum_Roll_Factor", nil)
    end)

    local groundRaycastParams = RaycastParams.new()
    groundRaycastParams.FilterType = Enum.RaycastFilterType.Exclude
    groundRaycastParams.FilterDescendantsInstances = { root.Parent }

    local function raycastGroundY(): number?
        local raycastResult =
            workspace:Raycast(root.Position, Vector3.new(0, -GROUND_RAY_DISTANCE, 0), groundRaycastParams)
        return raycastResult and raycastResult.Position.Y or nil
    end

    local function easedSpeed(target: number, distanceToLimit: number): number
        if distanceToLimit <= 0 then
            return 0
        elseif distanceToLimit >= EASE_ZONE then
            return target
        end
        return target * (distanceToLimit / EASE_ZONE)
    end

    -- Optional easing of vertical speed (e.g. the climb to hover height after mounting).
    -- Without it, vertical speed changes instantly.
    local VERTICAL_RESPONSE = FlightSettings.VerticalResponse
    local currentVerticalSpeed = 0
    local function smoothVertical(target: number, deltaTime: number): number
        if not VERTICAL_RESPONSE then
            return target
        end
        currentVerticalSpeed += (target - currentVerticalSpeed) * (1 - math.exp(-VERTICAL_RESPONSE * deltaTime))
        return currentVerticalSpeed
    end

    local currentVelocity = Vector3.zero

    maid:GiveTask(RunService.Heartbeat:Connect(function(deltaTime: number)
        if not root or not root.Parent or not humanoid or not humanoid.Parent then
            return
        end

        local forwardSpeed = getSpeed()
        local strafeSpeed = forwardSpeed * FlightSettings.StrafeSpeedMultiplier
        local movementAccel = forwardSpeed / FlightSettings.MovementAccelDivisor
        local maxCorrectionSpeed = forwardSpeed * FlightSettings.MaxCorrectionSpeedMultiplier

        local camera = workspace.CurrentCamera
        local camCFrame = camera and camera.CFrame or root.CFrame
        local camLook = camCFrame.LookVector
        local camRight = camCFrame.RightVector

        local flatForward = Vector3.new(camLook.X, 0, camLook.Z)
        flatForward = flatForward.Magnitude > 0.001 and flatForward.Unit or Vector3.zero
        local flatRight = Vector3.new(camRight.X, 0, camRight.Z)
        flatRight = flatRight.Magnitude > 0.001 and flatRight.Unit or Vector3.zero

        local moveDirection = humanoid.MoveDirection
        local forwardInput = moveDirection:Dot(flatForward)
        local strafeInput = moveDirection:Dot(flatRight)

        local desiredVelocity = flatForward * forwardInput * forwardSpeed + flatRight * strafeInput * strafeSpeed
        local velocityDelta = desiredVelocity - currentVelocity
        local maxDelta = movementAccel * deltaTime
        if velocityDelta.Magnitude > maxDelta then
            currentVelocity += velocityDelta.Unit * maxDelta
        else
            currentVelocity = desiredVelocity
        end

        local currentForward = currentVelocity:Dot(flatForward)
        local strafeRatio = math.clamp(currentVelocity:Dot(flatRight) / strafeSpeed, -1, 1)
        player:SetAttribute("Momentum_Roll_Factor", strafeRatio * TORSO_LEAN_MAX)

        local verticalTarget = camLook.Y * currentForward
        forwardVelocity.VectorVelocity = currentVelocity

        local groundY = raycastGroundY()
        if not groundY then
            flightVelocity.VectorVelocity = Vector3.new(0, smoothVertical(verticalTarget, deltaTime), 0)
            return
        end

        local ceiling = groundY + MAX_FLIGHT_HEIGHT
        local floor = groundY + MIN_HOVER_HEIGHT
        local aboveCeiling = root.Position.Y - ceiling
        local belowFloor = floor - root.Position.Y

        local velocityY: number
        if aboveCeiling > 0 then
            velocityY = -math.min(aboveCeiling * CORRECTION_GAIN, maxCorrectionSpeed)
        elseif belowFloor > 0 then
            velocityY = math.min(belowFloor * CORRECTION_GAIN, maxCorrectionSpeed)
        elseif verticalTarget > 0 then
            velocityY = easedSpeed(verticalTarget, ceiling - root.Position.Y)
        elseif verticalTarget < 0 then
            velocityY = -easedSpeed(-verticalTarget, root.Position.Y - floor)
        else
            velocityY = 0
        end

        flightVelocity.VectorVelocity = Vector3.new(0, smoothVertical(velocityY, deltaTime), 0)
    end))
end

function DragonFlight.SetupTurning(
    maid,
    player: Player,
    humanoid: Humanoid,
    root: BasePart,
    settings: { Turning: {}, Lean: {} },
    getSpeed: () -> number
)
    local TurningSettings = settings.Turning
    local LeanSettings = settings.Lean

    local ALIGN_RESPONSIVENESS = TurningSettings.AlignResponsiveness
    local MAX_ANGULAR_VELOCITY = math.rad(TurningSettings.MaxAngularVelocityDegrees)
    local MAX_FLIGHT_PITCH = math.rad(TurningSettings.MaxFlightPitchDegrees)

    local MAX_LEAN = math.rad(LeanSettings.MaxLeanDegrees)
    local LEAN_GAP = math.rad(LeanSettings.LeanGapDegrees)
    local LEAN_RESPONSE = LeanSettings.LeanResponse

    player:SetAttribute("Momentum_Lean_Factor", LeanSettings.TorsoMomentumFactor)

    Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(false, { "ToggleShiftLock" })
    Nodes.TOGGLE_SHIFTLOCK:InvokeSelf(false)

    local originalAutoRotate = humanoid.AutoRotate
    humanoid.AutoRotate = false
    maid:GiveTask(function()
        player:SetAttribute("Momentum_Lean_Factor", nil)
        Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(true, { "ToggleShiftLock" })
        if humanoid and humanoid.Parent then
            humanoid.AutoRotate = originalAutoRotate
        end
    end)

    local attachment = Instance.new("Attachment")
    attachment.Name = "TurnAttachment"
    attachment.Parent = root

    local alignOrientation = Instance.new("AlignOrientation")
    alignOrientation.Name = "TurnAlignOrientation"
    alignOrientation.Attachment0 = attachment
    alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    alignOrientation.MaxTorque = 1e5
    alignOrientation.MaxAngularVelocity = MAX_ANGULAR_VELOCITY
    alignOrientation.Responsiveness = ALIGN_RESPONSIVENESS
    alignOrientation.CFrame = root.CFrame
    alignOrientation.Parent = attachment

    maid:GiveTasks(attachment, alignOrientation)

    local function getYaw(lookVector: Vector3): number?
        if (lookVector.X * lookVector.X + lookVector.Z * lookVector.Z) < 0.02 then
            return nil
        end
        return math.atan2(-lookVector.X, -lookVector.Z)
    end

    local function angleDiff(from: number, to: number): number
        return (to - from + math.pi) % (2 * math.pi) - math.pi
    end

    local anchorYaw = getYaw(root.CFrame.LookVector) or 0
    local currentBank = 0
    local currentPitch = 0

    maid:GiveTask(RunService.Heartbeat:Connect(function(deltaTime: number)
        if not root or not root.Parent or not humanoid or not humanoid.Parent then
            return
        end

        local speed = getSpeed()
        local velocity = root.AssemblyLinearVelocity
        local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
        if flatVelocity.Magnitude > TurningSettings.MinTurnSpeed then
            anchorYaw = getYaw(flatVelocity) or anchorYaw
        end
        local targetYaw = anchorYaw
        local currentYaw = getYaw(root.CFrame.LookVector) or targetYaw
        local gapYaw = angleDiff(currentYaw, targetYaw)
        local leanAlpha = 1 - math.exp(-LEAN_RESPONSE * deltaTime)
        local speedRatio = math.clamp(flatVelocity.Magnitude / speed, 0, 1)
        local targetBank = math.clamp(gapYaw / LEAN_GAP, -1, 1) * MAX_LEAN * speedRatio
        currentBank += (targetBank - currentBank) * leanAlpha

        local targetPitch = 0
        if humanoid.MoveDirection.Magnitude > 0.05 then
            targetPitch = math.clamp(
                math.atan2(velocity.Y, math.max(flatVelocity.Magnitude, speed * 0.2)),
                -MAX_FLIGHT_PITCH,
                MAX_FLIGHT_PITCH
            )
        end
        currentPitch += (targetPitch - currentPitch) * leanAlpha

        alignOrientation.CFrame = CFrame.new(root.Position)
            * CFrame.Angles(0, targetYaw, 0)
            * CFrame.Angles(currentPitch, 0, 0)
            * CFrame.Angles(0, 0, currentBank)
    end))
end

return DragonFlight
