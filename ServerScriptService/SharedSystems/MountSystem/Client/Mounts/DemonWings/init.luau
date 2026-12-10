local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FlightMovement = require(script.Parent.Parent.FlightMovement)
local Information = require(ReplicatedStorage.Shared.Information)
local MountController = require(script.Parent.Parent.MountController)
local suspendIdleAnimations = require(ReplicatedStorage.Shared.AnimationIdleSuppression)

local DemonWings = {}
DemonWings.__index = DemonWings
setmetatable(DemonWings, MountController)

local MountInfo = Information.Mounts.DemonWings

type DemonWings = typeof(setmetatable({} :: {}, DemonWings))
export type Class = DemonWings & MountController.Class

function DemonWings.new(mountName: string, mountId: string, mountData: {}, params: {}): Class
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params) :: any, DemonWings) :: Class

    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil

    return self
end

function DemonWings.SetupInitialState(self: Class, humanoid, mountModel, character, animations, root)
    self.Player:SetAttribute("MountSpeed", MountInfo.MountSpeed)
    self.EquipMaid:GiveTask(function()
        self.Player:SetAttribute("MountSpeed", nil)
    end)

    local tracks = self.TimeManager:PlayAnimationsSynced({
        {
            Model = character,
            Animation = animations.PlayerIdle,
            Priority = Enum.AnimationPriority.Action,
            Looped = true
        },
        {
            Model = mountModel,
            Animation = animations.MountIdle,
            Priority = Enum.AnimationPriority.Action,
            Looped = true
        }
    })
    self.CurrentPlayerTrack, self.CurrentMountTrack = tracks[1], tracks[2]
    self.EquipMaid:GiveTasks(self.CurrentPlayerTrack, self.CurrentMountTrack)
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if animator then
        self.EquipMaid:GiveTask(suspendIdleAnimations(animator))
    end

    humanoid.WalkSpeed = MountInfo.MountSpeed
    self.EquipMaid:GiveTask(function()
        if humanoid and humanoid.Parent then
            humanoid.WalkSpeed = Information.PlayerDefaultSpeed
        end
    end)

    self:SetupFlightMovement(humanoid, root)

    return self.CurrentPlayerTrack
end

function DemonWings.SetupFlightMovement(self: Class, humanoid, root)
    FlightMovement.Setup(self.EquipMaid, humanoid, root, MountInfo)
end

function DemonWings.SetupLeanEffect(self: Class, humanoid, root)
    local mountModel = self.Player.Character:FindFirstChild("Mount_" .. self.MountId)
    local mountPrimaryPart = mountModel and (mountModel.PrimaryPart or mountModel:FindFirstChildWhichIsA("BasePart"))
    local mountWeld = mountPrimaryPart and mountPrimaryPart:FindFirstChildWhichIsA("Weld")
    if not mountWeld then
        return
    end

    local MOMENTUM_FACTOR = 0.015
    local MAX_LEAN = 0.35
    local MAX_PITCH = 0.75

    self.Player:SetAttribute("Momentum_Lean_Factor", MOMENTUM_FACTOR / 2)
    self.Player:SetAttribute("PitchLean", 0.75)

    local originalC0 = mountWeld.C0
    self.EquipMaid:GiveTask(RunService.Heartbeat:Connect(function(deltaTime)
        if not root or not root.Parent or not humanoid or not humanoid.Parent then
            return
        end
        if not mountWeld or not mountWeld.Parent then
            return
        end

        local direction = root.CFrame:VectorToObjectSpace(humanoid.MoveDirection)
        local momentum = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity) * MOMENTUM_FACTOR

        local sideMomentum = math.clamp(math.abs(momentum.X), 0, math.huge)
        local forwardMomentum = math.clamp(math.abs(momentum.Z), 0, math.huge)

        local roll = math.clamp(direction.X * sideMomentum, -MAX_LEAN, MAX_LEAN)
        local _pitch = math.clamp(direction.Z * forwardMomentum, -MAX_PITCH, MAX_PITCH)

        mountWeld.C0 = mountWeld.C0:Lerp(originalC0 * CFrame.Angles(0, 0, -roll), deltaTime * 15)
    end))
end

function DemonWings.ApplyLocalEffects(self: Class)
    local character = self.Player.Character
    local humanoid = character and character:FindFirstChild("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not character or not humanoid or not root then
        return
    end

    local mountModel = character:FindFirstChild("Mount_" .. self.MountId)
        or character:WaitForChild("Mount_" .. self.MountId, 3)
    if not mountModel then
        return
    end

    local animations = mountModel:FindFirstChild("Animations")
    if not animations then
        return
    end

    self:SetupInitialState(humanoid, mountModel, character, animations, root)
    self.EquipMaid:GiveTask(task.delay(0.1, function()
        self:SetupLeanEffect(humanoid, root)
    end))
end

function DemonWings.OnMountStop(self: Class)
    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil
    self.Player:SetAttribute("Momentum_Lean_Factor", nil)
    self.Player:SetAttribute("PitchLean", nil)
    self.EquipMaid:DoCleaning()
end

return DemonWings
