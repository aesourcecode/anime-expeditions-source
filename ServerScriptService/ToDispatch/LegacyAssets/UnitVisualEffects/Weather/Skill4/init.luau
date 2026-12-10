-- Weather Report raincloud normal

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Modules = script:WaitForChild("Modules")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")
local EffectsFolder = workspace.CurrentCamera

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))
local Timeline = require(Modules.Timeline)

local cloudLifetime = 2.00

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
        local cloud = VFXCreationForBasicStuff(Meshes.Raincloud, cframe)

        VFXMaid:Add(Timeline.Play(timeManager, {
            {
                Time = 0.00,
                action = function()
                    timeManager:GetParticles():AbsoluteEnable(cloud)
                end
            },

            {
                Time = cloudLifetime,
                action = function()
                    timeManager:GetParticles():AbsoluteDisable(cloud)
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
