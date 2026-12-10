local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Information = require(ReplicatedStorage.Shared.Information)
local MountController = require(script.Parent.Parent.MountController)

local NimbusCloud = {}
NimbusCloud.__index = NimbusCloud
setmetatable(NimbusCloud, MountController)

local MountInfo = Information.Mounts.NimbusCloud

type NimbusCloud = typeof(setmetatable({} :: {}, NimbusCloud))
export type Class = NimbusCloud & MountController.Class

function NimbusCloud.new(mountName: string, mountId: string, mountData: {}, params: {}): Class
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params) :: any, NimbusCloud) :: Class

    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil

    return self
end

function NimbusCloud.SetupInitialState(self: Class, humanoid, mountModel, character, animations, root)
    self.Player:SetAttribute("MountSpeed", MountInfo.MountSpeed)
    self.EquipMaid:GiveTask(function()
        self.Player:SetAttribute("MountSpeed", nil)
    end)

    local equipMaid = self.EquipMaid
    local generation = self._SetupGeneration
    local timeManager = self.TimeManager
    local tracks = {}
    for _, entry in
        {
            { Model = character, Animation = animations.Idle },
            { Model = mountModel, Animation = animations.MountIdle }
        }
    do
        local track =
            timeManager:PlayAnimation(entry.Model, entry.Animation, Enum.AnimationPriority.Action, true, true, true)
        if self.EquipMaid ~= equipMaid or self._SetupGeneration ~= generation then
            track:Destroy()
            return
        end
        equipMaid:GiveTask(track)
        table.insert(tracks, track)
    end

    while true do
        if self.EquipMaid ~= equipMaid or self._SetupGeneration ~= generation then
            return
        end
        if tracks[1].Length > 0 and tracks[2].Length > 0 then
            break
        end
        task.wait()
    end
    for _, track in tracks do
        track:Play()
        timeManager:AdjustSpeed(track)
    end
    self.CurrentPlayerTrack, self.CurrentMountTrack = tracks[1], tracks[2]

    local hipHeight = humanoid.HipHeight
    humanoid.HipHeight = hipHeight + 3
    humanoid.WalkSpeed = MountInfo.MountSpeed
    self.EquipMaid:GiveTask(function()
        if humanoid and humanoid.Parent then
            humanoid.HipHeight = hipHeight
            humanoid.WalkSpeed = Information.PlayerDefaultSpeed
        end
    end)

    return self.CurrentPlayerTrack
end

function NimbusCloud.SetupLeanEffect(self: Class, humanoid, root)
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

function NimbusCloud.ApplyLocalEffects(self: Class)
    self._SetupGeneration = (self._SetupGeneration or 0) + 1
    local generation = self._SetupGeneration
    local equipMaid = self.EquipMaid
    local character = self.Player.Character
    local humanoid = character and character:FindFirstChild("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not character or not humanoid or not root then
        return
    end

    local mountModel = character:FindFirstChild("Mount_" .. self.MountId)
        or character:WaitForChild("Mount_" .. self.MountId, 3)
    if self.EquipMaid ~= equipMaid or self._SetupGeneration ~= generation then
        return
    end
    if not mountModel then
        return
    end

    local animations = mountModel:FindFirstChild("Animations")
    if not animations then
        return
    end

    if not self:SetupInitialState(humanoid, mountModel, character, animations, root) then
        return
    end
    self.EquipMaid:GiveTask(task.delay(0.1, function()
        if self.EquipMaid ~= equipMaid or self._SetupGeneration ~= generation then
            return
        end
        self:SetupLeanEffect(humanoid, root)
    end))
end

function NimbusCloud.OnMountStop(self: Class)
    self._SetupGeneration = (self._SetupGeneration or 0) + 1
    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil
    self.Player:SetAttribute("Momentum_Lean_Factor", nil)
    self.EquipMaid:DoCleaning()
end

return NimbusCloud
