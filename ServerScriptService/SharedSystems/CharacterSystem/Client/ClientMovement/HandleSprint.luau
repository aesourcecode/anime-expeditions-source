local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local PlayerMovementSpeeds = require(ReplicatedStorage.Shared.PlayerMovementSpeeds)
local Camera = workspace.CurrentCamera

-- CONFIG DEFAULTS (override via Config if desired)
local DEFAULT_WALKSPEED = PlayerMovementSpeeds.Walk
local SPRINT_WALKSPEED = PlayerMovementSpeeds.Sprint
local DEFAULT_FOV = 70
local SPRINT_FOV = 80
local TWEEN_TIME = 0.5
local ACTION_NAME = "Sprint"
local TRANSITION_TIME = 0.2

local SprintAnimation = Instance.new("Animation")

return function(Config)
    local char = Config.Character
    local maid = Config.Maid
    local player = Config.Player
    local humanoid = char:WaitForChild("Humanoid")
    local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)

    DEFAULT_WALKSPEED = Config.DefaultWalkSpeed or DEFAULT_WALKSPEED
    SPRINT_WALKSPEED = Config.SprintWalkSpeed or SPRINT_WALKSPEED
    DEFAULT_FOV = Config.DefaultFOV or DEFAULT_FOV
    SPRINT_FOV = Config.SprintFOV or SPRINT_FOV
    TWEEN_TIME = Config.TweenTime or TWEEN_TIME

    local defaultSprint = Config.AnimationFolder and Config.AnimationFolder.Sprint
    SprintAnimation.AnimationId = player:GetAttribute("SprintAnimation")
        or (defaultSprint and defaultSprint.AnimationId)
        or ""

    local running = false
    local sprintTrack: AnimationTrack? = nil
    local loadedSprintAnimId: string? = nil
    local moveConn, stateConn
    local fovTween, speedTween

    local speedProxy = Instance.new("NumberValue")
    speedProxy.Value = humanoid.WalkSpeed
    maid.SpeedProxy = speedProxy
    maid.SpeedProxyChanged = speedProxy.Changed:Connect(function(v)
        -- Don't override mount speed
        local isRidingMount = Nodes.IS_RIDING_MOUNT:InvokeSelf()
        if isRidingMount == true then
            return
        end

        humanoid.WalkSpeed = v
    end)

    local function tweenSpeed(target)
        if speedTween then
            speedTween:Cancel()
        end
        speedTween = TweenService:Create(
            speedProxy,
            TweenInfo.new(TWEEN_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
            { Value = target }
        )
        speedTween:Play()
    end

    local function tweenFOV(target)
        if fovTween then
            fovTween:Cancel()
        end
        if target == SPRINT_FOV and humanoid.MoveDirection.Magnitude <= 0 then
            return
        end
        if player:GetAttribute("Freecam") then
            return
        end
        if Nodes.SCREEN_DIMMED:Get() then
            return
        end
        fovTween =
            TweenService:Create(Camera, TweenInfo.new(TWEEN_TIME, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                FieldOfView = target
            })
        fovTween:Play()
    end

    local function shouldPlaySprintAnim()
        if
            humanoid:GetState() == Enum.HumanoidStateType.Jumping
            or humanoid:GetState() == Enum.HumanoidStateType.Freefall
        then
            return false
        end
        return humanoid.MoveDirection.Magnitude > 0
    end

    local function ensureSprintAnim()
        if player:GetAttribute("SprintAnimationDisabled") then
            if sprintTrack then
                sprintTrack:Stop(0)
                sprintTrack:Destroy()
                sprintTrack = nil
                loadedSprintAnimId = nil
            end
            return nil
        end
        if not SprintAnimation.AnimationId or SprintAnimation.AnimationId == "" then
            return nil
        end

        if sprintTrack then
            if loadedSprintAnimId == SprintAnimation.AnimationId then
                return sprintTrack
            end
            sprintTrack:Stop(0)
            sprintTrack:Destroy()
            sprintTrack = nil
            loadedSprintAnimId = nil
        end

        sprintTrack = animator:LoadAnimation(SprintAnimation)
        sprintTrack.Priority = Enum.AnimationPriority.Action
        loadedSprintAnimId = SprintAnimation.AnimationId
        return sprintTrack
    end

    local function startSprint()
        -- PREVENT SPRINTING WHILE ON MOUNT
        local isRidingMount = Nodes.IS_RIDING_MOUNT:InvokeSelf()
        if isRidingMount == true then
            return
        end

        if running then
            return
        end
        running = true

        moveConn = humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
            if not sprintTrack then
                sprintTrack = ensureSprintAnim()
            end
            if sprintTrack then
                if shouldPlaySprintAnim() and not sprintTrack.IsPlaying then
                    sprintTrack:Play(TRANSITION_TIME)
                elseif (not shouldPlaySprintAnim()) and sprintTrack.IsPlaying then
                    sprintTrack:Stop(TRANSITION_TIME)
                end
            end
        end)

        stateConn = humanoid.StateChanged:Connect(function(_, new)
            if sprintTrack and (new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Freefall) then
                if sprintTrack.IsPlaying then
                    sprintTrack:Stop()
                end
            elseif new == Enum.HumanoidStateType.Landed then
                if sprintTrack and shouldPlaySprintAnim() and not sprintTrack.IsPlaying then
                    sprintTrack:Play(TRANSITION_TIME)
                end
            end
        end)

        if shouldPlaySprintAnim() then
            sprintTrack = ensureSprintAnim()
            if sprintTrack and not sprintTrack.IsPlaying then
                sprintTrack:Play()
            end
        end

        tweenSpeed(SPRINT_WALKSPEED)
        if not UserInputService.TouchEnabled then
            tweenFOV(SPRINT_FOV)
        end
    end

    local function stopSprint()
        if not running then
            return
        end
        running = false

        if moveConn then
            moveConn:Disconnect()
            moveConn = nil
        end
        if stateConn then
            stateConn:Disconnect()
            stateConn = nil
        end

        if sprintTrack and sprintTrack.IsPlaying then
            sprintTrack:Stop(TRANSITION_TIME)
        end

        tweenSpeed(DEFAULT_WALKSPEED)
        tweenFOV(DEFAULT_FOV)
    end

    local function refreshSprintAnim()
        SprintAnimation.AnimationId = player:GetAttribute("SprintAnimation")
            or (defaultSprint and defaultSprint.AnimationId)
            or SprintAnimation.AnimationId

        if not running then
            return
        end

        sprintTrack = ensureSprintAnim()
        if sprintTrack then
            if shouldPlaySprintAnim() and not sprintTrack.IsPlaying then
                sprintTrack:Play(TRANSITION_TIME)
            elseif not shouldPlaySprintAnim() and sprintTrack.IsPlaying then
                sprintTrack:Stop(TRANSITION_TIME)
            end
        end
    end
    maid.SprintAnimationChanged = player:GetAttributeChangedSignal("SprintAnimation"):Connect(refreshSprintAnim)
    maid.SprintAnimationDisabledChanged =
        player:GetAttributeChangedSignal("SprintAnimationDisabled"):Connect(refreshSprintAnim)

    Camera.FieldOfView = DEFAULT_FOV
    speedProxy.Value = humanoid.WalkSpeed
    tweenSpeed(DEFAULT_WALKSPEED)

    -- Mobile button
    local gui

    if UserInputService.TouchEnabled then
        local pg = player:WaitForChild("PlayerGui")
        local parentGui = Config.SprintButtonParent or pg
        gui = Instance.new("ScreenGui")
        gui.Name = "SprintButtonGui"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.Parent = parentGui

        local screenSize = gui.AbsoluteSize
        local minAxis = math.min(screenSize.X, screenSize.Y)
        local isSmallScreen = minAxis <= 500
        local jumpButtonSize = isSmallScreen and 70 or 120

        local btn = Instance.new("ImageButton")
        btn.Name = "SprintButton"
        btn.Size = UDim2.new(0, jumpButtonSize, 0, jumpButtonSize)
        btn.Position = isSmallScreen and UDim2.new(1, -(jumpButtonSize * 2.5 - 5), 0.8, -jumpButtonSize - 20)
            or UDim2.new(1, -(jumpButtonSize * 2.5 - 5), 0.8, -jumpButtonSize * 1.75)
        btn.BackgroundTransparency = 1
        btn.Image = "rbxassetid://118709768438655"
        btn.AutoButtonColor = true
        btn.Parent = gui
        maid.BindSprintButton = Nodes.BIND_INPUT_UI_BUTTON:InvokeSelf("Sprint", btn)

        maid.SprintImage = Nodes.SPRINT_STATE:Connect(function(isSprinting: boolean)
            btn.Image = if isSprinting then "rbxassetid://111778431619800" else "rbxassetid://118709768438655"
        end)
        maid.AutoSprintHide = Nodes.BIND_SETTING:InvokeSelf("AutoSprint", function(value)
            btn.Visible = not value
        end)
        maid.SprintBtnGui = function()
            gui:Destroy()
        end
    end

    maid.ToggleMobileButton = Nodes.TOGGLE_MOBILE_SPRINT:Connect(function(newValue: boolean?)
        if not gui then
            return
        end

        if type(newValue) == "boolean" then
            gui.Enabled = newValue
        else
            gui.Enabled = not gui.Enabled
        end
    end)
    maid.BindSprint = Nodes.BIND_INPUT:InvokeSelf("Sprint", function(isPressed: boolean)
        if Nodes.GET_SETTING_VALUE:InvokeSelf("AutoSprint") then
            return
        end

        if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
            if isPressed then
                Nodes.SPRINT_STATE:Set(not Nodes.SPRINT_STATE:Get())
            end
        else
            Nodes.SPRINT_STATE:Set(isPressed)
        end
    end)
    maid.BindSprintClear = Nodes.TOGGLE_INPUT_BINDINGS:Connect(function(isEnabled: boolean, toToggle: { string }?)
        if toToggle and not table.find(toToggle, "Sprint") then
            return
        end
        if Nodes.GET_SETTING_VALUE:InvokeSelf("AutoSprint") then
            return
        end

        Nodes.SPRINT_STATE:Set(false)
    end)

    maid.SprintState = Nodes.SPRINT_STATE:Connect(function(isSprinting: boolean)
        if isSprinting then
            startSprint()
        else
            stopSprint()
        end
    end)

    maid.BindAutoSprint = Nodes.BIND_SETTING:InvokeSelf("AutoSprint", function(isEnabled: boolean)
        Nodes.SPRINT_STATE:Set(isEnabled)
    end)

    maid.SprintRequest = Nodes.SPRINT_REQUEST:Connect(function()
        if not char.Parent or humanoid.Health <= 0 then
            return
        end
        if Nodes.IS_RIDING_MOUNT:InvokeSelf() then
            return
        end
        if Nodes.GET_SETTING_VALUE:InvokeSelf("AutoSprint") or Nodes.GET_INPUT_STATE:InvokeSelf("Sprint") then
            speedProxy.Value = humanoid.WalkSpeed
            if running then
                tweenSpeed(SPRINT_WALKSPEED)
            else
                startSprint()
            end
        end
    end)

    -- Auto-stop sprint when mounting
    maid.StopOnMount = player:GetAttributeChangedSignal("MountSpeed"):Connect(function()
        if player:GetAttribute("MountSpeed") then
            stopSprint()
        end
    end)

    maid.StopOnDied = humanoid.Died:Connect(function()
        Nodes.SPRINT_STATE:Set(false)
    end)
    maid.StopOnAncestry = char.AncestryChanged:Connect(function(_, parent)
        if not parent then
            Nodes.SPRINT_STATE:Set(false)
        end
    end)
end
