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

local function ExecutBackvfx(params: {})
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local unit = params.Unit
    local fakeUnit = params.FakeUnit

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid

    local animationTrack = timeManager:PlayAnimation(unit, Animations.back, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    fakeUnit.partleft.Beam.CurveSize0 = -12
    fakeUnit.partright.Beam.CurveSize0 = 12

    task.wait(0.3)
    TweenService:Create(UnitRootPart, TweenInfo.new(0.3), {
        CFrame = UnitRootPartCFrame * CFrame.new(0, 12, 0)
    }):Play()

    task.wait(0.3)

    local part = Meshes.backvfx.part:Clone()
    part.CFrame = UnitRootPartCFrame
    part.Parent = EffectsFolder
    VFXMaid:AddVFX(part, 4)

    part.CFrame = CFrame.new(part.Position, UnitRootPartCFrame.Position)
    timeManager:Emit(part)

    local partendleft = Meshes.backvfx.partendleft:Clone()
    partendleft.CFrame = fakeUnit.partleft.CFrame
    partendleft.Parent = fakeUnit
    VFXMaid:AddVFX(partendleft, 4)

    local partendright = Meshes.backvfx.partendright:Clone()
    partendright.CFrame = fakeUnit.partright.CFrame
    partendright.Parent = fakeUnit
    VFXMaid:AddVFX(partendright, 4)

    task.wait()
    fakeUnit.partleft.Beam.Attachment1 = partendleft:WaitForChild("Attachment")
    fakeUnit.partright.Beam.Attachment1 = partendright:WaitForChild("Attachment")

    timeManager:ToggleParticles(partendleft, true)
    timeManager:ToggleParticles(partendright, true)

    TweenService:Create(partendleft, TweenInfo.new(0.2), {
        CFrame = UnitRootPartCFrame * CFrame.new(0, -2, 0)
    }):Play()

    TweenService:Create(partendright, TweenInfo.new(0.2), {
        CFrame = UnitRootPartCFrame * CFrame.new(0, -2, 0)
    }):Play()

    TweenService:Create(fakeUnit.partleft.Beam, TweenInfo.new(0.35), {
        CurveSize0 = 0
    }):Play()

    TweenService:Create(fakeUnit.partright.Beam, TweenInfo.new(0.35), {
        CurveSize0 = 0
    }):Play()

    task.wait()

    timeManager:ToggleParticles(fakeUnit.partleft, true)
    timeManager:ToggleParticles(fakeUnit.partright, true)

    task.wait(0.2)

    TweenService:Create(UnitRootPart, TweenInfo.new(0.4), {
        CFrame = UnitRootPartCFrame
    }):Play()

    timeManager:ToggleParticles(fakeUnit.partleft, false)
    timeManager:ToggleParticles(fakeUnit.partright, false)

    task.wait(0.4)
    partendleft:Destroy()
    partendright:Destroy()
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame: CFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Animation, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    -- Create fake model
    local fakeUnit = Meshes.Levi:Clone()
    fakeUnit.Parent = EffectsFolder
    fakeUnit:PivotTo(UnitRootPartCFrame)
    fakeUnit:ScaleTo(unit:GetScale())

    for _, part in fakeUnit:GetChildren() do
        local mainUnitPart = unit:FindFirstChild(part.Name)
        if mainUnitPart then
            local weld = Instance.new("Weld", part)
            weld.Part0 = mainUnitPart
            weld.Part1 = part
        end
    end
    VFXMaid:AddVFX(fakeUnit)

    local Model = Meshes.atk1.Model:Clone()
    Model.rootpart.CFrame = UnitRootPartCFrame
    Model.Parent = EffectsFolder
    VFXMaid:AddVFX(Model)

    task.wait(0.4)
    timeManager:Emit(Model)

    timeManager:ToggleParticles(fakeUnit.partleft, true)
    timeManager:ToggleParticles(fakeUnit.partright, true)

    fakeUnit.partleft.Beam.CurveSize0 = -12
    fakeUnit.partright.Beam.CurveSize0 = 12
    TweenService:Create(UnitRootPart, TweenInfo.new(0.35), { CFrame = UnitRootPartCFrame * CFrame.new(0, 12, 0) })
        :Play()

    task.wait(0.2)
    local partendleft = Meshes.atk1.partendleft:Clone()
    partendleft.CFrame = fakeUnit.partleft.CFrame
    partendleft.Parent = fakeUnit
    VFXMaid:AddVFX(partendleft)

    local partendright = Meshes.atk1.partendright:Clone()
    partendright.CFrame = fakeUnit.partright.CFrame
    partendright.Parent = fakeUnit
    VFXMaid:AddVFX(partendright)

    task.wait(0.001)
    fakeUnit.partleft.Beam.Attachment1 = partendleft:WaitForChild("Attachment")
    fakeUnit.partright.Beam.Attachment1 = partendright:WaitForChild("Attachment")

    local part = Meshes.atk1.part:Clone()
    part.CFrame = TargetRootPartCFrame
    part.Parent = EffectsFolder
    VFXMaid:AddVFX(part)
    part.CFrame = CFrame.new(part.Position, TargetRootPartCFrame.Position)

    task.wait(0.001)
    timeManager:ToggleParticles(partendleft, true)
    timeManager:ToggleParticles(partendright, true)

    TweenService:Create(partendleft, TweenInfo.new(0.2), { CFrame = TargetRootPartCFrame * CFrame.new(0, -2, 0) })
        :Play()
    TweenService:Create(partendright, TweenInfo.new(0.2), { CFrame = TargetRootPartCFrame * CFrame.new(0, -2, 0) })
        :Play()
    TweenService:Create(fakeUnit.partleft.Beam, TweenInfo.new(0.35), { CurveSize0 = 0 }):Play()
    TweenService:Create(fakeUnit.partright.Beam, TweenInfo.new(0.35), { CurveSize0 = 0 }):Play()

    task.wait(0.25)
    part.CFrame = CFrame.new(part.Position, TargetRootPartCFrame.Position)
    TweenService:Create(
        UnitRootPart,
        TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0),
        {
            CFrame = CFrame.new(TargetRootPartCFrame.Position + Vector3.new(0, 1.5, 0))
                * CFrame.Angles(UnitRootPartCFrame:ToEulerAnglesXYZ())
        }
    ):Play()

    timeManager:Emit(part)

    task.wait(0.2)
    timeManager:ToggleParticles(partendleft, false)
    timeManager:ToggleParticles(partendright, false)

    local slash = Meshes.atk1.slash:Clone()
    slash.root.CFrame = CFrame.new(TargetRootPartCFrame.Position) * CFrame.Angles(UnitRootPartCFrame:ToEulerAnglesXYZ())
    slash.Parent = EffectsFolder
    VFXMaid:AddVFX(slash)
    timeManager:Emit(slash)

    local thread = task.spawn(function()
        for i = 1, 6 do
            local bleed = Meshes.atk1:FindFirstChild("bleed"):Clone()
            bleed.CFrame = (TargetRootPartCFrame * CFrame.new(0, 1.5, 0))
                * CFrame.new(math.random(-0, 0), math.random(0, 0), math.random(-0, 0))
            bleed.Parent = EffectsFolder
            VFXMaid:AddVFX(bleed)

            local rocketpos = bleed.Position
            local enemypos = UnitRootPart.Position
                + Vector3.new(math.random(-6.5, 6.3), math.random(-3, -3), math.random(-6, 6))

            local magnitude = (rocketpos - enemypos).magnitude
            local Step = 35

            local LookAt = CFrame.new(rocketpos, enemypos)

            local Time = math.random(0, 0) / 100
            local Time2 = math.random(35, 65) / 200
            local nested = task.spawn(function()
                local startTime = timeManager.Time
                while true do
                    local i = math.min(1 + (timeManager.Time - startTime) * 60, Step)
                    bleed.CFrame = LookAt
                        * CFrame.new(
                            math.sin(math.rad((i * -(180 / Step)))) * (45 * Time),
                            math.sin(math.rad((i * (180 / Step)))) * (15 * Time2),
                            -(magnitude / Step) * i
                        )
                    if i >= Step then
                        break
                    end
                    task.wait()
                end
            end)
            VFXMaid:AddVFX(nested)
            task.wait(0.01)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.001)
    timeManager:ToggleParticles(fakeUnit.partleft, false)
    timeManager:ToggleParticles(fakeUnit.partright, false)
    partendleft:Destroy()
    partendright:Destroy()

    task.wait(0.35)

    animationTrack:Stop()
    params.Unit = unit
    params.FakeUnit = fakeUnit
    ExecutBackvfx(params)
end

return Skill
