local ReplicatedStorage = game:GetService("ReplicatedStorage")
-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera
-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- // Tuning ------------------------------------------------------------------
local ZIGZAG_OFFSET = 7 -- how far sideways each zigzag hop swings

local HOP_TIMES = { 1.55, 2.00, 2.30 } -- absolute time (s) each teleport fires
local HOP_ALPHAS = { 0.30, 0.60, 0.80 } -- how far along the line each one lands
local HOP_SIDES = { 1, -1, 0 } -- right, left, then dead centre (lined up)

local LUNGE_TIME = 2.85 -- absolute time the last lunge fires
local RESET_DELAY = 1.80 -- wait after the lunge before snapping back
-- ---------------------------------------------------------------------------

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid
    local RT = unit.HumanoidRootPart
    local SavedDirection = RT.CFrame.LookVector

    local startpos = RT.CFrame

    -- Flattened basis, so every hop stays level with the start height
    local flatLook = Vector3.new(SavedDirection.X, 0, SavedDirection.Z)
    flatLook = if flatLook.Magnitude > 0.001 then flatLook.Unit else startpos.LookVector
    local flatRight = flatLook:Cross(Vector3.new(0, 1, 0)).Unit

    local unitStats = params.UnitStats or {}
    local range = unitStats.Range or 25
    local origin = startpos.Position
    local endPosition = origin + flatLook * range

    -- alpha = distance along the start -> end line, side = -1 left / 0 centre / 1 right
    local function Waypoint(alpha: number, side: number): Vector3
        return origin + flatLook * (range * alpha) + flatRight * (ZIGZAG_OFFSET * side)
    end

    -- Absolute-time scheduler so the numbers above read as timestamps, not deltas
    local elapsed = 0
    local function WaitUntil(stamp: number)
        local delta = stamp - elapsed
        if delta > 0 then
            task.wait(delta)
        end
        elapsed = stamp
    end

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local function FacingCFrame(from: Vector3, toward: Vector3): CFrame
        if (toward - from).Magnitude < 0.001 then
            return CFrame.lookAt(from, from + flatLook)
        end
        return CFrame.lookAt(from, toward)
    end

    -- Spawns the Dash trail where he leaves from, aimed at where he lands, then drops him
    -- at the destination facing `lookAt`.
    local function DashTo(destination: Vector3, lookAt: Vector3)
        local departure = RT.CFrame.Position
        local Dash = VFXCreationForBasicStuff(Meshes.Dash, FacingCFrame(departure, destination))
        timeManager:GetParticles():AbsoluteEmit(Dash)
        RT.CFrame = FacingCFrame(destination, lookAt)
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(sound)
    end

    -- Three teleports: right, left, then squared up on the centre line
    for i = 1, #HOP_TIMES do
        WaitUntil(HOP_TIMES[i])

        local destination = Waypoint(HOP_ALPHAS[i], HOP_SIDES[i])
        local lookAt
        if i < #HOP_TIMES then
            lookAt = Waypoint(HOP_ALPHAS[i + 1], HOP_SIDES[i + 1]) -- face the next hop
        else
            lookAt = endPosition -- last hop: aimed straight down the line for the lunge
        end

        DashTo(destination, lookAt)
    end

    -- Last lunge: straight line from the third hop into the end position
    WaitUntil(LUNGE_TIME)
    local LastLunge = VFXCreationForBasicStuff(Meshes.LastLunge, FacingCFrame(RT.CFrame.Position, endPosition))
    timeManager:GetParticles():AbsoluteEmit(LastLunge)
    RT.CFrame = FacingCFrame(endPosition, endPosition + flatLook)

    task.wait(RESET_DELAY)
    RT.CFrame = startpos
end

return Skill
