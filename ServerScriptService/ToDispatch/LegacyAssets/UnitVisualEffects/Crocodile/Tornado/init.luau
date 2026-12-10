-- Crocodile tornado passive

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
local BeamPulse = require(Modules.BeamPulse)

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
    local rt = unit:FindFirstChild("HumanoidRootPart")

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

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(rt, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local tornadoMeshes = VFXCreationForBasicStuff(Meshes.meshes, rt.CFrame * CFrame.new(0, -1.5, 0))
    local tornadoVFX = VFXCreationForBasicStuff(Meshes.Effects, rt.CFrame * CFrame.new(0, -1.5, 0))

    local scale = 0.1
    local duration = 3
    local spinDuration = 5
    local elapsed = 0
    local partBeam = tornadoVFX:FindFirstChild("Beams")

    local connection
    connection = RunService.Heartbeat:Connect(function(dt)
        local step = dt * timeManager.Speed
        elapsed += step

        local scale = 0.1 + ((2.25 - 0.1) * math.clamp(elapsed / duration, 0, 1))
        tornadoVFX:ScaleTo(scale)

        if partBeam and elapsed < spinDuration then
            partBeam:PivotTo(partBeam:GetPivot() * CFrame.Angles(0, step * math.rad(750), 0))
        end

        if elapsed >= math.max(duration, spinDuration) then
            connection:Disconnect()
        end
    end)
    VFXMaid:Add(connection)

    timeManager:GetParticles():AbsoluteEmit(tornadoMeshes)
    timeManager:GetParticles():AbsoluteEmit(tornadoVFX)
    VFXMaid:Add(BeamPulse.Play(params, tornadoVFX, 2.2, 1.5))
    tornadoVFX:ScaleTo(0.1)
end

return Skill
