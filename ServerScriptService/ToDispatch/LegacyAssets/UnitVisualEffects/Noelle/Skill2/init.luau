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

    -- Start
    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Atk2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(sound, animationTrack)

    -- VFX
    local Model = Meshes.atk2.Model:Clone()
    Model.Part.CFrame = UnitRootPartCFrame
    Model.Parent = EffectsFolder
    VFXMaid:AddVFX(Model)
    timeManager:Emit(Model)

    task.wait(2.2)
    local WaterSlam = Meshes.atk2.WaterSlam:Clone()
    WaterSlam.Part.CFrame = UnitRootPartCFrame
    WaterSlam.Parent = EffectsFolder
    VFXMaid:AddVFX(WaterSlam)
    timeManager:Emit(WaterSlam)

    local dragon = Meshes.atk2.dragion:Clone()
    dragon.root.CFrame = UnitRootPartCFrame * CFrame.new(0, 0, -2)
    dragon.Parent = EffectsFolder
    VFXMaid:AddVFX(dragon)

    local dragonAnimationTrack =
        timeManager:PlayAnimation(dragon, Animations.Dragon, Enum.AnimationPriority.Action4, false)
    VFXMaid:AddVFX(dragonAnimationTrack)

    task.wait(0.15)
    local Root = dragon.root
    local startPos = UnitRootPartCFrame.Position + Vector3.new(0, 0, -2)
    local targetPos = TargetRootPartCFrame.Position

    local Duration = 1.1
    local Amplitude = 3

    local uselessthread = task.spawn(function()
        local startTime = timeManager.Time
        local lastCF = Root.CFrame

        local conn
        conn = RunService.Heartbeat:Connect(function()
            if not dragon.Parent or not Root then
                conn:Disconnect()
                return
            end

            -- progresso
            local t = (timeManager.Time - startTime) / Duration
            if t >= 1 then
                t = 1
            end

            -- interpolação linear
            local linear = startPos:Lerp(targetPos, t)

            -- ondas
            local waveX = math.sin(t * math.pi * 2) * (Amplitude * 0.5)
            local waveY = math.sin(t * math.pi) * (Amplitude * 0.7)

            local posNow = linear + Vector3.new(waveX, waveY, 0)

            -- SE T AINDA NÃO CHEGOU NO FINAL → AÍ SIM CALCULA LOOK
            if t < 1 then
                local nextT = math.min(t + 0.015, 1)
                local nextLinear = startPos:Lerp(targetPos, nextT)

                local nextPos = nextLinear
                    + Vector3.new(
                        math.sin(nextT * math.pi * 2) * (Amplitude * 0.5),
                        math.sin(nextT * math.pi) * (Amplitude * 0.7),
                        0
                    )

                local diff = nextPos - posNow
                if diff.Magnitude < 0.001 then
                    diff = Vector3.new(0, 0, -1)
                end

                local dir = diff.Unit

                local cf = CFrame.lookAt(posNow, posNow + dir, Vector3.new(0, 1, 0))
                Root.CFrame = cf
                lastCF = cf
            else
                Root.CFrame = lastCF
            end

            if t >= 1 then
                local Part = Meshes.atk2.Part:Clone()
                Part.CFrame = dragon.root.CFrame
                Part.Parent = EffectsFolder

                VFXMaid:AddVFX(Part)
                timeManager:Emit(Part)
                timeManager:Toggle(dragon, false)

                for _, part in ipairs(dragon:GetDescendants()) do
                    if part:IsA("BasePart") then
                        local tween = TweenService:Create(part, TweenInfo.new(0.15, Enum.EasingStyle.Linear), {
                            Transparency = 1
                        })
                        tween:Play()
                        VFXMaid:AddVFX(tween)
                    end
                end

                conn:Disconnect()
            end
        end)

        VFXMaid:AddVFX(conn)
    end)

    VFXMaid:AddVFX(uselessthread)
    task.wait(1.5)
end

return Skill
