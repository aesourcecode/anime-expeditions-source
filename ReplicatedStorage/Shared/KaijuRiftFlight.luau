local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Flight = {}

local CIRCLE_DURATION = 9
local DESCENT_DURATION = 6
local CIRCLE_RADIUS = 65
local CIRCLE_HEIGHT = 65

Flight.Duration = CIRCLE_DURATION + DESCENT_DURATION

local function smoothstep(alpha: number): number
    return alpha * alpha * alpha * (alpha * (alpha * 6 - 15) + 10)
end

function Flight.StartCamera(model: Model, origin: CFrame, startedAt: number, maid)
    local camera = workspace.CurrentCamera
    local elapsed = workspace:GetServerTimeNow() - startedAt
    if not camera or elapsed >= Flight.Duration then
        return
    end

    local Actions = require(game.ReplicatedStorage.FusionPackage.Actions)
    local restoreInput = Actions.DisableCameraInput()
    local initialType = camera.CameraType
    local initialCFrame = camera.CFrame
    local initialFocus = camera.Focus
    local initialFieldOfView = camera.FieldOfView
    local enteredAt = workspace:GetServerTimeNow()
    local bindName = `KaijuRiftCamera_{HttpService:GenerateGUID(false)}`
    local restoreType = initialType
    local finished = false
    local returnCFrame: CFrame?
    local returnFocus: CFrame?
    local returnFieldOfView: number?

    local function finish(completed: boolean?)
        if finished then
            return
        end
        finished = true

        RunService:UnbindFromRenderStep(bindName)
        if restoreInput then
            restoreInput()
        end

        if workspace.CurrentCamera == camera and camera.CameraType == Enum.CameraType.Scriptable then
            camera.CFrame = initialCFrame
            camera.Focus = initialFocus
            camera.FieldOfView = initialFieldOfView
            camera.CameraType = if completed then Enum.CameraType.Custom else restoreType
        end
    end

    camera.CameraType = Enum.CameraType.Scriptable
    maid:Add(finish)

    -- Run after UI camera locks so the arrival owns the final camera pose.
    RunService:BindToRenderStep(bindName, Enum.RenderPriority.Last.Value + 1, function()
        if workspace.CurrentCamera ~= camera or not model:IsDescendantOf(workspace) then
            finish()
            return
        end

        -- A closing prompt can restore Custom during the arrival. Remember its released
        -- type, then keep the cutscene in control until it finishes.
        if camera.CameraType ~= Enum.CameraType.Scriptable then
            restoreType = camera.CameraType
        end
        camera.CameraType = Enum.CameraType.Scriptable

        local now = workspace:GetServerTimeNow()
        local flightTime = math.max(now - startedAt, 0)

        if flightTime >= Flight.Duration then
            if not returnCFrame then
                returnCFrame = camera.CFrame
                returnFocus = camera.Focus
                returnFieldOfView = camera.FieldOfView
            end

            local alpha = smoothstep(math.clamp((flightTime - Flight.Duration) / 1, 0, 1))
            camera.CFrame = returnCFrame:Lerp(initialCFrame, alpha)
            camera.Focus = returnFocus:Lerp(initialFocus, alpha)
            camera.FieldOfView = returnFieldOfView + (initialFieldOfView - returnFieldOfView) * alpha

            if alpha >= 1 then
                finish(true)
            end
            return
        end

        local progress = smoothstep(math.clamp(flightTime / Flight.Duration, 0, 1))
        local descent = smoothstep(math.clamp((flightTime - CIRCLE_DURATION) / DESCENT_DURATION, 0, 1))

        -- Sweep in map space so the helicopter's banking cannot roll the camera.
        local angle = math.rad(-35 + 70 * progress)
        local turnWeight = math.exp(-((flightTime - CIRCLE_DURATION) / 1.7) ^ 2) * (1 - descent)
        local distance = 85 - 30 * descent - 7 * turnWeight
        local offset = origin:VectorToWorldSpace(
            Vector3.new(math.sin(angle) * distance, 28 - 10 * descent, math.cos(angle) * distance)
        )
        local target = Flight.GetCFrame(origin, flightTime).Position
        local shake = turnWeight * 0.3
        local shot = CFrame.lookAt(target + offset, target)
            * CFrame.new(math.noise(flightTime * 7, 0) * shake, math.noise(0, flightTime * 9) * shake, 0)
            * CFrame.Angles(0, 0, math.rad(1.2) * turnWeight * math.sin(flightTime * 3))
        local intro = smoothstep(math.clamp((now - enteredAt) / 1.25, 0, 1))

        camera.CFrame = initialCFrame:Lerp(shot, intro)
        camera.Focus = initialFocus:Lerp(CFrame.new(target), intro)
        camera.FieldOfView = initialFieldOfView + (55 - 3 * turnWeight - initialFieldOfView) * intro
    end)
end

-- The asset's animated body is centered on the pivot's X/Z position.
function Flight.GetCFrame(origin: CFrame, elapsed: number): CFrame
    local target = origin + Vector3.new(0, 2, 0)
    local circleAlpha = math.clamp(elapsed / CIRCLE_DURATION, 0, 1)
    local descentAlpha = math.clamp((elapsed - CIRCLE_DURATION) / DESCENT_DURATION, 0, 1)
    local descentProgress = smoothstep(descentAlpha)
    -- Keep angular velocity continuous through the turn instead of stopping at the end of
    -- the circle. Brake gradually during the descending spiral.
    local circleProgress = circleAlpha * circleAlpha * (2 - circleAlpha)
    local descentTurn = descentAlpha - descentAlpha ^ 2 + descentAlpha ^ 3 / 3
    local angularSpeed = math.pi * 2 / CIRCLE_DURATION
    local angle = circleProgress * math.pi * 2 + angularSpeed * DESCENT_DURATION * descentTurn
    local radius = CIRCLE_RADIUS * (1 - descentProgress)
    local height = CIRCLE_HEIGHT * (1 - descentProgress)
    local yaw = angle - math.pi / 2
    local turnWeight = math.exp(-((elapsed - CIRCLE_DURATION) / 1.7) ^ 2)
        * smoothstep(circleAlpha)
        * (1 - descentProgress)
    local bank = math.rad(16) * math.sin(circleAlpha * math.pi)
        + math.rad(24) * turnWeight
        + math.rad(7) * math.sin(descentAlpha * math.pi * 2) * (1 - descentProgress)
    local pitch = math.rad(-9) * math.sin(descentAlpha * math.pi)
    -- A brief sideways drift, followed by a correction, fades out at landing.
    local drift = 10 * math.sin(descentAlpha * math.pi) ^ 2 * math.sin(descentAlpha * math.pi * 2)

    local hoverTime = math.max(elapsed - Flight.Duration, 0)
    local hoverWeight = smoothstep(math.clamp(hoverTime / 2, 0, 1))
    local bob = math.sin(hoverTime * 1.6) * 0.35 * hoverWeight
    local roll = math.sin(hoverTime * 0.9) * math.rad(0.6) * hoverWeight
    local position = Vector3.new(
        math.sin(angle) * radius + math.cos(angle) * drift,
        height + bob,
        math.cos(angle) * radius - math.sin(angle) * drift
    )

    return target * CFrame.new(position) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, bank + roll)
end

function Flight.Start(model: Model, origin: CFrame, startedAt: number, maid)
    -- Asset loading may optimize parts by unanchoring them; this visual is fully
    -- kinematic.
    for _, descendant in model:GetDescendants() do
        if descendant:IsA("BasePart") then
            descendant.Anchored = true
            descendant.CanCollide = false
            descendant.CanTouch = false
            descendant.CanQuery = false
        end
    end

    local helicopter = model:FindFirstChild("Helicopter")
    local soundReference = helicopter and helicopter:FindFirstChild("RotorSound", true)
    local rotorSound: Sound?
    if soundReference and soundReference:IsA("Sound") then
        -- Match Utils.Effects playback: a fresh client sound under the player's UI. Keep
        -- the mesh sound as the template; the rift maid owns the loop.
        soundReference:Stop()
        rotorSound = soundReference:Clone()
        rotorSound.Name = "KaijuHelicopterRotorLoop"
        rotorSound.Looped = true
        rotorSound.Volume = 0
        rotorSound.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
        maid:Add(rotorSound)

        local function playLoadedSound()
            if rotorSound.Parent and model.Parent then
                rotorSound:Play()
            end
        end

        maid:Add(rotorSound.Loaded:Connect(playLoadedSound))
        if rotorSound.IsLoaded then
            playLoadedSound()
        end

        -- An inactive rift may hide its model before the replica is destroyed.
        maid:Add(model.AncestryChanged:Connect(function()
            if model:IsDescendantOf(workspace) then
                if rotorSound.IsLoaded then
                    playLoadedSound()
                end
            else
                rotorSound:Stop()
            end
        end))
    end

    local controller = helicopter and helicopter:FindFirstChildOfClass("AnimationController")
    local animations = helicopter and helicopter:FindFirstChild("Animations")
    local idle = animations and animations:FindFirstChild("Idle")
    if controller and idle then
        local animator = controller:FindFirstChildOfClass("Animator")
        local track = animator:LoadAnimation(idle)
        track.Looped = true
        track.Priority = Enum.AnimationPriority.Idle
        track:Play()
        maid:Add(function()
            track:Stop()
            track:Destroy()
        end)
    end
    local function update()
        local elapsed = math.max(workspace:GetServerTimeNow() - startedAt, 0)
        model:PivotTo(Flight.GetCFrame(origin, elapsed))
        if rotorSound then
            local camera = workspace.CurrentCamera
            local distance = if camera
                then (camera.CFrame.Position - model:GetPivot().Position).Magnitude
                else math.huge
            local minDistance = soundReference.RollOffMinDistance
            local maxDistance = math.max(soundReference.RollOffMaxDistance, minDistance + 1)
            local fade = 1 - math.clamp((distance - minDistance) / (maxDistance - minDistance), 0, 1)
            rotorSound.Volume = math.clamp(soundReference.Volume, 0, 0.2) * fade * fade
        end
    end

    update()
    Flight.StartCamera(model, origin, startedAt, maid)
    maid:Add(RunService.PreSimulation:Connect(function()
        if model.Parent then
            update()
        end
    end))
end

return Flight
