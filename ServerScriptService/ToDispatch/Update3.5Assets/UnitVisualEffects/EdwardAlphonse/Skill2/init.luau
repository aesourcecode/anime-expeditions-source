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
    local Edward = unit:WaitForChild("Edward")
    local EdwardRoot = Edward:WaitForChild("HumanoidRootPart")
    local Alphonse = unit:WaitForChild("Alphonse")
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(playingSound)
    end
    local SavedDirection = EdwardRoot.CFrame.LookVector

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

    local function SetRigVisible(rig: Model, isVisible: boolean)
        for _, descendant in rig:GetDescendants() do
            if descendant:IsA("BasePart") then
                descendant.LocalTransparencyModifier = isVisible and 0 or 1
            end
        end
    end

    local function CreateRigVFX(rig: Model)
        local rigClone = rig:Clone()
        rigClone:PivotTo(rig:GetPivot())
        rigClone.Parent = EffectsFolder
        VFXMaid:Add(rigClone)

        for _, descendant in rigClone:GetDescendants() do
            if descendant:IsA("BasePart") then
                descendant.Anchored = descendant.Name == "HumanoidRootPart"
                descendant.CanCollide = false
                descendant.CanQuery = false
                descendant.CanTouch = false
            end
        end

        SetRigVisible(rig, false)
        VFXMaid:Add(function()
            SetRigVisible(rig, true)
        end)

        return rigClone, rigClone:WaitForChild("HumanoidRootPart")
    end

    local EdwardVFX, EdwardVFXRoot = CreateRigVFX(Edward)
    local AlphonseVFX = CreateRigVFX(Alphonse)

    local EdIdle = timeManager:PlayAnimation(EdwardVFX, Animations.EdIdle, Enum.AnimationPriority.Idle, true)
    local AdIdle = timeManager:PlayAnimation(AlphonseVFX, Animations.AlIdle, Enum.AnimationPriority.Idle, true)
    local EdAnim = timeManager:PlayAnimation(EdwardVFX, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    local AlAnim =
        timeManager:PlayAnimation(AlphonseVFX, Animations.Skill1Alphonse, Enum.AnimationPriority.Action3, false)

    local Cannon = VFXCreationForBasicStuff(Meshes.Cannon, EdwardVFXRoot:GetPivot() + Vector3.new(0, -20, 0))
    local CannonAnim =
        timeManager:PlayAnimation(Cannon.Cannon, Animations.Cannon, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(EdIdle, AdIdle, EdAnim, AlAnim, CannonAnim)

    task.wait(0.75)

    local SummonCan = VFXCreationForBasicStuff(Meshes.SummonCan, EdwardVFXRoot:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(SummonCan)
    Cannon:PivotTo(EdwardVFXRoot:GetPivot())
    task.wait(1.1)

    local Shootr = VFXCreationForBasicStuff(Meshes.Shootr, EdwardVFXRoot:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Shootr)

    task.wait(0.3)

    timeManager:GetParticles():AbsoluteEmit(SummonCan)
    Cannon:Destroy()
end

return Skill
