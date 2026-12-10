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

local function rand(min, max)
    return math.random() * (max - min) + min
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
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)
    timeManager:AdjustAnimationTrack(animationTrack, 1.2)

    task.wait(0.8)
    local Lightning = Meshes.atk4.Lightning:Clone()
    Lightning.Root.CFrame = TargetRootPartCFrame * CFrame.new(0, 7, 0)
    Lightning.Parent = EffectsFolder
    timeManager:Emit(Lightning)
    TweenService:Create(Lightning.Root.PointLight, TweenInfo.new(0.35), { Range = 16 }):Play()
    VFXMaid:AddVFX(Lightning)
    timeManager:AdjustAnimationTrack(animationTrack, 2)

    local thread = task.spawn(function()
        for i = 1, 20 do
            local particlesFolder = Meshes.atk4:FindFirstChild("particles")
            if not particlesFolder then
                return
            end

            local list = particlesFolder:GetChildren()
            if #list == 0 then
                return
            end
            local kiblastOriginal = list[math.random(1, #list)]
            local kiblast = kiblastOriginal:Clone()

            kiblast.CFrame = TargetRootPartCFrame
                * CFrame.new(math.random(-45, 45), math.random(-15.5, 45.5), math.random(-45, 45))

            kiblast.Parent = EffectsFolder
            VFXMaid:AddVFX(kiblast)

            local rocketpos = kiblast.Position
            local enemypos = TargetRootPartCFrame.Position + Vector3.new(0, 7, 0)

            local magnitude = (rocketpos - enemypos).magnitude
            local duration = 0.5
            local elapsed = 0

            local LookAt = CFrame.new(rocketpos, enemypos)
            local Time = math.random(-122, 122) / 100
            local Time2 = math.random(-122, 122) / 200

            local nested = task.spawn(function()
                while elapsed < duration do
                    local step = elapsed / duration

                    kiblast.CFrame = LookAt
                        * CFrame.new(
                            math.sin(math.rad(-180 * step)) * (15 * Time),
                            math.sin(math.rad(180 * step)) * (5 * Time2),
                            -magnitude * step
                        )
                    elapsed += game:GetService("RunService").Heartbeat:Wait() * timeManager.Speed
                end

                timeManager:ToggleParticles(kiblast, false)
            end)
            VFXMaid:AddVFX(nested)

            task.wait(0.1)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(2)
    timeManager:AdjustAnimationTrack(animationTrack, 1)
    local thread = task.spawn(function()
        for i = 1, 2 do
            local particlesFolder = Meshes.atk4:FindFirstChild("mesh")
            if not particlesFolder then
                return
            end

            local list = particlesFolder:GetChildren()
            if #list == 0 then
                return
            end

            local kiblastOriginal = list[math.random(1, #list)]
            local ball = kiblastOriginal:Clone()

            ball.CFrame = Lightning.Root.CFrame
                * CFrame.new(rand(-0.2, 0.2), rand(0.2, 0.2), rand(-0.2, 0.2))
                * CFrame.Angles(math.rad(rand(0, 360)), math.rad(rand(0, 360)), math.rad(rand(0, 360)))
            ball.Parent = EffectsFolder

            ball.Size = Vector3.new()
            ball.Transparency = 0.5
            local shrink = TweenService:Create(
                ball,
                TweenInfo.new(rand(0.25, 0.3), Enum.EasingStyle.Linear, Enum.EasingDirection.In),
                {
                    Size = Vector3.new(rand(77, 78), rand(77, 78), rand(77, 78)),
                    Transparency = 1
                }
            )

            shrink:Play()
            VFXMaid:AddVFX(ball)

            task.wait(0.05)
            ball.Material = Enum.Material.SmoothPlastic
            TweenService:Create(ball.Highlight, TweenInfo.new(0.23), { FillTransparency = 1, OutlineTransparency = 1 })
                :Play()
            TweenService:Create(ball, TweenInfo.new(0.23), { Transparency = 1 }):Play()
        end
    end)
    VFXMaid:AddVFX(thread)

    TweenService:Create(Lightning.Root.PointLight, TweenInfo.new(0.35), { Range = 24 }):Play()

    task.wait(0.35)
    TweenService:Create(Lightning.Root.PointLight, TweenInfo.new(0.35), { Range = 0 }):Play()
end

return Skill
