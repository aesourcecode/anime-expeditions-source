local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FlightMovement = {}

-- Share DemonWings' ground-relative flight with mounts that need extra body clearance.
function FlightMovement.Setup(maid, humanoid: Humanoid, root: BasePart, mountInfo: {})
    local ASCEND_SPEED = mountInfo.MountSpeed * 0.6
    local heightOffset = mountInfo.FlightHeight or 0
    local MIN_HOVER_HEIGHT = 5 + heightOffset
    local MAX_FLIGHT_HEIGHT = 12 + heightOffset
    local GROUND_RAY_DISTANCE = 300
    local HEIGHT_EPSILON = 0.0001 -- avoid boundary rounding suppressing input back into range
    local EASE_ZONE = 3 -- studs of soft deceleration before either limit, while moving toward it under input
    local CORRECTION_GAIN = 4 -- pull-back strength per stud of overshoot, when the ground itself has moved the limit
    local MAX_CORRECTION_SPEED = ASCEND_SPEED * 2 -- cap for snapping back after e.g. flying off a cliff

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

    local jumpingEnabled = humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
    humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
    humanoid.Jump = false
    maid:GiveTask(function()
        if humanoid.Parent then
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, jumpingEnabled)
        end
    end)

    local groundRaycastParams = RaycastParams.new()
    groundRaycastParams.FilterType = Enum.RaycastFilterType.Exclude
    groundRaycastParams.FilterDescendantsInstances = { root.Parent }

    local function raycastGroundY(): number?
        local raycastResult =
            workspace:Raycast(root.Position, Vector3.new(0, -GROUND_RAY_DISTANCE, 0), groundRaycastParams)
        return raycastResult and raycastResult.Position.Y or nil
    end

    local isAscending, isDescending = false, false

    local function currentVerticalSpeed()
        if isAscending == isDescending then
            return 0
        end
        return isAscending and ASCEND_SPEED or -ASCEND_SPEED
    end

    local function easedSpeed(target: number, distanceToLimit: number): number
        if distanceToLimit <= 0 then
            return 0
        elseif distanceToLimit >= EASE_ZONE then
            return target
        end
        return target * (distanceToLimit / EASE_ZONE)
    end

    -- Pulls back into the band when the ground beneath you has moved the ceiling/floor
    -- out from under you (e.g. flying off a cliff with no input held) -- overrides
    -- whatever ascend/descend input is active, and eases naturally since speed shrinks
    -- with overshoot.
    local function correctionSpeed(overshoot: number): number
        return math.min(overshoot * CORRECTION_GAIN, MAX_CORRECTION_SPEED)
    end

    maid:GiveTask(RunService.Heartbeat:Connect(function()
        if not root or not root.Parent or not humanoid or not humanoid.Parent then
            return
        end

        local groundY = raycastGroundY()
        if not groundY then
            -- No ground detected below (e.g. over a bottomless drop), let the requested
            -- direction through as-is rather than guessing a limit.
            flightVelocity.VectorVelocity = Vector3.new(0, currentVerticalSpeed(), 0)
            return
        end

        local ceiling = groundY + MAX_FLIGHT_HEIGHT
        local floor = groundY + MIN_HOVER_HEIGHT
        local aboveCeiling = root.Position.Y - ceiling
        local belowFloor = floor - root.Position.Y

        local velocityY
        if aboveCeiling > HEIGHT_EPSILON then
            velocityY = -correctionSpeed(aboveCeiling)
        elseif belowFloor > HEIGHT_EPSILON then
            velocityY = correctionSpeed(belowFloor)
        else
            local target = currentVerticalSpeed()
            if target > 0 then
                velocityY = easedSpeed(target, ceiling - root.Position.Y)
            elseif target < 0 then
                velocityY = -easedSpeed(-target, root.Position.Y - floor)
            else
                velocityY = 0
            end
        end

        flightVelocity.VectorVelocity = Vector3.new(0, velocityY, 0)
    end))

    if mountInfo.FlightControls == false then
        return
    end
    local ascendKey = mountInfo.FlightAscendKey or Enum.KeyCode.Q
    local descendKey = mountInfo.FlightDescendKey or Enum.KeyCode.LeftShift

    maid:GiveTask(UserInputService.InputBegan:Connect(function(inputObject, gameProcessed)
        if gameProcessed then
            return
        end
        if inputObject.KeyCode == ascendKey then
            isAscending = true
        elseif inputObject.KeyCode == descendKey then
            isDescending = true
        end
    end))

    maid:GiveTask(UserInputService.InputEnded:Connect(function(inputObject)
        if inputObject.KeyCode == ascendKey then
            isAscending = false
        elseif inputObject.KeyCode == descendKey then
            isDescending = false
        end
    end))
end

return FlightMovement
