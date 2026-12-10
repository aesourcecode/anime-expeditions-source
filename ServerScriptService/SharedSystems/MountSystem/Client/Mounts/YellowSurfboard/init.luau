local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Information = require(ReplicatedStorage.Shared.Information)
local MountController = require(script.Parent.Parent.MountController)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Surfboard = {}
Surfboard.__index = Surfboard
setmetatable(Surfboard, MountController)

local MountInfo = Information.Mounts.YellowSurfboard

type Surfboard = typeof(setmetatable({} :: {}, Surfboard))
export type Class = Surfboard & MountController.Class

function Surfboard.new(mountName: string, mountId: string, mountData: {}, params: {}): Class
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params) :: any, Surfboard) :: Class

    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil

    return self
end

function Surfboard.SetupInitialState(self: Class, humanoid, mountModel, character, animations, root)
    self.Player:SetAttribute("MountSpeed", MountInfo.MountSpeed)
    self.EquipMaid:GiveTask(function()
        self.Player:SetAttribute("MountSpeed", nil)
    end)

    local tracks = self.TimeManager:PlayAnimationsSynced({
        { Model = character, Animation = animations.Idle, Priority = Enum.AnimationPriority.Action, Looped = true },
        {
            Model = mountModel,
            Animation = animations.MountIdle,
            Priority = Enum.AnimationPriority.Action,
            Looped = true
        }
    })
    self.CurrentPlayerTrack, self.CurrentMountTrack = tracks[1], tracks[2]
    self.EquipMaid:GiveTasks(self.CurrentPlayerTrack, self.CurrentMountTrack)

    local hipHeight = humanoid.HipHeight
    humanoid.HipHeight = hipHeight + 1.5
    humanoid.WalkSpeed = MountInfo.MountSpeed
    self.EquipMaid:GiveTask(function()
        if humanoid and humanoid.Parent then
            humanoid.HipHeight = hipHeight
            humanoid.WalkSpeed = Information.PlayerDefaultSpeed
        end
    end)

    return self.CurrentPlayerTrack
end

function Surfboard.SetupLeanEffect(self: Class, humanoid, root)
    local mountModel = self.Player.Character:FindFirstChild("Mount_" .. self.MountId)
    local mountPrimaryPart = mountModel and (mountModel.PrimaryPart or mountModel:FindFirstChildWhichIsA("BasePart"))
    local mountWeld = mountPrimaryPart and mountPrimaryPart:FindFirstChildWhichIsA("Weld")
    if not mountWeld then
        return
    end

    local MOMENTUM_FACTOR = 0.01
    local MAX_LEAN = 0.25

    self.Player:SetAttribute("Momentum_Lean_Factor", MOMENTUM_FACTOR / 2)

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
        momentum = Vector3.new(math.clamp(math.abs(momentum.X), 0, math.huge), 0, 0)
        local x = math.clamp(direction.X * momentum.X, -MAX_LEAN, MAX_LEAN)
        mountWeld.C0 = mountWeld.C0:Lerp(originalC0 * CFrame.Angles(0, 0, -x), deltaTime * 15)
    end))
end

function Surfboard.OnMountStart(self: Class, player: Player)
    self.Player = player
    self.IsLocalPlayer = (player == Players.LocalPlayer)

    if self.IsLocalPlayer then
        self:ApplyLocalEffects()
        return
    end

    local character = player.Character
    if not character then
        return
    end

    self.EquipMaid:GiveTask(task.defer(function()
        local mountModel = character:FindFirstChild("Mount_" .. self.MountId)
            or character:WaitForChild("Mount_" .. self.MountId, 3)
        if not mountModel then
            return
        end

        local animations = mountModel:FindFirstChild("Animations") or mountModel:WaitForChild("Animations", 3)
        local idle = animations and (animations:FindFirstChild("MountIdle") or animations:WaitForChild("MountIdle", 3))
        if not idle or player.Character ~= character or mountModel.Parent ~= character then
            return
        end

        local track = Utils:PlayAnimation(mountModel, idle, Enum.AnimationPriority.Action, true, true)
        if track then
            self.EquipMaid:GiveTask(track)
        end
    end))
end

function Surfboard.ApplyLocalEffects(self: Class)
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

function Surfboard.OnMountStop(self: Class)
    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil
    self.Player:SetAttribute("Momentum_Lean_Factor", nil)
    self.EquipMaid:DoCleaning()
end

return Surfboard
