local RunService = game:GetService("RunService")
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

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(sound)

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Atk3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local trail1 = Meshes.atk3.Trail1:Clone()
    trail1.Parent = EffectsFolder
    trail1.Position = UnitRootPartCFrame.Position + Vector3.new(0, -2, 0)
    VFXMaid:AddVFX(trail1, 4)
    TweenService:Create(trail1, TweenInfo.new(0.5), { Position = trail1.Position + Vector3.new(0, 6, 0) }):Play()
    TweenService:Create(trail1, TweenInfo.new(0.5), { Orientation = Vector3.new(0, 500, 0) }):Play()

    local root = Meshes.atk3.root:Clone()
    root.CFrame = TargetRootPartCFrame
    root.Parent = EffectsFolder
    VFXMaid:AddVFX(root, 6)
    timeManager:Emit(root)

    task.wait(0.5)

    local thread = task.spawn(function()
        for i = 1, 6 do
            local ball = Meshes.atk3.ball1:Clone()
            ball.CFrame = TargetRootPartCFrame * CFrame.new(math.random(-4, 4), math.random(-1, 5), math.random(-3, 3))
            ball.Parent = EffectsFolder
            VFXMaid:AddVFX(ball, 4)
            timeManager:Emit(ball.A2b)
            local rocketpos = ball.Position
            local enemypos = TargetRootPartCFrame.Position
                + Vector3.new(math.random(-5, 5), math.random(-1, 5), math.random(-5, 5))

            local magnitude = (rocketpos - enemypos).magnitude
            local duration = 0.2
            local _Step = 35

            local LookAt = CFrame.new(rocketpos, enemypos)

            local Time = math.random(-111, 111) / 100
            local Time2 = math.random(-111, 111) / 200
            TweenService:Create(ball, TweenInfo.new(0.485), { CFrame = ball.CFrame * CFrame.new(0, 3, 0) }):Play()

            local nested = task.spawn(function()
                task.wait(0.5)

                local startTime = timeManager.Time
                local elapsed = 0

                while elapsed < duration do
                    local step = elapsed / duration
                    ball.CFrame = LookAt
                        * CFrame.new(
                            math.sin(math.rad(step * -180)) * (15 * Time),
                            math.sin(math.rad(step * 180)) * (5 * Time2),
                            -magnitude * step
                        )
                    elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
                end

                timeManager:Emit(ball.Impact)
                timeManager:ToggleParticles(ball, false)
            end)
            VFXMaid:AddVFX(nested)
            task.wait(0.05)
        end
    end)
    VFXMaid:AddVFX(thread)

    task.wait(0.575)
    local duration = 2
    for i = 1, 3 do
        local p = Meshes.atk3.ball:Clone()
        p.CFrame = TargetRootPartCFrame
        p.Parent = workspace
        VFXMaid:AddVFX(p, 4)

        local thread = task.spawn(function()
            local start = timeManager.Time

            while timeManager.Time - start < duration do
                local targetCF = TargetRootPartCFrame
                    * CFrame.new(math.random(-9, 9), math.random(-5, 9), math.random(-9, 9))

                local imp = Meshes.atk3.imp:Clone()
                imp.CFrame = p.CFrame
                imp.Parent = workspace
                VFXMaid:AddVFX(imp, 2)
                timeManager:Emit(imp)

                local conn = timeManager:MoveBazier(p, p.CFrame, targetCF, 0.05)
                VFXMaid:AddVFX(conn)

                task.wait(0.05)
            end
            timeManager:ToggleParticles(p, false)
        end)
        VFXMaid:AddVFX(thread)
    end

    local exp = VFXCreationForBasicStuff(Meshes.atk3.exp, TargetRootPartCFrame * CFrame.new(0, -0.3, 0))

    local groundexp = Meshes.atk3.groundexp:Clone()
    groundexp.CFrame = TargetRootPartCFrame * CFrame.new(0, -1, 0)
    groundexp.Parent = EffectsFolder
    VFXMaid:AddVFX(groundexp, 5)
    timeManager:ToggleParticles(groundexp, true)

    task.wait(2)
    timeManager:GetParticles():AbsoluteEmit(exp)
    timeManager:ToggleParticles(groundexp, false)
end

return Skill
