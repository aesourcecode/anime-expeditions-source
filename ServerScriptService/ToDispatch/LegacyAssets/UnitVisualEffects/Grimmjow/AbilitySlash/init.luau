local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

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

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:Add(Part)
        return Part
    end

    local sound = timeManager:PlaySoundAt(TargetRootPartCFrame, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local function attackslashes()
        local Slash = VFXCreationForBasicStuff(
            Meshes.GrimSlash,
            TargetRootPartCFrame + (TargetRootPartCFrame.LookVector * 1) + (TargetRootPartCFrame.RightVector * 2)
        )
        timeManager:Emit(Slash)
        timeManager:GetMeshEmitter():AbsoluteEmit(Slash.Mesh)
        timeManager:GetMeshEmitter():AbsoluteEmit(Slash.MAin.BeamSlash)

        task.wait(0.3)
        Slash:PivotTo(
            (TargetRootPartCFrame + (TargetRootPartCFrame.LookVector * 1) + (TargetRootPartCFrame.RightVector * -2))
                * CFrame.Angles(0, 0, math.rad(-35))
        )
        timeManager:Emit(Slash)
        timeManager:GetMeshEmitter():AbsoluteEmit(Slash.Mesh)
        timeManager:GetMeshEmitter():AbsoluteEmit(Slash.MAin.BeamSlash)
    end

    attackslashes()
    task.wait(0.5)
end

return Skill
