-- Weather Report raincloud frog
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
local Projectile = require(Modules.Projectile)

local cloudLifetime = 5.00
local cloudLift = 7.5
local frogTail = 0.8
local frogStart = 0.30
local frogInterval = 0.2
local frogJitter = 0.06
local cloudRadius = 5
local frogSpeed = 15
local frogArc = 0.01
local _arcSpread = 4

local frogTypes = {
    { Frog = Meshes.FrogG, Impact = Meshes.ImpactG },
    { Frog = Meshes.FrogP, Impact = Meshes.ImpactP }
}

local frogOriginOffset
do
    local marker = Meshes.Raincloud:FindFirstChild("FrogSpawn", true)
    if marker then
        frogOriginOffset = Meshes.Raincloud:WaitForChild("PassiveRain"):GetPivot():ToObjectSpace(marker.WorldCFrame)
    end
end

local function Scatter(radius)
    local angle = math.random() * math.pi * 2
    local dist = math.sqrt(math.random()) * radius
    return Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
end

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

    local function dropFrog(originPos)
        local variant = frogTypes[math.random(#frogTypes)]

        local scatter = Scatter(cloudRadius)

        local startPos = originPos + scatter
        local groundY = TargetPosition.Y - 1.5
        local landPos = Vector3.new(startPos.X + 0.05, groundY, startPos.Z)
        local frog = VFXCreationForBasicStuff(variant.Frog, CFrame.new(startPos))

        local fadeIn = 0.4

        local frogParts = {}
        for _, d in frog:GetDescendants() do
            if d:IsA("BasePart") then
                frogParts[d] = d.Transparency
            end
        end

        local function setFrogGhost(alpha)
            for part, original in frogParts do
                part.Transparency = original + (1 - original) * alpha
            end
        end

        setFrogGhost(1)

        timeManager:GetParticles():AbsoluteEmit(frog)
        timeManager:GetParticles():AbsoluteEnable(frog)

        local faded = false

        local rawAxis = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
        local spinAxis = rawAxis.Magnitude > 0.01 and rawAxis.Unit or Vector3.yAxis
        local spinTurns = 0.5 + math.random() * 0.35

        local startRot = CFrame.fromEulerAnglesXYZ(
            math.random() * math.pi * 2,
            math.random() * math.pi * 2,
            math.random() * math.pi * 2
        )

        VFXMaid:Add(Projectile.Fire({
            Projectile = frog,
            Start = startPos,
            End = landPos,
            Speed = frogSpeed,
            Height = 0,
            RandomOffset = Vector3.zero,
            TimeManager = timeManager,
            OnHit = function(position)
                local impactCF = CFrame.new(position) * variant.Impact:GetPivot().Rotation
                local impact = VFXCreationForBasicStuff(variant.Impact, impactCF)
                timeManager:GetParticles():AbsoluteEmit(impact)
            end,
            Update = function(t, projectile)
                local pos = projectile:GetPivot().Position
                projectile:PivotTo(
                    CFrame.new(pos) * startRot * CFrame.fromAxisAngle(spinAxis, t * spinTurns * math.pi * 2)
                )

                if not faded then
                    if t < fadeIn then
                        setFrogGhost(1 - t / fadeIn)
                    else
                        setFrogGhost(0)
                        faded = true
                    end
                end
            end
        }))
    end

    local function spawnCloud(cloudCFrame)
        local cloud

        local frogOrigin
        if frogOriginOffset then
            frogOrigin = (cloudCFrame * frogOriginOffset).Position
        else
            frogOrigin = cloudCFrame.Position + Vector3.new(0, cloudLift, 0)
        end

        local events = {
            {
                Time = 0.00,
                action = function()
                    cloud = VFXCreationForBasicStuff(Meshes.Raincloud, cloudCFrame)
                    timeManager:GetParticles():AbsoluteEnable(cloud)
                end
            },

            {
                Time = cloudLifetime,
                action = function()
                    if cloud then
                        timeManager:GetParticles():AbsoluteDisable(cloud)
                    end
                end
            }
        }

        local lastDrop = cloudLifetime - frogTail
        local frogCount = math.max(0, math.floor((lastDrop - frogStart) / frogInterval) + 1)
        for i = 1, frogCount do
            local dropAt = frogStart + (i - 1) * frogInterval + math.random() * frogJitter

            table.insert(events, {
                Time = dropAt,
                action = function()
                    dropFrog(frogOrigin)
                end
            })
        end

        VFXMaid:Add(Timeline.Play(timeManager, events))
    end

    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local soundTrack = timeManager:PlaySound(unit.HumanoidRootPart, sound, true)
        VFXMaid:GiveTasks(soundTrack)
    end

    spawnCloud(TargetRootPartCFrame * CFrame.new(0, -1.5, 0))
end

return Skill
