local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local MountController = require(script.Parent.Parent.MountController)
local Nodes = require(ReplicatedStorage.Nodes)
local playersFolder = game.Workspace:WaitForChild("Players")

local Sounds = script.Sounds

local AEBike = {}
AEBike.__index = AEBike
setmetatable(AEBike, MountController)

local MountInfo = Information.Mounts.AEBike
local SLIDE_CONFIG = {
    DirectionDot = 0, -- Minimum direction
    MaxSpeedThreshold = 30, -- Speed to trigger the slide
    TimeAtMaxSpeed = 1.25, -- Seconds at max speed to be able to slide
    SlideDeceleration = 40, -- How fast to slow down during slide
    MinSlideSpeed = 1.5, -- Duration of slide velocity
    MovementThreshold = 0.1 -- Threshold to detect movement input
}

type AEBike = typeof(setmetatable({} :: {}, AEBike))
export type Class = AEBike & MountController.Class

function AEBike.new(mountName: string, mountId: string, mountData: {}, params: {}): Class
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params) :: any, AEBike) :: Class

    self.TimeAtMaxSpeed = 0
    self.IsSliding = false
    self.SlideMaid = Maid.new()
    self.CurrentBodyVelocity = nil
    self.CurrentDriveTween = nil
    self.IsSlideUnlocked = false
    self.CurrentBikeTrack = nil
    self.CurrentPlayerTrack = nil
    self.DriveSound = nil
    self.IsMoving = false
    self.IsManualSlide = false

    return self
end

function AEBike.StartSlideInput(self: Class)
    if self.IsSliding or self.TimeAtMaxSpeed < SLIDE_CONFIG.TimeAtMaxSpeed / 2 then
        return
    end

    local character = self.Player.Character
    local humanoid = character and character:FindFirstChild("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not character or not humanoid or not root then
        return
    end

    local mountModel = character:FindFirstChild("Mount_" .. self.MountId)
    if not mountModel then
        return
    end

    local currentVelocity = root.AssemblyLinearVelocity
    self.CurrentBodyVelocity = self:StartSlide(character, humanoid, root, mountModel, self.SlideMaid, currentVelocity)
    self.IsSliding = true
    self.IsManualSlide = true
    self.TimeAtMaxSpeed = 0
    self.IsSlideUnlocked = false

    if self.DriveSound then
        -- self.DriveSound:Stop() self:FadeDriveSound(self.DriveSound, 0.3, 0)
    end

    if self.CurrentBikeTrack then
        self:StopTrack(self.CurrentBikeTrack)
    end
end

function AEBike.SetupCustomInput(self: Class)
    self.EquipMaid:GiveTask(UserInputService.InputBegan:Connect(function(input, gameProcess)
        if gameProcess then
            return
        end
        if input.KeyCode ~= Enum.KeyCode.Q then
            return
        end

        self:StartSlideInput()
    end))

    -- Hide dash button, show slide button on mobile
    Nodes.TOGGLE_MOBILE_DASH:FireSelf(false)
    local btn, gui = Nodes.CREATE_MOBILE_BUTTON:InvokeSelf({
        Name = "BikeSlideGui",
        Image = "rbxassetid://86464076741839",
        PressedImage = "rbxassetid://116180969030145"
    })
    if btn then
        self.EquipMaid:GiveTask(btn.Activated:Connect(function()
            self:StartSlideInput()
        end))
        self.EquipMaid:GiveTask(function()
            gui:Destroy()
            Nodes.TOGGLE_MOBILE_DASH:FireSelf(true)
        end)
    end
end

function AEBike.SetupInitialState(self: Class, humanoid, mountModel, character, animations, root)
    self.Player:SetAttribute("MountSpeed", MountInfo.MountSpeed)
    self.EquipMaid:GiveTask(function()
        self.Player:SetAttribute("MountSpeed", nil)
    end)

    local sound = self.TimeManager:PlaySound(root, Sounds.Idle, true)

    local tracks = self.TimeManager:PlayAnimationsSynced({
        {
            Model = character,
            Animation = animations.PlayerIdle,
            Priority = Enum.AnimationPriority.Action,
            Looped = true
        },
        { Model = mountModel, Animation = animations.Idle, Priority = Enum.AnimationPriority.Action, Looped = true }
    })
    self.CurrentPlayerTrack, self.CurrentBikeTrack = tracks[1], tracks[2]
    self.EquipMaid:GiveTasks(sound, self.CurrentPlayerTrack, self.SlideMaid, self.CurrentBikeTrack)

    humanoid.WalkSpeed = MountInfo.MountSpeed
    self.EquipMaid:GiveTask(function()
        if humanoid and humanoid.Parent then
            humanoid.WalkSpeed = Information.PlayerDefaultSpeed
        end
    end)

    return self.CurrentPlayerTrack
end

function AEBike.SetupLeanAndSlideDetection(
    self: Class,
    humanoid,
    root,
    mountModel,
    character,
    animations,
    playerAnimationTrack
)
    local bikePrimaryPart = mountModel.PrimaryPart or mountModel:FindFirstChildWhichIsA("BasePart")
    local bikeWeld = bikePrimaryPart and bikePrimaryPart:FindFirstChildWhichIsA("Weld")
    local rootJoint = root:FindFirstChild("RootJoint")
    local originalC0 = bikeWeld and bikeWeld.C0 or CFrame.new()
    local MOMENTUM_FACTOR = 0.009

    self.EquipMaid:GiveTask(RunService.Heartbeat:Connect(function(deltaTime)
        if not root or not root.Parent or not humanoid or not humanoid.Parent then
            return
        end

        if bikeWeld and rootJoint then
            local direction = root.CFrame:VectorToObjectSpace(humanoid.MoveDirection)
            local momentum = root.CFrame:VectorToObjectSpace(root.Velocity) * MOMENTUM_FACTOR
            momentum = Vector3.new(math.clamp(math.abs(momentum.X), 0, math.huge), 0, 0)
            bikeWeld.C0 =
                bikeWeld.C0:Lerp(originalC0 * CFrame.Angles(0, 0, -(direction.X * momentum.X)), deltaTime * 10)
        end

        if not self.IsSliding then
            local currentSpeed = root.AssemblyLinearVelocity.Magnitude
            if currentSpeed >= SLIDE_CONFIG.MaxSpeedThreshold then
                self.TimeAtMaxSpeed += deltaTime
                if not self.IsSlideUnlocked and self.TimeAtMaxSpeed >= SLIDE_CONFIG.TimeAtMaxSpeed then
                    self.IsSlideUnlocked = true
                end
            else
                self.TimeAtMaxSpeed = 0
                self.IsSlideUnlocked = false
            end
        else
            if self.CurrentBodyVelocity then
                local currentSpeed = self.CurrentBodyVelocity.Velocity.Magnitude
                if currentSpeed <= SLIDE_CONFIG.MinSlideSpeed then
                    self:EndSlide(character, humanoid, mountModel, self.SlideMaid)
                    self.IsSliding = false
                    self.IsManualSlide = false
                    self.IsMoving = false
                    self.CurrentBodyVelocity = nil

                    self:StopTrack(self.CurrentBikeTrack)
                    if self.CurrentPlayerTrack and self.CurrentPlayerTrack ~= playerAnimationTrack then
                        self:StopTrack(self.CurrentPlayerTrack)
                    end

                    if mountModel and mountModel.Parent then
                        self.CurrentBikeTrack = self.TimeManager:PlayAnimation(
                            mountModel,
                            animations.Idle,
                            Enum.AnimationPriority.Action,
                            true
                        )
                        self.EquipMaid:GiveTask(self.CurrentBikeTrack)
                    end
                    self.CurrentPlayerTrack = playerAnimationTrack
                else
                    local newSpeed = math.max(currentSpeed - (SLIDE_CONFIG.SlideDeceleration * deltaTime), 0)
                    self.CurrentBodyVelocity.Velocity = root.CFrame.LookVector * newSpeed
                end
            end
        end
    end))
end

function AEBike.SetupMovementListeners(
    self: Class,
    humanoid,
    root,
    mountModel,
    character,
    animations,
    playerAnimationTrack
)
    local prevDot = root.CFrame.LookVector:Dot(humanoid.MoveDirection)

    self.EquipMaid:GiveTask(humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
        if not character or not character.Parent or not humanoid or not humanoid.Parent then
            return
        end

        local root = character:FindFirstChild("HumanoidRootPart")
        local mountModel = character:FindFirstChild("Mount_" .. self.MountId)
        if not root or not mountModel then
            return
        end

        local shouldBeMoving = humanoid.MoveDirection.Magnitude > SLIDE_CONFIG.MovementThreshold
        prevDot = root.CFrame.LookVector:Dot(humanoid.MoveDirection)

        if self.IsSliding and shouldBeMoving and not self.IsManualSlide then
            self:EndSlide(character, humanoid, mountModel, self.SlideMaid)
            self.IsSliding = false
            self.IsMoving = true
            self.TimeAtMaxSpeed = 0
            self.IsSlideUnlocked = false
            self.CurrentBodyVelocity = nil

            self:StopTrack(self.CurrentBikeTrack)
            self.CurrentBikeTrack =
                self.TimeManager:PlayAnimation(mountModel, animations.Moving, Enum.AnimationPriority.Action, true)
            self.EquipMaid:GiveTask(self.CurrentBikeTrack)
            return
        end

        if shouldBeMoving ~= self.IsMoving and not self.IsSliding then
            self.IsMoving = shouldBeMoving
            self:StopTrack(self.CurrentBikeTrack)

            if self.IsMoving then
                self.CurrentBikeTrack =
                    self.TimeManager:PlayAnimation(mountModel, animations.Moving, Enum.AnimationPriority.Action, true)
            else
                self.CurrentBikeTrack =
                    self.TimeManager:PlayAnimation(mountModel, animations.Idle, Enum.AnimationPriority.Action, true)
            end
            self.EquipMaid:GiveTask(self.CurrentBikeTrack)
        end
    end))
end

function AEBike.ApplyLocalEffects(self: Class)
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

    local playerAnimationTrack = self:SetupInitialState(humanoid, mountModel, character, animations, root)
    self:SetupLeanAndSlideDetection(humanoid, root, mountModel, character, animations, playerAnimationTrack)
    self:SetupMovementListeners(humanoid, root, mountModel, character, animations, playerAnimationTrack)
end

function AEBike.OnMountStop(self: Class)
    if self.IsSliding and self.SlideMaid then
        local character = self.Player and self.Player.Character
        local humanoid = character and character:FindFirstChild("Humanoid")
        local mountModel = character and character:FindFirstChild("Mount_" .. self.MountId)

        if humanoid and mountModel then
            self:EndSlide(character, humanoid, mountModel, self.SlideMaid)
        end
    end

    self.TimeAtMaxSpeed = nil
    self.IsSliding = nil
    self.CurrentBodyVelocity = nil
    self.CurrentDriveTween = nil
    self.IsSlideUnlocked = nil
    self.CurrentBikeTrack = nil
    self.CurrentPlayerTrack = nil
    self.DriveSound = nil
    self.IsMoving = nil
    self.IsManualSlide = nil

    self.EquipMaid:DoCleaning()
end

function AEBike.FadeDriveSound(self: Class, driveSound: Sound, tweenDuration: number, volumeTarget: number)
    if not driveSound then
        return
    end

    if self.CurrentDriveTween then
        self.CurrentDriveTween:Cancel()
        self.CurrentDriveTween:Destroy()
    end

    self.CurrentDriveTween = TweenService:Create(driveSound, TweenInfo.new(tweenDuration), { Volume = volumeTarget })
    self.CurrentDriveTween:Play()
    self.EquipMaid:GiveTask(self.CurrentDriveTween)
end

function AEBike.StopTrack(self: Class, animationTrack: AnimationTrack)
    if not animationTrack then
        return
    end
    animationTrack:Stop()
end

function AEBike.StartSlide(self: Class, character, humanoid, root, mountModel, slideMaid, initialVelocity)
    local animations = mountModel:FindFirstChild("Animations")
    if not animations then
        return
    end

    local tracks = self.TimeManager:PlayAnimationsSynced({
        { Model = mountModel, Animation = animations.Slide, Priority = Enum.AnimationPriority.Action4, Looped = false },
        {
            Model = character,
            Animation = animations.PlayerSlide,
            Priority = Enum.AnimationPriority.Action4,
            Looped = false
        }
    })
    local bikeSlideTrack, playerSlideTrack = tracks[1], tracks[2]

    local slideSound = self.TimeManager:PlaySound(root, Sounds.Slide)

    local mass = math.min(root.AssemblyMass * 2000, 50000) -- 100000
    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = Vector3.new(mass, 0, mass)
    bodyVelocity.Velocity = Vector3.new(initialVelocity.X, 0, initialVelocity.Z)
    bodyVelocity.P = 1250
    bodyVelocity.Parent = root

    humanoid.WalkSpeed = 0

    slideMaid:GiveTasks(bikeSlideTrack, playerSlideTrack, slideSound, bodyVelocity)

    local rayParams = RaycastParams.new()
    rayParams.IncludeInstances = nil
    rayParams.ExcludeInstances = { playersFolder, mountModel }

    local connection
    connection = RunService.RenderStepped:Connect(function()
        if not root or not root.Parent then
            connection:Disconnect()
            return
        end

        local origin = root.CFrame.Position
        local direction = root.CFrame.LookVector * 3
        local result = game.Workspace:Raycast(origin, direction, rayParams)

        if result and result.Instance then
            bodyVelocity.MaxForce = Vector3.new()
            connection:Disconnect()
        end
    end)
    slideMaid:Add(connection)

    return bodyVelocity
end

function AEBike.EndSlide(self: Class, character, humanoid, mountModel, slideMaid)
    slideMaid:DoCleaning()
    if humanoid and humanoid.Parent then
        humanoid.WalkSpeed = MountInfo.MountSpeed
    end
end

return AEBike
