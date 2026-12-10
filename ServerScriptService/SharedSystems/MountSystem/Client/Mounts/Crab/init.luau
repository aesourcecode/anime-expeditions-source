local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Information = require(ReplicatedStorage.Shared.Information)
local MountController = require(script.Parent.Parent.MountController)

local Sounds = script.Sounds
local Camera = workspace.CurrentCamera

local Crab = {}
Crab.__index = Crab
setmetatable(Crab, MountController)

local MountInfo = Information.Mounts.Crab

type Crab = typeof(setmetatable({} :: {}, Crab))
export type Class = Crab & MountController.Class

function Crab.new(mountName: string, mountId: string, mountData: {}, params: {}): Class
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params) :: any, Crab) :: Class

    self.CurrentMountTrack = nil
    self.CurrentPlayerTrack = nil
    self.IsMoving = false

    return self
end

function Crab.SwapSounds(self: Class, root: BasePart, soundAsset: Sound?)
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

function Crab.SwapAnimations(self: Class, mountAnim: Animation, playerAnim: Animation)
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

    for _, track in animator:GetPlayingAnimationTracks() do
        track:Stop()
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

function Crab.UpdateMovement(self: Class, humanoid, animations, root)
    local char = self.Player.Character
    if not char or not char.Parent or not humanoid or not humanoid.Parent then
        return
    end
    if not char:FindFirstChild("HumanoidRootPart") then
        return
    end

    local isMoving = humanoid.MoveDirection.Magnitude > 0

    if self.IsMoving ~= isMoving then
        self.IsMoving = isMoving

        if self.IsMoving then
            self:SwapAnimations(animations.Walk, animations.PlayerWalk)
            self:SwapSounds(root, Sounds.Walk)
        else
            self:SwapAnimations(animations.Idle, animations.PlayerIdle)
            self:SwapSounds(root, nil)
        end
    end
end

function Crab.SetupMovementListeners(self: Class, humanoid, animations, root)
    self:UpdateMovement(humanoid, animations, root)

    self.EquipMaid:GiveTask(humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
        self:UpdateMovement(humanoid, animations, root)
    end))
end

function Crab.TweenFOV(self: Class, target: number)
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

function Crab.SetupLeanEffect(self: Class, humanoid, root)
    local mountModel = self.Player.Character:FindFirstChild("Mount_" .. self.MountId)
    local mountPrimaryPart = mountModel and (mountModel.PrimaryPart or mountModel:FindFirstChildWhichIsA("BasePart"))
    local mountWeld = mountPrimaryPart and mountPrimaryPart:FindFirstChildWhichIsA("Weld")
    local _rootJoint = root:FindFirstChild("RootJoint")
    local originalC0 = mountWeld and mountWeld.C0 or CFrame.new()
    self.Player:SetAttribute("Momentum_Lean_Factor", 0.0001)
    self.Player:SetAttribute("Momentum_Roll_Factor", 0)
end

function Crab.PreloadAnimations(self: Class, humanoid, animations)
    local charAnimator = humanoid:FindFirstChildOfClass("Animator")
    for _, anim in { animations.PlayerIdle, animations.PlayerWalk } do
        charAnimator:LoadAnimation(anim):Stop(0)
    end

    local mountModel = self.Player.Character:FindFirstChild("Mount_" .. self.MountId)
    local mountAnimator = mountModel.AnimationController.Animator
    for _, anim in { animations.Idle, animations.Walk } do
        mountAnimator:LoadAnimation(anim):Stop(0)
    end
end

function Crab.SetupInitialState(self: Class, humanoid, mountModel, character, animations)
    self.Player:SetAttribute("MountSpeed", MountInfo.MountSpeed)
    self.EquipMaid:GiveTask(function()
        self.Player:SetAttribute("MountSpeed", nil)
    end)

    self:SwapAnimations(animations.Idle, animations.PlayerIdle)

    local hipHeight = humanoid.HipHeight
    humanoid.HipHeight = hipHeight + 8
    humanoid.WalkSpeed = MountInfo.MountSpeed
    humanoid.WalkSpeed = MountInfo.MountSpeed
    self.EquipMaid:GiveTask(function()
        if humanoid and humanoid.Parent then
            humanoid.HipHeight = hipHeight
            humanoid.WalkSpeed = Information.PlayerDefaultSpeed
        end
    end)
end

function Crab.ApplyLocalEffects(self: Class)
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
        self:SetupMovementListeners(humanoid, animations, root)
    end)
end

function Crab.OnMountStop(self: Class)
    self.CurrentMountTrack = nil
    self.CurrentPlayerTrack = nil
    self.IsMoving = nil
    self.CurrentSound = nil
    self.FovTween = nil

    self.Player:SetAttribute("Momentum_Lean_Factor", nil)
    self.Player:SetAttribute("Momentum_Roll_Factor", nil)

    self.EquipMaid:DoCleaning()
end

function Crab.StopTrack(self: Class, animationTrack: AnimationTrack)
    if not animationTrack then
        return
    end
    animationTrack:Stop()
end

return Crab
