local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Information = require(ReplicatedStorage.Shared.Information)
local MountController = require(script.Parent.Parent.MountController)
local Nodes = require(ReplicatedStorage.Nodes)

local Sounds = script.Sounds
local Camera = workspace.CurrentCamera

local HorseMount = {}
HorseMount.__index = HorseMount
setmetatable(HorseMount, MountController)

local MountInfo = Information.Mounts.HorseMount

type HorseMount = typeof(setmetatable({} :: {}, HorseMount))
export type Class = HorseMount & MountController.Class

function HorseMount.new(mountName: string, mountId: string, mountData: {}, params: {}): Class
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params) :: any, HorseMount) :: Class

    self.CurrentMountTrack = nil
    self.CurrentPlayerTrack = nil
    self.IsMoving = false
    self.IsMountSprinting = false

    return self
end

function HorseMount.SwapSounds(self: Class, root: BasePart, soundAsset: Sound?)
    local character = self.Player.Character
    local maid = self.EquipMaid
    maid.SoundLoading = nil
    maid.CurrentSound = nil
    self.CurrentSound = nil

    if soundAsset then
        maid.SoundLoading = task.defer(function()
            if not soundAsset.IsLoaded then
                soundAsset.Loaded:Wait()
            end
            if self.Player.Character ~= character or root.Parent ~= character then
                return
            end
            self.CurrentSound = self.TimeManager:PlaySound(root, soundAsset, true)
            maid.CurrentSound = self.CurrentSound
        end)
    end
end

function HorseMount.SwapAnimations(self: Class, mountAnim: Animation, playerAnim: Animation)
    local maid = self.EquipMaid
    maid.AnimationLoading = nil
    maid.MountAnimTrack = nil
    maid.PlayerAnimTrack = nil
    self.CurrentMountTrack = nil
    self.CurrentPlayerTrack = nil

    local character = self.Player.Character
    local mount = character and character:FindFirstChild("Mount_" .. self.MountId)
    local controller = mount and mount:FindFirstChild("AnimationController")
    local animator = controller and controller:FindFirstChildOfClass("Animator")
    if not character or not animator then
        return
    end

    -- Own each track before yielding so dismount can always stop it.
    local tracks = {}
    for i, entry in
        {
            { Model = mount, Animation = mountAnim, Key = "MountAnimTrack" },
            { Model = character, Animation = playerAnim, Key = "PlayerAnimTrack" }
        }
    do
        local track = self.TimeManager:PlayAnimation(
            entry.Model,
            entry.Animation,
            Enum.AnimationPriority.Action4,
            true,
            true,
            true
        )
        tracks[i] = track
        maid[entry.Key] = track
    end
    self.CurrentMountTrack, self.CurrentPlayerTrack = tracks[1], tracks[2]

    maid.AnimationLoading = task.defer(function()
        for _, track in tracks do
            repeat
                track:Play()
                track:Stop()
                task.wait()
            until track.Length > 0
        end
        if self.Player.Character ~= character or mount.Parent ~= character then
            return
        end
        for _, track in tracks do
            track:Play()
            self.TimeManager:AdjustSpeed(track)
        end
    end)
end

function HorseMount.StartMountSprint(self: Class, humanoid, animations, root)
    if self.IsMountSprinting then
        return
    end
    self.IsMountSprinting = true

    humanoid.WalkSpeed = MountInfo.SprintSpeed

    if not UserInputService.TouchEnabled then
        self:TweenFOV(80)
    end

    if self.IsMoving then
        self:SwapAnimations(animations.Run, animations.PlayerRun)
        self:SwapSounds(root, Sounds.Run)
    end
end

function HorseMount.StopMountSprint(self: Class, humanoid, animations, root)
    if not self.IsMountSprinting then
        return
    end
    self.IsMountSprinting = false

    humanoid.WalkSpeed = MountInfo.MountSpeed
    self:TweenFOV(70)

    if humanoid.MoveDirection.Magnitude > 0 then
        self:SwapAnimations(animations.Walk, animations.PlayerWalk)
        self:SwapSounds(root, Sounds.Walk)
    end
end

function HorseMount.SetupSprintListeners(self: Class, humanoid, animations, root)
    local char = self.Player.Character
    if not char or not char.Parent or not humanoid or not humanoid.Parent then
        return
    end
    if not char:FindFirstChild("HumanoidRootPart") then
        return
    end

    if Nodes.SPRINT_STATE:Get() then
        self:StartMountSprint(humanoid, animations, root)
    end

    self.EquipMaid:GiveTask(Nodes.SPRINT_STATE:Connect(function(isSprinting: boolean)
        if isSprinting then
            self:StartMountSprint(humanoid, animations, root)
        else
            self:StopMountSprint(humanoid, animations, root)
        end
    end))

    local isAutoSprinting = Nodes.GET_SETTING_VALUE:InvokeSelf("AutoSprint")
    if isAutoSprinting then
        self:StartMountSprint(humanoid, animations, root)
    end
end

function HorseMount.UpdateMovement(self: Class, humanoid, animations, root)
    local char = self.Player.Character
    if not char or not char.Parent or not humanoid or not humanoid.Parent then
        return
    end
    if not char:FindFirstChild("HumanoidRootPart") then
        return
    end

    local isMoving = humanoid.MoveDirection.Magnitude > 0

    if not isMoving and self.IsMountSprinting then
        humanoid.WalkSpeed = MountInfo.MountSpeed
        self:SwapAnimations(animations.Idle, animations.PlayerIdle)
        self:SwapSounds(root, nil)
    end

    if isMoving and not self.IsMountSprinting then
        local sprintHeld = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
            or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
        if sprintHeld then
            self:StartMountSprint(humanoid, animations, root)
            return
        end
    end

    if self.IsMoving ~= isMoving then
        self.IsMoving = isMoving

        if self.IsMoving and self.IsMountSprinting then
            humanoid.WalkSpeed = MountInfo.SprintSpeed
            self:SwapAnimations(animations.Run, animations.PlayerRun)
            self:SwapSounds(root, Sounds.Run)
        elseif not self.IsMountSprinting then
            if self.IsMoving then
                self:SwapAnimations(animations.Walk, animations.PlayerWalk)
                self:SwapSounds(root, Sounds.Walk)
            else
                self:SwapAnimations(animations.Idle, animations.PlayerIdle)
                self:SwapSounds(root, nil)
            end
        end
    end
end

function HorseMount.SetupMovementListeners(self: Class, humanoid, animations, root)
    self:UpdateMovement(humanoid, animations, root)

    self.EquipMaid:GiveTask(humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
        self:UpdateMovement(humanoid, animations, root)
    end))
end

function HorseMount.TweenFOV(self: Class, target: number)
    if self.Player:GetAttribute("Freecam") then
        return
    end
    if self.FovTween then
        self.FovTween:Cancel()
    end
    self.FovTween = TweenService:Create(Camera, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
        FieldOfView = target
    })
    self.FovTween:Play()
end

function HorseMount.SetupLeanEffect(self: Class, humanoid, root)
    local mountModel = self.Player.Character:FindFirstChild("Mount_" .. self.MountId)
    local mountPrimaryPart = mountModel and (mountModel.PrimaryPart or mountModel:FindFirstChildWhichIsA("BasePart"))
    local mountWeld = mountPrimaryPart and mountPrimaryPart:FindFirstChildWhichIsA("Weld")
    local rootJoint = root:FindFirstChild("RootJoint")
    local originalC0 = mountWeld and mountWeld.C0 or CFrame.new()

    local MOMENTUM_FACTOR = 0.0075
    local MAX_LEAN = 0.15

    self.Player:SetAttribute("Momentum_Lean_Factor", MOMENTUM_FACTOR / 1.5)

    self.EquipMaid:GiveTask(RunService.Heartbeat:Connect(function(deltaTime)
        if not root or not root.Parent or not humanoid or not humanoid.Parent then
            return
        end

        if mountWeld and rootJoint then
            local direction = root.CFrame:VectorToObjectSpace(humanoid.MoveDirection)
            local momentum = root.CFrame:VectorToObjectSpace(root.Velocity) * MOMENTUM_FACTOR
            momentum = Vector3.new(math.clamp(math.abs(momentum.X), 0, math.huge), 0, 0)
            local x = math.clamp(direction.X * momentum.X, -MAX_LEAN, MAX_LEAN)
            mountWeld.C0 = mountWeld.C0:Lerp(originalC0 * CFrame.Angles(0, 0, x), deltaTime * 15)
        end
    end))
end

function HorseMount.PreloadAnimations(self: Class, humanoid, animations)
    local charAnimator = humanoid:FindFirstChildOfClass("Animator")
    for _, anim in { animations.PlayerIdle, animations.PlayerWalk, animations.PlayerRun } do
        charAnimator:LoadAnimation(anim):Stop(0)
    end

    local mountModel = self.Player.Character:FindFirstChild("Mount_" .. self.MountId)
    local mountAnimator = mountModel.AnimationController.Animator
    for _, anim in { animations.Idle, animations.Walk, animations.Run } do
        mountAnimator:LoadAnimation(anim):Stop(0)
    end
end

function HorseMount.SetupInitialState(self: Class, humanoid, mountModel, character, animations)
    self.Player:SetAttribute("MountSpeed", MountInfo.MountSpeed)
    self.EquipMaid:GiveTask(function()
        self.Player:SetAttribute("MountSpeed", nil)
    end)

    self:SwapAnimations(animations.Idle, animations.PlayerIdle)

    humanoid.WalkSpeed = MountInfo.MountSpeed
    self.EquipMaid:GiveTask(function()
        if humanoid and humanoid.Parent then
            humanoid.WalkSpeed = Information.PlayerDefaultSpeed
        end
    end)
end

function HorseMount.ApplyLocalEffects(self: Class)
    self.EquipMaid.Startup = task.defer(function()
        local character = self.Player.Character
        local humanoid = character and character:FindFirstChild("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not character or not humanoid or not root then
            return
        end

        local mountModel = character:FindFirstChild("Mount_" .. self.MountId)
            or character:WaitForChild("Mount_" .. self.MountId, 3)
        if not mountModel or self.Player.Character ~= character then
            return
        end

        local animations = mountModel:FindFirstChild("Animations")
        if not animations then
            return
        end

        self:PreloadAnimations(humanoid, animations)
        self:SetupInitialState(humanoid, mountModel, character, animations)
        self:SetupLeanEffect(humanoid, root)

        self.EquipMaid:GiveTask(task.delay(0.1, function()
            self:SetupLeanEffect(humanoid, root)
        end))

        self:SetupSprintListeners(humanoid, animations, root)
        self:SetupMovementListeners(humanoid, animations, root)
    end)
end

function HorseMount.OnMountStop(self: Class)
    self.CurrentMountTrack = nil
    self.CurrentPlayerTrack = nil
    self.IsMoving = nil
    self.IsMountSprinting = nil
    self.CurrentSound = nil
    self.FovTween = nil

    self.Player:SetAttribute("Momentum_Lean_Factor", nil)

    self.EquipMaid:DoCleaning()
end

function HorseMount.StopTrack(self: Class, animationTrack: AnimationTrack)
    if not animationTrack then
        return
    end
    animationTrack:Stop()
end

return HorseMount
