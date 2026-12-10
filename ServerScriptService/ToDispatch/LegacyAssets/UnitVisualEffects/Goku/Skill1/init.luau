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

    local UnitStats = params.UnitStats or {}
    local Range = UnitStats.Range or 20

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    local atk1 = Meshes.Attack1:FindFirstChild("attack2"):Clone()
    atk1.Parent = EffectsFolder
    atk1:PivotTo(UnitRootPartCFrame)
    timeManager:Emit(atk1)
    VFXMaid:AddVFX(atk1)

    local kamehaPart = Meshes.KamehamehaPart:Clone()
    local weld = Instance.new("Weld", kamehaPart)
    weld.Part0 = unit["Right Arm"]
    weld.Part1 = kamehaPart
    weld.C0 = CFrame.new(-0.024, -0.511, 0)
    VFXMaid:AddVFX(kamehaPart)
    timeManager:Emit(kamehaPart)

    task.wait(0.4)
    local thread = task.spawn(function()
        for i = 1, 6 do
            local ball = Meshes.Attack1.Mesh1:Clone()
            local positionOffset = CFrame.new(rand(-0.2, 0.2), rand(-0.2, 0.2), rand(-0.2, 0.2))
            local orientationOffset =
                CFrame.Angles(math.rad(rand(0, 360)), math.rad(rand(0, 360)), math.rad(rand(0, 360)))
            ball.CFrame = UnitRootPartCFrame * positionOffset * orientationOffset
            ball.Parent = EffectsFolder

            ball.Size = Vector3.new(rand(5, 17), rand(5, 17), rand(5, 17))
            ball.Transparency = 0.5
            local shrink = TweenService:Create(
                ball,
                TweenInfo.new(rand(0.2, 0.3), Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                {
                    Size = Vector3.new(0, 0, 0),
                    Transparency = 1
                }
            )

            shrink:Play()
            VFXMaid:AddVFX(shrink)
            VFXMaid:AddVFX(ball)
            task.wait(0.1)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.6)
    local tween = TweenService:Create(atk1.Core2.PointLight, TweenInfo.new(0.05), { Range = 16 })
    tween:Play()
    VFXMaid:AddVFX(tween)
    timeManager:ToggleBeams(atk1.Core2, true)

    local thread = task.spawn(function()
        local trail1 = Meshes.Attack1.Trail12:Clone()
        trail1.Parent = EffectsFolder

        local startPos = UnitRootPartCFrame.Position + UnitRootPartCFrame.LookVector * 1
        local targetPos = UnitRootPartCFrame.Position + UnitRootPartCFrame.LookVector * Range
        trail1.CFrame = CFrame.new(startPos, targetPos)

        local tween_time = 0.5
        local moveTween = TweenService:Create(trail1, TweenInfo.new(tween_time), { Position = targetPos })
        moveTween:Play()
        VFXMaid:AddVFX(moveTween)

        local startTime = timeManager.Time
        local connection
        connection = game:GetService("RunService").Heartbeat:Connect(function()
            if not trail1.Parent then
                connection:Disconnect()
                return
            end

            local elapsed = timeManager.Time - startTime
            local rotation = math.rad(elapsed * 1250)
            trail1.CFrame = CFrame.new(trail1.Position, targetPos) * CFrame.Angles(0, 0, rotation)
        end)

        VFXMaid:AddVFX(thread)
        VFXMaid:AddVFX(trail1)

        task.wait(tween_time)
        connection:Disconnect()
        timeManager:Toggle(trail1, false)
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.001)
    local tween = TweenService:Create(atk1.Core2, TweenInfo.new(0.25), {
        CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -(Range + 1))
    })
    tween:Play()
    VFXMaid:AddVFX(tween)

    task.wait(0.5)
    local tween = TweenService:Create(atk1.Core2.PointLight, TweenInfo.new(0.05), { Range = 0 })
    tween:Play()
    VFXMaid:AddVFX(tween)
    timeManager:ToggleBeams(atk1.Core2, false)

    for i, v in pairs(atk1.Core1:GetChildren()) do
        if v:IsA("Beam") then
            local Transparencyshoottween = TweenService:Create(
                v,
                TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0),
                { Width0 = 0, Width1 = 0 }
            )
            Transparencyshoottween:Play()
            VFXMaid:AddVFX(Transparencyshoottween)
        end
    end
    task.wait(0.3)
end

return Skill
