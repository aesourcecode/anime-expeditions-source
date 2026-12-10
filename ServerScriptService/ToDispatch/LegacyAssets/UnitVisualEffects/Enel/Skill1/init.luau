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

    local FLIP = CFrame.Angles(0, math.pi, 0) -- anims were made backwards argh!

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)

        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        for _, v in Part:GetDescendants() do
            if v:IsA("BasePart") then
                v.Anchored = true
            end
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local aimAt = Vector3.new(TargetPosition.X, RT.Position.Y, TargetPosition.Z)
    local birdCF = CFrame.lookAt(RT.Position, aimAt) * FLIP
    local BirdModel = VFXCreationForBasicStuff(Meshes.BIRD, birdCF)
    local Bird = BirdModel.bird
    local birdAnim = timeManager:PlayAnimation(Bird, Animations.Skill1Bird, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(birdAnim)

    task.wait(0.25)
    Bird.PrimaryPart.Transparency = 0

    local BirdSpawn = VFXCreationForBasicStuff(Meshes.BirdSpawn, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(BirdSpawn)
    task.wait(0.5)

    task.wait(1.55)
    Bird.PrimaryPart.Transparency = 1
    local ImpactV2 = VFXCreationForBasicStuff(Meshes.ImpactV2, TargetRootPartCFrame + Vector3.new(0, -0.5, 0))
    timeManager:GetParticles():AbsoluteEmit(ImpactV2)
end

return Skill
