local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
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

    local RT = unit.HumanoidRootPart
    local SavedDirection = RT.CFrame.LookVector

    local startpos = RT.CFrame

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(sound)
    end

    task.wait(1.35)
    local EclipseOrb = VFXCreationForBasicStuff(Meshes.EclipseOrb, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(EclipseOrb)

    task.wait(0.35)
    for i = 1, 10, 1 do
        local Impacts = VFXCreationForBasicStuff(
            Meshes.Impacts,
            RT.CFrame + Vector3.new(math.random(-15, 15), -1.25, math.random(-15, 15))
        )
        local scale = math.random(755, 1355) / 1000
        Impacts:ScaleTo(scale)
        timeManager:GetParticles():AbsoluteEmit(Impacts)
        task.wait(0.25)
    end
end

return Skill
