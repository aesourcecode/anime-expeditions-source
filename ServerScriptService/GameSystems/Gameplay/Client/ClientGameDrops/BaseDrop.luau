local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)

local Player = Players.LocalPlayer

local BaseDrop = {}
BaseDrop.__index = BaseDrop

export type Class = typeof(setmetatable(
    {} :: {
        DropInfo: Types.GameRewardPickup,
        Range: number,
        Id: string,

        Part: BasePart?,
        IsCollected: boolean,

        Collected: Signal.Signal<>,
        Destroyed: Signal.Signal<>,
        Maid: Maid.Class
    },
    BaseDrop
))

function BaseDrop.new(dropId: string, dropInfo: Types.GameRewardPickup, timeManager: TimeManager.Class)
    local self = setmetatable({
        DropInfo = dropInfo,
        Range = dropInfo.Range or 6,
        Id = dropId,

        Part = nil,
        IsCollected = false,
        IsDragging = false,

        Collected = Signal.new(),
        Destroyed = Signal.new(),
        TimeManager = timeManager,
        Maid = Maid.new()
    }, BaseDrop) :: Class

    self.Maid:GiveTask(self.Collected)
    self.Maid:GiveTask(self.Destroyed)

    return self
end

function BaseDrop.GetId(self: Class): string
    return self.Id
end

function BaseDrop.GetDrop(self: Class): BasePart?
    return self.Part
end

function BaseDrop.CreatePart(self: Class): Part
    local drop = Instance.new("Part")
    drop.Size = self.DropInfo.Size or Vector3.new(1, 1, 1)
    drop.Color = self.DropInfo.Color or Color3.fromRGB(255, 214, 65)
    drop.Shape = self.DropInfo.Shape or Enum.PartType.Block
    drop.Material = self.DropInfo.Material or Enum.Material.Neon
    drop.Transparency = 1
    drop.Anchored = false
    drop.CanCollide = true
    drop.CanQuery = false
    drop.CanTouch = false
    drop.Name = self.Id
    return drop
end

function BaseDrop.Decorate(self: Class, part: Part)
    local billboardGui = Instance.new("BillboardGui")
    billboardGui.Size = UDim2.fromScale(1, 1)
    billboardGui.Brightness = 2
    billboardGui.Parent = part

    local imageLabel = Instance.new("ImageLabel")
    imageLabel.Size = UDim2.fromScale(1, 1)
    imageLabel.BackgroundTransparency = 1
    imageLabel.Image = "rbxassetid://101750208702141"
    imageLabel.Parent = billboardGui
end

function BaseDrop.Launch(self: Class, part: Part)
    part.AssemblyLinearVelocity = Vector3.new(math.random(-15, 15), 50, math.random(-15, 15))
    self.TimeManager:delay(1, function()
        if part and part.Parent and not self.IsCollected then
            part.AssemblyAngularVelocity = Vector3.zero
        end
    end)
end

function BaseDrop.GetCollectSoundName(self: Class)
    return "CollectOrb"
end

function BaseDrop.OnCollect(self: Class)
    local part = self:GetDrop()
    if not part or not part.Parent then
        return
    end

    part.CanTouch = false
    GeneralUtils.Effects:PlaySoundEffect(self:GetCollectSoundName())

    local tween = TweenService:Create(
        part,
        self.DropInfo.CollectTween or TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Size = Vector3.new(0.05, 0.05, 0.05), Transparency = 1 }
    )
    tween:Play()

    self.Maid:GiveTask(tween.Completed:Once(function()
        if next(self) then
            Nodes.SEND_GAME_REQUEST:FireSelf(nil, "CollectPickup", self:GetId())
            self:Destroy()
        end
    end))
end

function BaseDrop.Collect(self: Class)
    if self.IsCollected then
        return
    end
    self.IsCollected = true

    self:OnCollect()
    self.Collected:Fire()
end

function BaseDrop.OnTouched(self: Class, hit: BasePart)
    local character = Player.Character
    if not character or not hit:IsDescendantOf(character) then
        return
    end
    self:Collect()
end

function BaseDrop.Spawn(self: Class): Class
    local part = self:CreatePart()
    part.Position = self.DropInfo.Position + Vector3.new(0, part.Size.Y + 0.5, 0)
    part.Parent = workspace
    self.Part = part

    self.Maid:GiveTask(part)
    -- self.Maid:GiveTask(part.Touched:Connect(function(hit) self:OnTouched(hit) end))

    self:Decorate(part)
    self:Launch(part)

    if self.DropInfo.Duration then
        self.Maid:GiveTask(self.TimeManager:delay(self.DropInfo.Duration, function()
            if not self.IsCollected then
                self:Destroy()
            end
        end))
    end

    if self.DropInfo.DragSpeed then
        self.Maid:GiveTask(self.TimeManager:delay(1, function()
            self:StartDrag()
        end))
    end

    return self
end

function BaseDrop.StartDrag(self: Class)
    if self.IsDragging or self.IsCollected then
        return
    end
    self.IsDragging = true

    local part = self.Part
    if not part or not part.Parent then
        return
    end

    part.Anchored = true
    part.CanCollide = false

    local dragSpeed = self.DropInfo.DragSpeed or 1

    local connection
    connection = RunService.Heartbeat:Connect(function(dt: number)
        if not part or not part.Parent or self.IsCollected then
            connection:Disconnect()
            return
        end

        local character = Player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then
            return
        end

        local targetPosition = root.Position
        local distance = (targetPosition - part.Position).Magnitude
        part.CFrame = CFrame.new(part.Position:Lerp(targetPosition, math.min(dragSpeed * dt / distance, 1)))
    end)
    self.Maid:GiveTask(connection)
end

function BaseDrop.Update(self: Class)
    local character = Player.Character
    if not character then
        return
    end

    local playerPosition = character:GetPivot().Position
    local dropPosition = self.Part.Position
    local magnitude = (playerPosition - dropPosition).Magnitude
    local range = self.Range

    if magnitude <= range then
        self:Collect()
    end
end

function BaseDrop.Destroy(self: Class)
    self.Destroyed:Fire()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return BaseDrop
