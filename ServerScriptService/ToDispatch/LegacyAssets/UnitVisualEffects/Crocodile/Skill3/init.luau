-- Crocodile sand slashes x3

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
    local rt = unit:WaitForChild("HumanoidRootPart")

    local unitStats = params.UnitStats or {}
    local range = unitStats.Range or 20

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(rt, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    local eventsThread = {
        {
            Time = 0.467,
            action = function()
                local impact = VFXCreationForBasicStuff(Meshes.Launch, rt.CFrame)
                timeManager:GetParticles():AbsoluteEmit(impact)

                local angles = { -15, 0, 15 }

                for _, angle in ipairs(angles) do
                    local spawnCF = rt.CFrame * CFrame.new(0.421, -0.282, -3) * CFrame.Angles(0, math.rad(angle), 0)
                    local slash = VFXCreationForBasicStuff(Meshes.Slash, spawnCF)

                    local disableThread = task.delay(0.75, function()
                        timeManager:GetParticles():AbsoluteDisable(slash)
                    end)
                    VFXMaid:Add(disableThread)

                    local startCF = slash:GetPivot()
                    local endCF = startCF * CFrame.new(0, 0, -range)

                    local slashTween = TweenService:Create(
                        slash.Root,
                        TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                        {
                            CFrame = endCF
                        }
                    )
                    VFXMaid:Add(slashTween)
                    slashTween:Play()
                end
            end
        }
    }
    local previousTime = 0

    local thread = task.spawn(function()
        for _, event in ipairs(eventsThread) do
            task.wait(event.Time - previousTime)
            previousTime = event.Time

            event.action()
        end
    end)
    VFXMaid:Add(thread)
    task.wait(0.467 + 0.75 + 0.9)
end

return Skill

-- 0.433
