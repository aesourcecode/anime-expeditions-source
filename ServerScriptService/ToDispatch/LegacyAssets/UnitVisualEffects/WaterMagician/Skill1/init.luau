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
    -- timeManager:SetSpeed(4)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(1)

    local SlashFX = VFXCreationForBasicStuff(Meshes.SlashDown, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SlashFX)

    task.wait(0.15)

    local distance = 7
    local basescale = 0.6
    for i = 1, 4, 1 do
        local SplashFX = VFXCreationForBasicStuff(
            Meshes.Move1Impacts,
            UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * distance) + Vector3.new(0, -1.2, 0)
        )
        SplashFX:ScaleTo(basescale + 0.1)
        timeManager:GetParticles():AbsoluteEmit(SplashFX)

        distance = distance * 1.5
        basescale = basescale + 0.1

        task.wait(0.22)
    end
end

return Skill
