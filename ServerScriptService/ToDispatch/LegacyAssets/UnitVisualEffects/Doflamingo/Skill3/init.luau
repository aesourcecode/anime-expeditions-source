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

    local VFXMaid = params.VFXMaid
    local SavedDirection = UnitRootPartCFrame.LookVector

    -- so i annotated some of this in case it's needed, doubt it but when reading the
    -- original code i got a bit lost so just as a countermeasure

    local function VFXCreationForBasicStuff(TheFX, CFrameset)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        Part.Parent = EffectsFolder
        VFXMaid:AddVFX(Part)
        return Part
    end

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local radius = 8
    local pos1 = TargetRootPartCFrame * CFrame.new(0, 0.5, 0)

    local StartFX = VFXCreationForBasicStuff(Meshes.atk_, UnitRootPartCFrame)
    timeManager:Emit(StartFX)
    task.wait(0.4)

    local extraemit = VFXCreationForBasicStuff(Meshes.emit1, TargetRootPartCFrame + Vector3.new(0, -1, 0))
    timeManager:Emit(extraemit)

    local SlashFX = VFXCreationForBasicStuff(Meshes.slashs, TargetRootPartCFrame + Vector3.new(0, 11, 0))

    local thread = task.spawn(function() -- Trails and extra emits at the targetloc
        task.wait(1.4)
        local Trail1 = VFXCreationForBasicStuff(Meshes.Trail1, UnitRootPartCFrame + Vector3.new(0, -3, 0))
        TweenService:Create(Trail1, TweenInfo.new(0.75), {
            Position = Trail1.Position + Vector3.new(0, 25, 0),
            Orientation = Vector3.new(0, 655, 0)
        }):Play()

        task.wait(0.2)
        timeManager:Emit(SlashFX)
        timeManager:Emit(extraemit)

        task.wait(0.9)
        timeManager:Emit(extraemit)
    end)
    VFXMaid:AddVFX(thread)

    local function stringpillarspawn(location, index: number)
        local thread = task.spawn(function()
            local Pillar = Meshes.StringPillar:Clone()
            Pillar.Parent = EffectsFolder
            VFXMaid:AddVFX(Pillar)

            local _scale = math.random(90, 111) / 100
            Pillar:ScaleTo(_scale)
            Pillar:PivotTo(location)

            local random_yaw = math.rad(math.random(0, 360))
            Pillar:PivotTo(Pillar:GetPivot() * CFrame.Angles(0, random_yaw, 0))

            timeManager:Emit(Pillar.BottomOfthethingappear)

            local animationTrackForTentacle =
                timeManager:PlayAnimation(Pillar, Animations.Tentacle, Enum.AnimationPriority.Action3, false)

            timeManager:ToggleBeams(Pillar["Mesh1.0"].Bone.StartingBeams, true)

            local timemultiaa = 2.2
            timeManager:AdjustSpeed(animationTrackForTentacle, timemultiaa)
            task.wait(2.22 / timemultiaa)

            timeManager:ToggleBeams(Pillar["Mesh1.0"].Bone.StartingBeams, false)
            timeManager:ToggleBeams(Pillar["Mesh1.0"].Bone.EndingBeams, true)
            timeManager:Emit(Pillar.Rise)

            local Trail1 =
                VFXCreationForBasicStuff(Meshes.UpTrial, Pillar.BottomOfthethingappear.CFrame + Vector3.new(0, -3, 0))
            TweenService:Create(Trail1, TweenInfo.new(1.9, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                Position = Trail1.Position + Vector3.new(0, 15, 0),
                Orientation = Vector3.new(0, 155, 0)
            }):Play()

            task.wait(0.2 / timemultiaa)
            timeManager:Emit(Pillar["Mesh1.0"])
            task.wait(0.2 / timemultiaa)
            task.wait(1.7 / timemultiaa)
            timeManager:ToggleBeams(Pillar["Mesh1.0"].Bone.EndingBeams, false)
            Pillar["Mesh1.0"].Transparency = 1
            timeManager:Emit(Pillar.Dissapear)

            timeManager:ToggleParticles(Pillar, false)
            timeManager:ToggleBeams(Pillar, false)
        end)
        VFXMaid:AddVFX(thread)
    end

    local upmulti = 4.7
    local locmulti = 1.8

    local basecf = CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection)
    task.wait(0.5)

    local count = 5
    for i = 1, count do
        task.wait(0.075)

        local angle = (i - 1) * (2 * math.pi / count)
        local radius = (5 * locmulti)

        local horiz = (basecf.RightVector * math.cos(angle) + basecf.LookVector * math.sin(angle)) * radius

        local spawnY = TargetRootPartCFrame.Position.Y + upmulti
        local spawncf =
            CFrame.new(TargetRootPartCFrame.Position.X + horiz.X, spawnY, TargetRootPartCFrame.Position.Z + horiz.Z)

        stringpillarspawn(spawncf, i)
    end
end

return Skill
