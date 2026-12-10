-- weather report 1

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local Animations = script:WaitForChild("Animations")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Timeline = require(Modules.Timeline)

-- Tunables

local standLead = 6
local leapTime = 0.35
local _returnTime = 0.50

local tornadoDistance = 25
local tornadoTime = 1
local tornadoCutoff = 0.6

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
    local rt = unit:WaitForChild("HumanoidRootPart")

    local stand = unit:WaitForChild("Stand")
    local standrt = stand:WaitForChild("HumanoidRootPart")
    local standStartPoint = standrt.CFrame
    local standOutPoint = standStartPoint + (UnitRootPartCFrame.LookVector * standLead)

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
    local animationTrack =
        timeManager:PlayAnimation(stand, Animations.Skill1Stand, Enum.AnimationPriority.Action, false)
    local animationTrack2 = timeManager:PlayAnimation(unit, Animations.Skill1User, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)
    VFXMaid:GiveTasks(animationTrack2)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(rt, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local barrage, tornado

    VFXMaid:Add(Timeline.Play(timeManager, {
        {
            Time = 0.367,
            action = function()
                local standTween = timeManager.TweenService:Create(
                    standrt,
                    TweenInfo.new(leapTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
                    { CFrame = standOutPoint }
                )
                standTween:Play()
                VFXMaid:Add(standTween)
            end
        },

        {
            Time = 0.983,
            action = function()
                barrage = VFXCreationForBasicStuff(Meshes.Barrage, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(barrage)
            end
        },

        {
            Time = 1.750,
            action = function()
                local nadoSpawnPoint = barrage:FindFirstChild("NadoSpawn")
                local spawnCF = nadoSpawnPoint.CFrame
                tornado = VFXCreationForBasicStuff(Meshes.TornadoFX, spawnCF * CFrame.new(0, -1.5, 0))
                local tornadoMeshes = VFXCreationForBasicStuff(Meshes.ScaleMeshes, spawnCF * CFrame.new(0, -1.5, 0))
                timeManager:GetParticles():AbsoluteEmit(tornadoMeshes)
                timeManager:GetParticles():AbsoluteEnable(tornado)
                SkillVFXUtils:TweenNumber(
                    params,
                    tornado:GetScale(),
                    1,
                    TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    function(scale)
                        tornado:ScaleTo(scale)
                    end
                )
            end
        },

        {
            Time = 2.500,
            action = function()
                local nadoSpawnPoint = barrage:FindFirstChild("NadoSpawn")
                local spawnCF = nadoSpawnPoint.CFrame
                local tornadoMeshes = VFXCreationForBasicStuff(Meshes.oneX, spawnCF * CFrame.new(0, -1.5, 0))
                local weld1 = Instance.new("WeldConstraint")
                weld1.Part0 = tornadoMeshes.Root
                weld1.Part1 = tornado.Root
                weld1.Parent = tornado.Root
                timeManager:GetParticles():AbsoluteEmit(tornadoMeshes)
            end
        },

        {
            Time = 2.783,
            action = function()
                local kick = VFXCreationForBasicStuff(Meshes.kick, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(kick)

                local startCF = tornado:GetPivot()
                local endCF = startCF * CFrame.new(0, 0, -tornadoDistance)

                SkillVFXUtils:TweenNumber(
                    params,
                    0,
                    1,
                    TweenInfo.new(tornadoTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                    function(alpha)
                        tornado:PivotTo(startCF:Lerp(endCF, alpha))
                    end
                )

                local cutoffThread = task.delay(tornadoCutoff, function()
                    timeManager:GetParticles():AbsoluteDisable(tornado)
                end)
                VFXMaid:Add(cutoffThread)
            end
        },

        {
            Time = 4.017,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
                local standTween = timeManager.TweenService:Create(
                    standrt,
                    TweenInfo.new(0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                    { CFrame = standStartPoint }
                )
                standTween:Play()
                VFXMaid:Add(standTween)
            end
        },

        {
            Time = 4.150,
            action = function()
                local tp = VFXCreationForBasicStuff(Meshes.Tp, standrt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(tp)
            end
        }
    }))
    task.wait(4.15)
end

return Skill
