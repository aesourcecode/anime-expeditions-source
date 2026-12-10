local RunService = game:GetService("RunService")

local AnimatedMount = require(script.Parent.Parent.SetupAnimatedMount)
local DragonFlight = require(script.Parent.Parent.DragonFlight)

-- Flight tuning starts from the Shenron dragon's values; speeds come from the mount info.
local Settings = {
    Flight = {
        MovementAccelDivisor = 1.1,
        StrafeSpeedMultiplier = 0.7,
        MinHoverHeight = 20,
        MaxFlightHeight = 150,
        GroundRayDistance = 250,
        EaseZone = 3,
        CorrectionGain = 4,
        MaxCorrectionSpeedMultiplier = 1.2,
        VerticalResponse = 3 -- eases the climb to hover height after mounting
    },

    Turning = {
        AlignResponsiveness = 18,
        MaxAngularVelocityDegrees = 150,
        MaxFlightPitchDegrees = 30,
        MinTurnSpeed = 2
    },

    Lean = {
        MaxLeanDegrees = 16,
        LeanGapDegrees = 55,
        LeanResponse = 2.4,
        TorsoMomentumFactor = 0.005,
        TorsoLeanMaxDegrees = 40
    },

    Animation = {
        MovingSpeed = 6 -- flat flight speed above which the flying (Walk/Run) animation plays
    }
}

local DragonMount = {}
DragonMount.__index = DragonMount
setmetatable(DragonMount, AnimatedMount)

function DragonMount.new(mountName: string, mountId: string, mountData: {}, params: {})
    local self = setmetatable(AnimatedMount.new(mountName, mountId, mountData, params), DragonMount)
    return self
end

function DragonMount.GetFlightSpeed(self): number
    local walkSpeed, sprintSpeed = self:GetMovementSpeeds()
    return if self.Sprinting and sprintSpeed then sprintSpeed else walkSpeed
end

-- Flight velocity carries the rider, so the humanoid must not walk on top of it.
function DragonMount.GetWalkSpeed(_self, _sprinting: boolean): number
    return 0
end

-- Follow the actual flight speed rather than input, so the wing animation keeps going
-- while the dragon glides to a stop and only starts once it is really moving.
function DragonMount.GetMovementState(self, humanoid: Humanoid): (string, boolean)
    local root = humanoid.Parent and humanoid.Parent:FindFirstChild("HumanoidRootPart")
    local velocity = if root then root.AssemblyLinearVelocity else Vector3.zero
    local flatSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
    local _, sprintSpeed = self:GetMovementSpeeds()
    local sprinting = self.Sprinting and sprintSpeed ~= nil
    if flatSpeed < Settings.Animation.MovingSpeed then
        return "Idle", sprinting
    end
    return if sprinting then "Run" else "Walk", sprinting
end

function DragonMount.ApplyLocalEffects(self)
    AnimatedMount.ApplyLocalEffects(self)
    if not self.Active or not self.Humanoid then
        return
    end

    local root = self.Humanoid.Parent and self.Humanoid.Parent:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    DragonFlight.Setup(self.EquipMaid, self.Player, self.Humanoid, root, Settings, function()
        return self:GetFlightSpeed()
    end)
    self.EquipMaid:GiveTask(RunService.Heartbeat:Connect(function()
        self:UpdateMovement()
    end))
end

return DragonMount
