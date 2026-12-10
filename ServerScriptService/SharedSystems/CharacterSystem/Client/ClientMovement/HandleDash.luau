local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(Shared:WaitForChild("Utils"))

local Camera = workspace.CurrentCamera

-- Defaults (override via Config)
local DASH_DISTANCE = 35
local DASH_TIME = 0.32
local DASH_COOLDOWN = 1.2

local function isShiftLockEnabled(): boolean
    return UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
end

local function horizontalUnit(v3: Vector3): Vector3
    if v3.Magnitude <= 1e-6 then
        return Vector3.zero
    end
    return Vector3.new(v3.X, 0, v3.Z).Unit
end

local function dirFromKeys()
    local isDown = UserInputService.IsKeyDown
    if isDown(UserInputService, Enum.KeyCode.W) then
        return "Forward"
    end
    if isDown(UserInputService, Enum.KeyCode.A) then
        return "Left"
    end
    if isDown(UserInputService, Enum.KeyCode.D) then
        return "Right"
    end
    if isDown(UserInputService, Enum.KeyCode.S) then
        return "Back"
    end
    return "Forward"
end

local DASH_BASIS = "camera"

local function basisVectors(hrp: BasePart)
    if DASH_BASIS == "character" then
        return horizontalUnit(hrp.CFrame.LookVector), horizontalUnit(hrp.CFrame.RightVector)
    else
        return horizontalUnit(Camera.CFrame.LookVector), horizontalUnit(Camera.CFrame.RightVector)
    end
end

local function keyVecXZ()
    local z = 0
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then
        z += 1
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then
        z -= 1
    end
    local x = 0
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then
        x += 1
    end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then
        x -= 1
    end
    return x, z
end

local function computeDashVector(humanoid: Humanoid, hrp: BasePart)
    local shiftLock = isShiftLockEnabled()
    local f, r = basisVectors(hrp)
    local x, z = keyVecXZ()

    -- In shift lock, if holding S (backwards), prioritize backwards direction
    if shiftLock and z < 0 and x == 0 then
        return -f, f, r
    end

    -- When holding S key only (moving backward relative to camera) Check if character is
    -- actually moving forward (toward camera)
    if z < 0 and x == 0 then
        local md = humanoid.MoveDirection
        if md.Magnitude > 1e-6 then
            local charForward = horizontalUnit(hrp.CFrame.LookVector)
            local moveDir = horizontalUnit(md)
            -- If moving in same direction as character faces, use Forward animation
            if moveDir:Dot(charForward) > 0.5 then
                return moveDir, moveDir, horizontalUnit(moveDir:Cross(Vector3.yAxis))
            end
        end
    end

    local v = (r * x + f * z)
    if v.Magnitude > 1e-6 then
        return v.Unit, f, r
    end
    local md = humanoid.MoveDirection
    if md.Magnitude > 1e-6 then
        return horizontalUnit(md), f, r
    end
    return f, f, r
end

local function dirNameFromVec(v: Vector3, f: Vector3, r: Vector3)
    local x = v:Dot(r)
    local z = v:Dot(f)
    local ax, az = math.abs(x), math.abs(z)
    local thr = 0.35

    -- Pure forward
    if z >= thr and ax < thr then
        return "Forward"
    end
    -- Pure backward
    if z <= -thr and ax < thr then
        return "Back"
    end
    -- Pure right/left
    if ax >= thr and az < thr then
        return (x > 0) and "Right" or "Left"
    end

    -- Diagonals
    if z >= 0 then
        return (x >= 0) and "ForwardRight" or "ForwardLeft"
    else
        return (x >= 0) and "BackRight" or "BackLeft"
    end
end

local function dashAnimFor(dir: string, folder: Instance?)
    if not folder then
        return nil
    end
    local tryNames = {
        ("Dash%s"):format(dir)
    }
    local fallback = ({
        ForwardLeft = "DashLeft",
        ForwardRight = "DashRight",
        BackLeft = "DashLeft",
        BackRight = "DashRight"
    })[dir]
    if fallback then
        table.insert(tryNames, fallback)
    end
    table.insert(tryNames, "DashForward")
    table.insert(tryNames, "Dash")

    for _, name in ipairs(tryNames) do
        local child = folder:FindFirstChild(name)
        if child and child:IsA("Animation") then
            return child
        end
    end
    return nil
end

local RayParams = RaycastParams.new()
RayParams.ExcludeInstances = { game.Workspace:WaitForChild("Players") }

return function(Config)
    assert(Config and Config.Character and Config.Player and Config.Maid, "Dash: missing Config fields")
    local char: Model = Config.Character
    local player: Player = Config.Player
    local maid = Config.Maid
    local animFolder: Instance? = Config.AnimationFolder

    -- Overrides
    DASH_DISTANCE = Config.DashDistance or DASH_DISTANCE
    DASH_TIME = Config.DashTime or DASH_TIME
    DASH_COOLDOWN = Config.DashCooldown or DASH_COOLDOWN

    local humanoid: Humanoid = char:WaitForChild("Humanoid")
    local hrp: BasePart = char:WaitForChild("HumanoidRootPart")
    local animator: Animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)

    local lastDashAt = -math.huge
    local dashing = false
    local currentLV: LinearVelocity? = nil
    local currentAttach: Attachment? = nil

    local function cleanupDashForce()
        if currentLV then
            currentLV.VectorVelocity = Vector3.zero
            currentLV:Destroy()
            currentLV = nil
        end
        if currentAttach then
            currentAttach:Destroy()
            currentAttach = nil
        end
        char:SetAttribute("Dashing", false)
        -- humanoid.PlatformStand = false
        maid.CollisionCheck = nil
    end

    local function playDashAnimation(dir: string)
        local asset = dashAnimFor(dir, animFolder)
        if not asset then
            return
        end

        local trackSpeed = dir == "Back" and 1.5 or 1
        local track = animator:LoadAnimation(asset)
        track.Priority = Enum.AnimationPriority.Action3
        track:Play()
        track:AdjustSpeed(trackSpeed)

        maid["DashTrackCleanup"] = function()
            if track.IsPlaying then
                track:Stop(0.2)
            end
            track:AdjustSpeed(0)
        end
    end

    local function startDash()
        if dashing then
            return
        end
        if (time() - lastDashAt) < DASH_COOLDOWN then
            return
        end
        if humanoid:GetState() == Enum.HumanoidStateType.Dead then
            return
        end
        if humanoid.MoveDirection.Magnitude <= 0 then
            return
        end
        if not hrp or not hrp.Parent then
            return
        end

        local isRidingMount = Nodes.IS_RIDING_MOUNT:InvokeSelf()
        if isRidingMount == true then
            return
        end

        local dashDir, f, r = computeDashVector(humanoid, hrp)
        local dirName = dirNameFromVec(dashDir, f, r)

        local speed = (DASH_DISTANCE / DASH_TIME)
        local vel = dashDir * speed
        cleanupDashForce()

        Utils.Effects:PlaySoundEffect("Dash", hrp)
        Utils:CastVFX(
            ReplicatedStorage.Assets.VisualEffects.OtherVFX.Dash,
            CFrame.lookAt(hrp.Position, hrp.Position + dashDir),
            3
        )

        player:SetAttribute("IsDashing", true)
        task.delay(1, function()
            player:SetAttribute("IsDashing", nil)
        end)
        lastDashAt = time()

        -- Play best animation match
        local asset = dashAnimFor(dirName, animFolder)
        if asset then
            local trackSpeed = dirName == "Back" and 1.25 or 1
            local track = animator:LoadAnimation(asset)
            track.Priority = Enum.AnimationPriority.Action3
            track:Play()
            track:AdjustSpeed(trackSpeed)

            maid["DashTrackCleanup"] = function()
                if track.IsPlaying then
                    track:Stop(0.2)
                end
                track:AdjustSpeed(0)
            end
        end

        local attach = Instance.new("Attachment")
        attach.Name = "DashAttachment"
        attach.Parent = hrp

        local lv = Instance.new("LinearVelocity")
        lv.Name = "DashLinearVelocity"
        lv.Attachment0 = attach
        -- lv.RelativeTo = Enum.ActuatorRelativeTo.World
        lv.MaxForce = math.min(hrp.AssemblyMass * 5000, 50000)
        lv.VectorVelocity = Vector3.new(vel.X, 0, vel.Z)
        lv.Parent = hrp
        char:SetAttribute("Dashing", true)
        -- humanoid.PlatformStand = true

        currentLV = lv
        currentAttach = attach
        dashing = true

        maid.CollisionCheck = RunService.RenderStepped:Connect(function()
            local origin = hrp.CFrame
            local direction = hrp.CFrame.LookVector * 3
            local shape = Vector3.new(2, 2, 1)
            local result = game.Workspace:Blockcast(origin, shape, direction, RayParams)

            if result and result.Instance then
                cleanupDashForce()
                dashing = false
            end
        end)

        task.delay(DASH_TIME, function()
            cleanupDashForce()
            dashing = false
        end)
    end

    local function dashNow()
        local dir = dirFromKeys()
        startDash(dir)
    end

    maid.BindDash = Nodes.BIND_INPUT_BEGAN:InvokeSelf("Dash", dashNow)

    -- Mobile button
    local gui

    if UserInputService.TouchEnabled then
        local pg = player:WaitForChild("PlayerGui")
        local parentGui = Config.DashButtonParent or pg
        gui = Instance.new("ScreenGui")
        gui.Name = "DashButtonGui"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.Parent = parentGui

        local screenSize = gui.AbsoluteSize
        local minAxis = math.min(screenSize.X, screenSize.Y)
        local isSmallScreen = minAxis <= 500
        local jumpButtonSize = isSmallScreen and 70 or 120

        local btn = Instance.new("ImageButton")
        btn.Name = "DashButton"
        btn.Size = UDim2.new(0, jumpButtonSize, 0, jumpButtonSize)
        btn.Position = isSmallScreen and UDim2.new(1, -(jumpButtonSize * 1.5 - 10), 0.8, -jumpButtonSize - 20)
            or UDim2.new(1, -(jumpButtonSize * 1.5 - 10), 0.8, -jumpButtonSize * 1.75)
        btn.BackgroundTransparency = 1
        btn.Image = "rbxassetid://86464076741839"
        btn.PressedImage = "rbxassetid://116180969030145"
        btn.AutoButtonColor = true
        btn.Parent = gui

        maid.DashBtnConn = btn.Activated:Connect(dashNow)
        maid.DashBtnGui = function()
            gui:Destroy()
        end
    end

    maid.MobileGuiCreation = Nodes.CREATE_MOBILE_BUTTON:Connect(function(config: {
        Parent: any,
        Name: string,
        Image: string,
        PressedImage: string?
    })
        if not UserInputService.TouchEnabled then
            return nil
        end

        local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
        local parent = config.Parent or pg

        local gui = Instance.new("ScreenGui")
        gui.Name = config.Name or "MobileButtonGui"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.Parent = parent

        local screenSize = gui.AbsoluteSize
        local minAxis = math.min(screenSize.X, screenSize.Y)
        local isSmallScreen = minAxis <= 500
        local btnSize = isSmallScreen and 70 or 120

        local btn = Instance.new("ImageButton")
        btn.Name = config.Name or "MobileButton"
        btn.Size = UDim2.new(0, btnSize, 0, btnSize)
        btn.Position = isSmallScreen and UDim2.new(1, -(btnSize * 1.5 - 10), 0.8, -btnSize - 20)
            or UDim2.new(1, -(btnSize * 1.5 - 10), 0.8, -btnSize * 1.75)
        btn.BackgroundTransparency = 1
        btn.Image = config.Image
        btn.PressedImage = config.PressedImage or config.Image
        btn.AutoButtonColor = true
        btn.Parent = gui

        return btn, gui
    end)

    maid.DashNodeToggle = Nodes.TOGGLE_MOBILE_DASH:Connect(function(newValue: boolean?)
        if not gui then
            return
        end

        if type(newValue) == "boolean" then
            gui.Enabled = newValue
        else
            gui.Enabled = not gui.Enabled
        end
    end)
    -- Safety cleanup if character goes away
    maid.DashAncestry = char.AncestryChanged:Connect(function(_, parent)
        if not parent then
            cleanupDashForce()
        end
    end)
end
