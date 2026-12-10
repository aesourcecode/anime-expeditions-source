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
    local Sword = unit:FindFirstChild("Sword")
    if Sword then
        local animationTrack2 =
            timeManager:PlayAnimation(Sword, Animations.Skill1Swrd, Enum.AnimationPriority.Action3, false)
        VFXMaid:GiveTasks(animationTrack, animationTrack2)
    end

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local sound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(sound)
    end

    local function swapSword(value: boolean)
        local sword = unit:FindFirstChild("Sword")
        local basePart = sword and sword:FindFirstChildWhichIsA("BasePart")

        local fakeSword: Model = unit:FindFirstChild("FakeSword")
        local basePartFake = fakeSword and fakeSword.PrimaryPart

        if basePart and basePartFake then
            basePart.Transparency = value and 0 or 1
            basePartFake.Transparency = value and 1 or 0
        end
    end
    swapSword(true)

    VFXMaid:Add(function()
        swapSword(false)
    end)

    task.wait(0.65)
    local Ready = VFXCreationForBasicStuff(Meshes.Ready, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Ready)

    task.wait(1.05)
    local bfr = VFXCreationForBasicStuff(Meshes.bfr, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(bfr)

    task.wait(0.4)
    local Impact = VFXCreationForBasicStuff(Meshes.Impact, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Impact)

    task.wait(1)
    swapSword(false)
end

return Skill
