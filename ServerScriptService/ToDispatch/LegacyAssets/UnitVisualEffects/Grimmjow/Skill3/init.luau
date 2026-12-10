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

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(animationTrack, sound)

    local atunitvfx = VFXCreationForBasicStuff(Meshes.vfx, UnitRootPartCFrame)
    timeManager:Emit(atunitvfx)

    local mainvfx = VFXCreationForBasicStuff(Meshes.atk, UnitRootPartCFrame)
    timeManager:Emit(mainvfx)

    task.wait(1.15)
    local slash = VFXCreationForBasicStuff(Meshes.slash, UnitRootPartCFrame * CFrame.new(0, 5, 0))
    timeManager:Emit(slash)

    local emit1 = VFXCreationForBasicStuff(Meshes.emit1, UnitRootPartCFrame * CFrame.new(0, 5, 0))
    timeManager:Emit(emit1)

    local cortefinal = VFXCreationForBasicStuff(Meshes.cortefinal, UnitRootPartCFrame * CFrame.new(0, 5, 0))
    timeManager:Emit(cortefinal)

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20
    local endPos = UnitRootPartCFrame.Position + (UnitRootPartCFrame.LookVector * Range)

    local duration = 0.4
    local goalCFrame = CFrame.lookAt(endPos, endPos + cortefinal.root.CFrame.LookVector)
    local tween =
        TweenService:Create(cortefinal.root, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = goalCFrame })
    VFXMaid:Add(tween)

    local connection = tween.Completed:Connect(function()
        local slashClone = VFXCreationForBasicStuff(Meshes.slashs, cortefinal.root.CFrame)
        timeManager:Emit(slashClone)

        timeManager:ToggleParticles(cortefinal, false)
        timeManager:Emit(cortefinal)

        local beamTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
        for _, v in cortefinal.root:GetChildren() do
            if v:IsA("Beam") then
                TweenService:Create(v, beamTweenInfo, { Width0 = 0, Width1 = 0 }):Play()
            end
        end
    end)
    VFXMaid:Add(connection)

    tween:Play()
    task.wait(3)
end

return Skill
