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
    local TweenService = timeManager.TweenService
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
        for _, v in Part:GetDescendants() do
            if v:IsA("BasePart") then
                v.Anchored = true
            end
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(1.7)

    local Cube = VFXCreationForBasicStuff(Meshes.Cube, RT.CFrame + (RT.CFrame.LookVector * 6) + Vector3.new(0, 0.5, 0))
    local cubei = Cube.SnowCube
    local cubeb = Cube.IceCube
    local Spawnn = VFXCreationForBasicStuff(Meshes.Spawn, Cube:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Spawnn)
    task.wait(1.5)
    local Kick = VFXCreationForBasicStuff(Meshes.Kick, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Kick)
    local cubeiTween =
        TweenService:Create(cubei, TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0), {
            Position = TargetRootPartCFrame.Position + Vector3.new(0, 0.5, 0)
        })
    local cubebTween =
        TweenService:Create(cubeb, TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0), {
            Position = TargetRootPartCFrame.Position + Vector3.new(0, 0.5, 0)
        })
    VFXMaid:Add(cubeiTween)
    VFXMaid:Add(cubebTween)
    cubeiTween:Play()
    cubebTween:Play()

    task.wait(0.15)
    cubei.Transparency = 1
    cubeb.Transparency = 1
    local immmm = VFXCreationForBasicStuff(Meshes.Imapct, Cube:GetPivot() + Vector3.new(0, -1.5, 0))
    timeManager:GetParticles():AbsoluteEmit(immmm)
end

return Skill
