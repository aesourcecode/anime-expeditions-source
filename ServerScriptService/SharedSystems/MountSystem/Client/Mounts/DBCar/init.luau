local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Information = require(ReplicatedStorage.Shared.Information)
local MountController = require(script.Parent.Parent.MountController)

local DBCar = {}
DBCar.__index = DBCar
setmetatable(DBCar, MountController)

local MountInfo = Information.Mounts.DBCar

type DBCar = typeof(setmetatable({} :: {}, DBCar))
export type Class = DBCar & MountController.Class

function DBCar.new(mountName: string, mountId: string, mountData: {}, params: {}): Class
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params) :: any, DBCar) :: Class

    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil

    return self
end

function DBCar.SetupParticipantEffects(self: Class, mountModel: Model, seatPart: BasePart, seatName: string)
    local character = self.Player.Character
    if not character then
        return
    end

    local animations = mountModel:FindFirstChild("Animations")
    local passengerAnim = animations:FindFirstChild("Player" .. seatPart.Name)
    if not passengerAnim then
        return
    end

    local track = self.TimeManager:PlayAnimation(character, passengerAnim, Enum.AnimationPriority.Action, true)
    self:SyncTrackToRideStart(track)
    self.EquipMaid:GiveTask(track)
end

function DBCar.SetupInitialState(self: Class, humanoid, mountModel, character, animations, root)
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
        { Model = mountModel, Animation = animations.Idle, Priority = Enum.AnimationPriority.Action, Looped = true }
    })
    self.CurrentPlayerTrack, self.CurrentMountTrack = tracks[1], tracks[2]
    self:SyncTrackToRideStart(self.CurrentPlayerTrack)
    self:SyncTrackToRideStart(self.CurrentMountTrack)
    self.EquipMaid:GiveTasks(self.CurrentPlayerTrack, self.CurrentMountTrack)

    local hipHeight = humanoid.HipHeight
    humanoid.HipHeight = hipHeight + 5
    humanoid.WalkSpeed = MountInfo.MountSpeed
    self.EquipMaid:GiveTask(function()
        if humanoid and humanoid.Parent then
            humanoid.HipHeight = hipHeight
            humanoid.WalkSpeed = Information.PlayerDefaultSpeed
        end
    end)

    return self.CurrentPlayerTrack
end

function DBCar.SetupLeanEffect(self: Class, humanoid, root)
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

function DBCar.ApplyLocalEffects(self: Class)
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

function DBCar.OnMountStop(self: Class)
    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil
    self.Player:SetAttribute("Momentum_Lean_Factor", nil)
    self.EquipMaid:DoCleaning()
end

return DBCar
