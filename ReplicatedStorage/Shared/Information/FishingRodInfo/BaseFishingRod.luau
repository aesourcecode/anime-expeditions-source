local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ItemUtils = require(Shared:WaitForChild("ItemUtils"))
local Maid = require("@packages/Maid")
local Utils = require(Shared:WaitForChild("Utils"))

const LoopedStages = {
    Idle = true,
    Waiting = true,
    Reeling = true,
    Wind = true
}

const THROW_SPEED = 45 -- studs/sec, bait travel speed on cast
const REEL_SPEED = 65 -- studs/sec, bait travel speed reeling back in
const BOB_HEIGHT = 0.125 -- studs that bobber floats up/down
const BOB_SPEED = 1.6 -- Decrease to make slower
const ROPE_ADDITIONAL_LENGTH = 0.075

local FishingRod = {}
FishingRod.__index = FishingRod

export type Class = typeof(setmetatable({} :: any, FishingRod))

function FishingRod.new(character: Model, rodModel: Model, assetFolder: Folder)
    local self = setmetatable({
        Character = character,
        RodModel = rodModel,
        AssetFolder = assetFolder,
        CurrentTrack = nil :: AnimationTrack?,
        Bait = nil :: BasePart?,
        TipAnchor = nil :: BasePart?,
        Maid = Maid.new()
    }, FishingRod)
    return self
end

function FishingRod.IsLoopedStage(self: Class, stage: string): boolean
    return LoopedStages[stage] == true
end

function FishingRod.GetTipAttachment(self: Class): Attachment?
    local tip = self.RodModel:FindFirstChild("Tip", true)
    if tip and tip:IsA("Attachment") then
        return tip
    end
    return self.RodModel:FindFirstChildWhichIsA("Attachment", true)
end

function FishingRod.CreateBait(self: Class): BasePart?
    local bobberTemplate = self.AssetFolder:FindFirstChild("Bobber")
    if not bobberTemplate then
        return
    end

    local bait = bobberTemplate:Clone()
    if bait:IsA("Model") then
        bait = bait.PrimaryPart or bait:FindFirstChildWhichIsA("BasePart", true)
    end
    if not bait or not bait:IsA("BasePart") then
        warn(`Bobber for {self.AssetFolder.Name} has no usable BasePart`)
        return
    end

    bait.Anchored = true
    bait.CanCollide = false
    bait.CanQuery = false
    bait.CanTouch = false

    if not bait:FindFirstChildWhichIsA("Attachment") then
        local attachment = Instance.new("Attachment")
        attachment.Name = "Attachment"
        attachment.Parent = bait
    end

    return bait
end

function FishingRod.ThrowBaitTo(self: Class, destination: Vector3)
    self:DestroyBait()

    local tipAttachment = self:GetTipAttachment()
    if not tipAttachment then
        warn(`No "Tip" attachment found on rod model for {self.AssetFolder.Name}, skipping bait throw`)
        return
    end

    local bait = self:CreateBait()
    if not bait then
        return
    end

    self:CreateTipAnchor()
    if not self.TipAnchor then
        return
    end

    local baitAttachment = bait:FindFirstChildWhichIsA("Attachment")
    local anchorAttachment = self.TipAnchor:FindFirstChildWhichIsA("Attachment")
    local rope = Instance.new("RopeConstraint")
    rope.Thickness = 0.04
    rope.Color = BrickColor.Black()
    rope.Visible = true
    rope.Attachment0 = anchorAttachment
    rope.Attachment1 = baitAttachment
    rope.Parent = bait

    bait.CFrame = CFrame.new(self.TipAnchor.Position)
    bait.Parent = workspace

    self.Bait = bait
    self.Maid.Bait = bait
    self.Maid.Rope = rope

    local startPosition = self.TipAnchor.Position
    local distance = (destination - startPosition).Magnitude
    local duration = math.max(distance / THROW_SPEED, 0.1)
    local midPosition = (startPosition + destination) / 2 + Vector3.new(0, 8, 0)

    -- self.Maid.ReelSFX = Utils:PlaySound(self.Character.PrimaryPart,
    -- game.SoundService.SFX.Items.BaseFishingRod.FishingRodUseLoop)

    local elapsed = 0
    local connection
    connection = RunService.Heartbeat:Connect(function(delta: number)
        if not self.Bait then
            -- self.Maid.ReelSFX = nil
            connection:Disconnect()
            return
        end

        elapsed += delta
        self:UpdateTipAnchor()

        local alpha = math.clamp(elapsed / duration, 0, 1)
        local position = Utils:Bezier(startPosition, midPosition, destination, alpha)
        bait.CFrame = CFrame.new(position)
        rope.Length = (position - self.TipAnchor.Position).Magnitude + ROPE_ADDITIONAL_LENGTH

        if elapsed >= duration then
            -- self.Maid.ReelSFX = nil
            connection:Disconnect()
            self:StartIdleBob(destination)
        end
    end)

    self.Maid.BaitThread = connection
end

function FishingRod.StartIdleBob(self: Class, basePosition: Vector3)
    Utils:PlaySoundAt(basePosition, SoundService.SFX.Items.BaseFishingRod.FishingRodLand)
    self.Maid.BaitThread = task.spawn(function()
        local startTime = os.clock()
        local rope = self.Bait:FindFirstChildWhichIsA("RopeConstraint")
        while self.Bait do
            self:UpdateTipAnchor()

            local offset = math.sin((os.clock() - startTime) * BOB_SPEED) * BOB_HEIGHT
            self.Bait.CFrame = CFrame.new(basePosition + Vector3.new(0, offset, 0))

            if self.TipAnchor and rope then
                rope.Length = (self.Bait.Position - self.TipAnchor.Position).Magnitude + ROPE_ADDITIONAL_LENGTH
            end

            task.wait()
        end
    end)
end

function FishingRod.ReelBaitIn(self: Class)
    local bait = self.Bait
    local anchor = self.TipAnchor
    if not bait or not anchor then
        self:DestroyBait()
        return
    end

    local startPosition = bait.Position
    local distance = (anchor.Position - startPosition).Magnitude
    local duration = math.max(distance / REEL_SPEED, 0.1)
    local rope = bait:FindFirstChildWhichIsA("RopeConstraint")

    -- self.Maid.ReelSFX = Utils:PlaySound(self.Character.PrimaryPart,
    -- game.SoundService.SFX.Items.BaseFishingRod.FishingRodUseLoop)

    local elapsed = 0
    local connection
    connection = RunService.Heartbeat:Connect(function(delta: number)
        if not self.Bait or not self.TipAnchor then
            connection:Disconnect()
            return
        end

        elapsed += delta
        self:UpdateTipAnchor()

        local alpha = math.clamp(elapsed / duration, 0, 1)
        local position = startPosition:Lerp(self.TipAnchor.Position, alpha)
        self.Bait.CFrame = CFrame.new(position)
        if rope then
            rope.Length = (position - self.TipAnchor.Position).Magnitude + ROPE_ADDITIONAL_LENGTH
        end

        if elapsed >= duration then
            connection:Disconnect()
            self:DestroyBait()
        end
    end)

    self.Maid.BaitThread = connection
end

function FishingRod.DestroyBait(self: Class)
    -- self.Maid.ReelSFX = nil
    self.Maid.BaitThread = nil
    self.Maid.Rope = nil
    self.Maid.Bait = nil
    self.Bait = nil
    self:DestroyTipAnchor()
end

function FishingRod.CreateTipAnchor(self: Class): BasePart?
    local tipAttachment = self:GetTipAttachment()
    if not tipAttachment then
        return
    end

    local anchor = Instance.new("Part")
    anchor.Name = "FishingTipAnchor"
    anchor.Size = Vector3.new(0.1, 0.1, 0.1)
    anchor.Transparency = 1
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Massless = true
    anchor.CFrame = CFrame.new(tipAttachment.WorldPosition)

    local attachment = Instance.new("Attachment")
    attachment.Name = "Attachment"
    attachment.Parent = anchor

    anchor.Parent = workspace
    self.TipAnchor = anchor
    self.Maid.TipAnchor = anchor
    return anchor
end

function FishingRod.UpdateTipAnchor(self: Class)
    local tipAttachment = self:GetTipAttachment()
    if not self.TipAnchor or not tipAttachment then
        return
    end
    self.TipAnchor.CFrame = CFrame.new(tipAttachment.WorldPosition)
end

function FishingRod.DestroyTipAnchor(self: Class)
    self.Maid.TipAnchor = nil
    self.TipAnchor = nil
end

function FishingRod.PlayStageAnimation(
    self: Class,
    stage: string,
    priority: Enum.AnimationPriority?,
    loop: boolean?
): AnimationTrack?
    local animation = ItemUtils:GetAssetAnimation(self.RodModel, stage)
    if not animation then
        return
    end

    local shouldLoop = if loop ~= nil then loop else self:IsLoopedStage(stage)
    return Utils:PlayAnimation(self.Character, animation, priority or Enum.AnimationPriority.Action, shouldLoop)
end

function FishingRod.OnStageChanged(self: Class, stage: string?, previousStage: string?, castPosition: Vector3?)
    if self.CurrentTrack and self.CurrentTrack.Looped then
        self.CurrentTrack:Stop()
    end

    if not stage or stage == "Idle" then
        self:DestroyBait()
        return
    end

    if stage == "Success" then
        -- Utils.Effects:PlaySoundEffect("FishingRodSuccess")
    end

    if stage == "Waiting" and castPosition then
        local throwTrack = self:PlayStageAnimation("Throw", Enum.AnimationPriority.Action4)
        if throwTrack then
            self.CurrentTrack = throwTrack
            Utils:PlaySoundAt(castPosition, SoundService.SFX.Items.BaseFishingRod.FishingRodUse)
            self.Maid:GiveTask(task.delay(0.5, function()
                if self.CurrentTrack == throwTrack then
                    self:ThrowBaitTo(castPosition)
                    self.CurrentTrack = self:PlayStageAnimation("Waiting")
                end
            end))
        else
            self.CurrentTrack = self:PlayStageAnimation("Waiting")
        end
        return
    end

    if stage ~= "Reeling" and self.Bait then
        self:ReelBaitIn()
    end

    local priority = (stage == "Success" or stage == "Fail") and Enum.AnimationPriority.Action4
        or Enum.AnimationPriority.Action
    local track = self:PlayStageAnimation(stage, priority)
    self.CurrentTrack = track

    if track and not self:IsLoopedStage(stage) then
        track.Stopped:Once(function()
            if self.CurrentTrack == track then
                self:OnStageChanged("Idle", stage)
            end
        end)
    end
end

function FishingRod.Destroy(self: Class)
    if self.CurrentTrack then
        self.CurrentTrack:Stop()
    end
    self:DestroyBait()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self, nil)
end

return FishingRod
