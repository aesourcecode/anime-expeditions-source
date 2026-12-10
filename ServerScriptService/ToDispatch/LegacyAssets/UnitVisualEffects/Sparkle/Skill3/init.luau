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

    local function TweenModelForward(model, targetPos, stopShort, tweenInfo)
        local start = model:IsA("BasePart") and model.CFrame or model:GetPivot()
        local offset = (targetPos - start.Position) * Vector3.new(1, 0, 1)
        local distance = offset.Magnitude - stopShort
        if distance <= 0 then
            return
        end

        local goal = start + offset.Unit * distance

        if model:IsA("BasePart") then
            local partTween = TweenService:Create(model, tweenInfo, { CFrame = goal })
            VFXMaid:Add(partTween)
            partTween:Play()
            return
        end

        local driver = Instance.new("CFrameValue")
        driver.Value = start
        local driverConnection = driver.Changed:Connect(function(cf)
            model:PivotTo(cf)
        end)
        VFXMaid:Add(driver)
        VFXMaid:GiveTasks(driverConnection)
        local driverTween = TweenService:Create(driver, tweenInfo, { Value = goal })
        VFXMaid:Add(driverTween)
        driverTween:Play()
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    local Fish = VFXCreationForBasicStuff(Meshes.Fish, RT:GetPivot())
    local animationTracFFFk =
        timeManager:PlayAnimation(Fish.Fish, Animations.Skill1Fish, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack, animationTracFFFk)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(RT, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    task.wait(0.05)
    local Skip = VFXCreationForBasicStuff(Meshes.Skip, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Skip)
    task.wait(0.4)
    local Yeah = VFXCreationForBasicStuff(Meshes.Yeah, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Yeah)
    task.wait(0.4)
    local Surf = VFXCreationForBasicStuff(Meshes.Surf, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Surf)

    local rideInfo = TweenInfo.new(1.65, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
    RT.Anchored = true
    VFXMaid:GiveTasks(function()
        RT.Anchored = false
    end)
    TweenModelForward(RT, TargetPosition, 6, rideInfo)
    TweenModelForward(Fish, TargetPosition, 6, rideInfo)
    TweenModelForward(Surf, TargetPosition, 6, rideInfo)

    task.wait(1.05)
    local Pulse = VFXCreationForBasicStuff(Meshes.Pulse, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Pulse)
    task.wait(0.6)
    local FinalImpact = VFXCreationForBasicStuff(Meshes.FinalImpact, RT:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(FinalImpact)
    task.wait(0.5)
    Fish.Fish.PrimaryPart.Transparency = 1

    RT.Anchored = true
    RT.CFrame = startpos
end
return Skill
