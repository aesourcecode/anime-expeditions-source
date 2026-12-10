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
        for _, v in Part:GetDescendants() do
            if v:IsA("BasePart") then
                v.Anchored = true
            end
        end
        timeManager:TrackParticles(Part)
        VFXMaid:Add(Part)
        return Part
    end

    local function VFXFolderClone(Folder, Parent, Offset)
        local clones = {}
        for _, child in Folder:GetChildren() do
            local clone = child:Clone()

            if clone:IsA("Attachment") then
                clone.Parent = Parent
                if Offset then
                    clone.CFrame = clone.CFrame * Offset
                end
            else
                clone.Parent = Parent
                if clone:IsA("PVInstance") then
                    clone:PivotTo(Parent:GetPivot() * (Offset or CFrame.identity))
                end
            end

            timeManager:TrackParticles(clone)
            timeManager:GetParticles():AbsoluteEmit(clone)
            VFXMaid:Add(clone)
            table.insert(clones, clone)
        end
        return clones
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(0.7)

    task.wait(0.3)
    local Slash = VFXCreationForBasicStuff(Meshes.Slash, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Slash)

    task.wait(0.15)
    local EnableAtMoto = VFXCreationForBasicStuff(Meshes.EnableAtMoto, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(EnableAtMoto)

    task.wait(0.2)
    local Pillar = VFXCreationForBasicStuff(Meshes.Pillar, TargetRootPartCFrame)
    timeManager:GetParticles():AbsoluteEmit(Pillar)
    task.wait(2)
end

return Skill
