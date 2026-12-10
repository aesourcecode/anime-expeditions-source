-- Shared by mounts created with Mount Setup. Existing mount controllers are unchanged.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local UnitCosmeticMounts = require(ReplicatedStorage.Shared.UnitCosmeticMounts)
local PlayerMovementSpeeds = require(ReplicatedStorage.Shared.PlayerMovementSpeeds)
local MountController = require(script.Parent.MountController)

local AnimatedMount = {}
AnimatedMount.__index = AnimatedMount
setmetatable(AnimatedMount, MountController)

function AnimatedMount.new(mountName: string, mountId: string, mountData: {}, params: {})
    local self = setmetatable(MountController.new(mountName, mountId, mountData, params), AnimatedMount)
    self.Tracks = {}
    self.State = nil
    self.Sprinting = false
    self.Active = true
    return self
end

function AnimatedMount.GetMovementSpeeds(self)
    local definition = UnitCosmeticMounts.Get(self.Parameters.CosmeticUnit)
    if definition then
        if definition.Movement == "Player" then
            return PlayerMovementSpeeds.Walk, PlayerMovementSpeeds.Sprint
        end
        return definition.WalkSpeed, definition.SprintSpeed
    end
    return self.MountInfo.MountSpeed, self.MountInfo.SprintSpeed
end

-- Picks the animation state and whether the rider is sprinting. Mounts that move without
-- walking (e.g. flight) override this.
function AnimatedMount.GetMovementState(self, humanoid: Humanoid): (string, boolean)
    local _, sprintSpeed = self:GetMovementSpeeds()
    local moving = humanoid.MoveDirection.Magnitude > 0.01
    local sprinting = moving and self.Sprinting and sprintSpeed ~= nil
    return if not moving then "Idle" elseif sprinting then "Run" else "Walk", sprinting
end

function AnimatedMount.GetWalkSpeed(self, sprinting: boolean): number
    local walkSpeed, sprintSpeed = self:GetMovementSpeeds()
    return if sprinting then sprintSpeed else walkSpeed
end

function AnimatedMount.UpdateMovement(self)
    local humanoid = self.Humanoid
    if not self.Active or not humanoid or not humanoid.Parent then
        return
    end

    local state, sprinting = self:GetMovementState(humanoid)
    if not self.Tracks[state] then
        state = "Idle"
    end

    humanoid.WalkSpeed = self:GetWalkSpeed(sprinting)
    if state == self.State then
        return
    end

    -- The first pose snaps in so the rider never visibly rises from standing into the
    -- seat.
    local fadeTime = if self.State == nil then 0 else self.MountInfo.AnimationFadeTime or 0.15
    local previous = self.Tracks[self.State]
    local nextTracks = self.Tracks[state]
    self.State = state
    if previous then
        for _, track in previous do
            track:Stop(fadeTime)
        end
    end
    for _, track in nextTracks do
        track:Play(fadeTime)
        track.TimePosition = 0
    end
end

function AnimatedMount.ApplyLocalEffects(self)
    local equipMaid = self.EquipMaid
    local player = self.Player
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not character or not humanoid then
        return
    end

    local model = character:FindFirstChild("Mount_" .. self.MountId)
        or character:WaitForChild("Mount_" .. self.MountId, 3)
    if not self.Active or not model or character ~= player.Character then
        return
    end
    local animations = model:FindFirstChild("Animations")
    if not animations then
        return
    end

    local success, failure = pcall(function()
        for _, state in { "Idle", "Walk", "Run" } do
            local mountAnimation = animations:FindFirstChild(state)
            local riderAnimation = animations:FindFirstChild("Player" .. state)
            if not mountAnimation or not riderAnimation then
                continue
            end
            if mountAnimation.AnimationId == "" or riderAnimation.AnimationId == "" then
                continue
            end

            local pair = {}
            for _, entry in { { model, mountAnimation }, { character, riderAnimation } } do
                -- Load once per ride; state changes reuse tracks without yielding for
                -- asset loading.
                local track =
                    self.TimeManager:PlayAnimation(entry[1], entry[2], Enum.AnimationPriority.Action4, true, true, true)
                assert(track, "Mount Setup could not load " .. entry[2].Name)
                if not self.Active or character ~= player.Character then
                    track:Stop(0)
                    track:Destroy()
                    return
                end
                if self.Parameters.CosmeticUnitId then
                    track:SetAttribute("CosmeticMountAnimation", true)
                end
                equipMaid:GiveTask(function()
                    track:Stop(0)
                    track:Destroy()
                end)
                table.insert(pair, track)
            end
            self.Tracks[state] = pair
        end
        assert(self.Tracks.Idle, "Mount Setup needs Idle and PlayerIdle animations.")
    end)
    if not success or not self.Active or character ~= player.Character then
        equipMaid:DoCleaning()
        if self.Active then
            self.Tracks = {}
            self.State = nil
        end
        if not success then
            warn(failure)
        end
        return
    end
    self.Humanoid = humanoid
    local walkSpeed, sprintSpeed = self:GetMovementSpeeds()
    local oldSpeed, oldHeight = humanoid.WalkSpeed, humanoid.HipHeight
    local oldMountSpeed = player:GetAttribute("MountSpeed")
    humanoid.HipHeight = oldHeight + (self.MountInfo.RideHeight or 0)
    player:SetAttribute("MountSpeed", walkSpeed)
    self.EquipMaid:GiveTask(function()
        if humanoid.Parent then
            humanoid.WalkSpeed = if self.Parameters.CosmeticUnitId
                then (if Nodes.SPRINT_STATE:Get() then PlayerMovementSpeeds.Sprint else PlayerMovementSpeeds.Walk)
                else oldSpeed
            humanoid.HipHeight = oldHeight
        end
        player:SetAttribute("MountSpeed", oldMountSpeed)
    end)

    if sprintSpeed then
        self.Sprinting = Nodes.SPRINT_STATE:Get() == true or Nodes.GET_SETTING_VALUE:InvokeSelf("AutoSprint") == true
        self.EquipMaid:GiveTask(Nodes.SPRINT_STATE:Connect(function(sprinting)
            self.Sprinting = sprinting == true
            self:UpdateMovement()
        end))
    end
    self.EquipMaid:GiveTask(humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
        self:UpdateMovement()
    end))
    self:UpdateMovement()
end

function AnimatedMount.OnMountStop(self)
    self.Active = false
    self.EquipMaid:DoCleaning()
    self.Tracks = {}
    self.State = nil
    self.Humanoid = nil
end

return AnimatedMount
