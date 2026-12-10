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
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- Start
    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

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

    local Model = Meshes.atk2.Model:Clone()
    Model.rootpart.CFrame = UnitRootPartCFrame
    Model.Parent = EffectsFolder
    VFXMaid:AddVFX(Model, 4)

    task.wait(0.4)
    timeManager:Emit(Model)

    timeManager:ToggleParticles(fakeUnit.partleft, true)
    timeManager:ToggleParticles(fakeUnit.partright, true)

    fakeUnit.partleft.Beam.CurveSize0 = -12
    fakeUnit.partright.Beam.CurveSize0 = 12
    TweenService:Create(UnitRootPart, TweenInfo.new(0.25), { CFrame = UnitRootPartCFrame * CFrame.new(0, 6, 0) }):Play()

    task.wait(0.25)
    local partendleft = Meshes.atk2.partendleft:Clone()
    partendleft.CFrame = fakeUnit.partleft.CFrame
    partendleft.Parent = fakeUnit
    VFXMaid:AddVFX(partendleft, 4)

    local partendright = Meshes.atk2.partendright:Clone()
    partendright.CFrame = fakeUnit.partright.CFrame
    partendright.Parent = fakeUnit
    VFXMaid:AddVFX(partendright, 4)

    task.wait(0.001)
    fakeUnit.partleft.Beam.Attachment1 = partendleft:WaitForChild("Attachment")
    fakeUnit.partright.Beam.Attachment1 = partendright:WaitForChild("Attachment")

    local part = Meshes.atk2.part:Clone()
    part.CFrame = UnitRootPartCFrame
    part.Parent = EffectsFolder
    VFXMaid:AddVFX(part, 4)

    part.CFrame = CFrame.new(part.Position, TargetRootPartCFrame.Position)

    task.wait(0.001)
    timeManager:ToggleParticles(partendleft, true)
    timeManager:ToggleParticles(partendright, true)

    TweenService:Create(partendleft, TweenInfo.new(0.2), { CFrame = UnitRootPartCFrame * CFrame.new(0, -2, -Range) })
        :Play()
    TweenService:Create(partendright, TweenInfo.new(0.2), { CFrame = UnitRootPartCFrame * CFrame.new(0, -2, -Range) })
        :Play()
    TweenService:Create(fakeUnit.partleft.Beam, TweenInfo.new(0.35), { CurveSize0 = 0 }):Play()
    TweenService:Create(fakeUnit.partright.Beam, TweenInfo.new(0.35), { CurveSize0 = 0 }):Play()

    task.wait(0.25)
    local Model1 = Meshes.atk2.Model1:Clone()
    Model1.root.CFrame = UnitRootPartCFrame
    Model1.Parent = EffectsFolder
    VFXMaid:AddVFX(Model1, 4)
    timeManager:ToggleParticles(Model1, true)

    local ta = Meshes.atk2.ta:Clone()
    ta.root.CFrame = UnitRootPartCFrame * CFrame.new(0, -1.3, 0)
    ta.Parent = EffectsFolder
    VFXMaid:AddVFX(ta, 4)
    timeManager:ToggleParticles(ta, true)

    part.CFrame = CFrame.new(part.Position, TargetRootPartCFrame.Position)

    TweenService:Create(Model1.root, TweenInfo.new(0.65), { CFrame = UnitRootPartCFrame * CFrame.new(0, -0, -Range) })
        :Play()
    TweenService:Create(ta.root, TweenInfo.new(0.65), { CFrame = UnitRootPartCFrame * CFrame.new(0, -1.3, -Range) })
        :Play()

    TweenService:Create(UnitRootPart, TweenInfo.new(0.65), { CFrame = UnitRootPartCFrame * CFrame.new(0, -0, -Range) })
        :Play()
    timeManager:Emit(part)

    local thread = task.spawn(function()
        for i = 1, 12 do
            local bleed = Meshes.atk2:FindFirstChild("bleed"):Clone()
            bleed.CFrame = UnitRootPartCFrame * CFrame.new(math.random(-0, 0), math.random(0, 0), math.random(-0, 0))
            bleed.Parent = EffectsFolder
            VFXMaid:AddVFX(bleed, 3)

            local rocketpos = bleed.Position
            local enemypos = ta.root.Position
                + Vector3.new(math.random(-4.5, 4.3), math.random(-0, -0), math.random(-4, 4))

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
            task.wait(0.05)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.65)
    timeManager:Emit(Model1.CleaveBarrage1)
    timeManager:ToggleParticles(ta, false)
    timeManager:ToggleParticles(Model1, false)
    timeManager:ToggleParticles(partendleft, false)
    timeManager:ToggleParticles(partendright, false)

    task.wait(0.001)
    timeManager:ToggleParticles(fakeUnit.partleft, false)
    timeManager:ToggleParticles(fakeUnit.partright, false)
    partendleft:Destroy()
    partendright:Destroy()

    task.wait(0.1)

    animationTrack:Stop()
    params.Unit = unit
    params.FakeUnit = fakeUnit
    ExecutBackvfx(params)
end

return Skill
