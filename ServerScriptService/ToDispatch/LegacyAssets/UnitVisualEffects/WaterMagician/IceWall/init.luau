-- Water magician wall passive

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
local SkillVFXUtils = require(Shared:WaitForChild("SkillVFXUtils"))
local Timeline = require(Modules.Timeline)

local wallSpawn = 0.30
local wallLifetime = 2.00
local wallDespawn = 0.30
local startScale = 0.01
local endScale = 0.015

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

    local function spawnWall(cframe)
        local wall = VFXCreationForBasicStuff(Meshes.IceWall, cframe)
        local wallVFX = VFXCreationForBasicStuff(Meshes.WallVFX, cframe)

        local fullScale = wall:GetScale()
        wall:ScaleTo(startScale)

        VFXMaid:Add(Timeline.Play(timeManager, {
            {
                Time = 0.00,
                action = function()
                    SkillVFXUtils:TweenNumber(
                        params,
                        wall:GetScale(),
                        fullScale,
                        TweenInfo.new(wallSpawn, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                        function(scale)
                            wall:ScaleTo(scale)
                        end
                    )

                    timeManager:GetParticles():AbsoluteEmit(wallVFX)
                    timeManager:GetParticles():AbsoluteEmit(wall)
                end
            },

            {
                Time = wallLifetime,
                action = function()
                    local startCF = wall:GetPivot()
                    local depth = wall:GetExtentsSize().Y + 1

                    SkillVFXUtils:TweenNumber(
                        params,
                        0,
                        1,
                        TweenInfo.new(wallDespawn, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                        function(alpha)
                            wall:PivotTo(startCF + Vector3.new(0, -depth * alpha, 0))
                        end
                    )
                    SkillVFXUtils:TweenNumber(
                        params,
                        wall:GetScale(),
                        endScale,
                        TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                        function(scale)
                            wall:ScaleTo(scale)
                        end
                    )
                end
            },

            {
                Time = wallLifetime + wallDespawn,
                action = function()
                    wall:Destroy()
                end
            }
        }))
    end

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(unit.HumanoidRootPart, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    spawnWall(TargetRootPartCFrame * CFrame.new(0, -1.5, 0))
end

return Skill
