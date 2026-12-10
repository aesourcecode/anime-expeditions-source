local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Information = require(ReplicatedStorage.Shared.Information)
local MountController = require(script.Parent.Parent.MountController)
local DragonFlight = require(script.Parent.Parent.DragonFlight)

local Settings = require(script.Settings)
local BodyFollow = require(script.BodyFollow)

local ShenronDragon = {}
ShenronDragon.__index = ShenronDragon
setmetatable(ShenronDragon, MountController)

local MountInfo = Information.Mounts.ShenronDragon

type ShenronDragon = typeof(setmetatable(
    {} :: {
        CurrentPlayerTrack: AnimationTrack?,
        CurrentMountTrack: AnimationTrack?
    },
    ShenronDragon
))
export type Class = ShenronDragon & MountController.Class

function ShenronDragon.new(mountName: string, mountId: string, mountData: {}, params: {}): Class
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params) :: any, ShenronDragon) :: Class

    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil

    return self
end

function ShenronDragon.SetupInitialState(
    self: Class,
    humanoid: Humanoid,
    mountModel: Model,
    character: Model,
    animations: Instance,
    root: BasePart
): AnimationTrack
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
        }
        -- { Model = mountModel, Animation = animations.Walk, Priority =
        -- Enum.AnimationPriority.Action, Looped = true },
    })
    self.CurrentPlayerTrack = tracks[1]
    self.CurrentPlayerTrack:AdjustSpeed(0.9)
    self.EquipMaid:GiveTasks(self.CurrentPlayerTrack)

    humanoid.WalkSpeed = 0
    self.EquipMaid:GiveTask(function()
        if humanoid and humanoid.Parent then
            humanoid.WalkSpeed = Information.PlayerDefaultSpeed
        end
    end)

    DragonFlight.Setup(self.EquipMaid, self.Player, humanoid, root, Settings, function()
        return MountInfo.MountSpeed
    end)

    return self.CurrentPlayerTrack
end

function ShenronDragon.SetupProceduralAnimation(self: Class, root: BasePart, humanoid: Humanoid)
    local character = self.Player.Character
    if not character then
        return
    end

    local mountModel = character:FindFirstChild("Mount_" .. self.MountId)
        or character:WaitForChild("Mount_" .. self.MountId, 3)
    if not mountModel or not mountModel.Parent then
        return
    end

    local mountRootPart = mountModel:FindFirstChild("RootPart") or mountModel:WaitForChild("RootPart", 3)
    if not mountRootPart or not root.Parent or not mountModel.Parent then
        return
    end

    local follower = BodyFollow.new(mountModel, Settings.Animation)
    if not follower then
        return
    end

    local bindingName = "ShenronBodyFollow_" .. self.Player.UserId .. "_" .. self.MountId
    local wasCulled = false
    RunService:BindToRenderStep(bindingName, Enum.RenderPriority.Character.Value + 1, function(deltaTime: number)
        if not root.Parent or not humanoid.Parent or not mountModel.Parent then
            return
        end

        local camera = workspace.CurrentCamera
        if
            not self.IsLocalPlayer
            and camera
            and (camera.CFrame.Position - root.Position).Magnitude > Settings.Animation.MaxAnimationDistance
        then
            wasCulled = true
            return
        end
        if wasCulled then
            follower:Reset()
            wasCulled = false
        end

        local focusDirection = self.IsLocalPlayer and camera and camera.CFrame.LookVector or nil
        follower:Step(deltaTime, MountInfo.MountSpeed, focusDirection)
    end)

    self.EquipMaid:GiveTask(function()
        RunService:UnbindFromRenderStep(bindingName)
        follower:Destroy()
    end)
end

function ShenronDragon.ApplyLocalEffects(self: Class)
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
        self:SetupProceduralAnimation(root, humanoid)
    end))
end

function ShenronDragon.OnMountStart(self: Class, player: Player)
    self.Player = player
    self.IsLocalPlayer = (player == Players.LocalPlayer)

    if self.IsLocalPlayer then
        self:SetupCustomInput()
        self:ApplyLocalEffects()
        return
    end

    self.EquipMaid:GiveTask(task.delay(0.1, function()
        local character = self.Player.Character
        local humanoid = character and character:FindFirstChild("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not root then
            return
        end

        self:SetupProceduralAnimation(root, humanoid)
    end))
end

function ShenronDragon.OnMountStop(self: Class)
    self.CurrentPlayerTrack = nil
    self.CurrentMountTrack = nil
    self.Player:SetAttribute("Momentum_Lean_Factor", nil)
    self.Player:SetAttribute("Momentum_Roll_Factor", nil)
    self.EquipMaid:DoCleaning()
end

return ShenronDragon
