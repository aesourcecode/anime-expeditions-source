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

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local LeftArm = unit:FindFirstChild("Left Arm") or UnitRootPart

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(
        unit,
        Animations:FindFirstChildOfClass("Animation"),
        Enum.AnimationPriority.Action3,
        false
    )
    VFXMaid:GiveTasks(animationTrack)

    local Model = Meshes.atk1:FindFirstChild("Model"):Clone()
    Model.Parent = EffectsFolder
    Model.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    VFXMaid:AddVFX(Model, 5)
    timeManager:Emit(Model)

    task.wait(0.5)
    local number33 = Meshes.atk1:FindFirstChild("number3"):Clone()
    number33.CFrame = LeftArm.CFrame
    number33.Parent = EffectsFolder
    VFXMaid:AddVFX(number33, 5)
    number33.Anchored = false
    number33.Massless = true

    timeManager:ToggleParticles(number33, true)
    local weld = Instance.new("Weld")
    weld.Part0 = LeftArm
    weld.Part1 = number33
    weld.Parent = unit

    VFXMaid:AddVFX(weld, 4)
    timeManager:Emit(number33.vcacac)

    task.wait(0.75)
    local atk = Meshes.atk1:FindFirstChild("atk"):Clone()
    atk.Parent = EffectsFolder
    atk.part.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, 0)
    VFXMaid:AddVFX(atk, 5)
    timeManager:Emit(atk)

    weld:Destroy()

    task.wait(0.01)
    number33.Anchored = true
    TweenService:Create(number33, TweenInfo.new(0.2), { CFrame = TargetRootPartCFrame * CFrame.new(0, -0, 0) }):Play()

    task.wait(0.2)
    timeManager:ToggleParticles(number33, false)
    local aa = Meshes.atk1:FindFirstChild("aa"):Clone()
    aa.CFrame = number33.CFrame
    aa.Parent = EffectsFolder
    timeManager:Emit(aa)
    VFXMaid:AddVFX(aa, 5)
end

return Skill
