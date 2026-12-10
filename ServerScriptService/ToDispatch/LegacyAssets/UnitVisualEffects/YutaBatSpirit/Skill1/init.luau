local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Directory
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Meshes = script:WaitForChild("Meshes")
local Sounds = script:WaitForChild("Sounds")

-- Custom modules/functions
local Types = require(Shared:WaitForChild("Types"))

-- Skill
local Skill = {}

local function QuadraticBezier(p0: Vector3, p1: Vector3, p2: Vector3, t: number): Vector3
    local inv = 1 - t
    return (inv * inv * p0) + (2 * inv * t * p1) + (t * t * p2)
end

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local VFXMaid = params.VFXMaid

    local UnitRootPart = unit.PrimaryPart
    local startCF = params.UnitCFrame
    local targetCF = params.TargetCFrame

    local sound = timeManager:PlaySound(UnitRootPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:Add(sound)

    local startVFX = timeManager:CastVFX(Meshes.wind, startCF)
    VFXMaid:AddVFX(startVFX)

    -- YES i used AI NO i don't feel bad I spent saved time to watching scary yt short
    -- "PICK A DOOR" (i picked red btw)

    -- Duration
    local duration = 0.5
    local elapsed = 0

    -- Positions
    local p0 = startCF.Position
    local p2 = targetCF.Position

    -- Curve height + forward bias
    local midOffset = (p2 - p0) * 0.5

    local xOffset = math.random(-5, 5)
    local curveHeight = Vector3.new(xOffset, 6, 0)
    local p1 = p0 + midOffset + curveHeight

    -- Lock rotation toward target
    local lookRotation = CFrame.lookAt(Vector3.zero, (p2 - p0).Unit)

    local connection
    connection = RunService.Heartbeat:Connect(function(dt)
        elapsed += (dt * timeManager.Speed)
        local t = math.clamp(elapsed / duration, 0, 1)

        -- Smooth easing
        t = math.sin(t * math.pi * 0.5)

        local pos = QuadraticBezier(p0, p1, p2, t)
        UnitRootPart.CFrame = CFrame.new(pos) * lookRotation

        if t >= 1 then
            connection:Disconnect()
            UnitRootPart.CFrame = targetCF

            local endVFX = timeManager:CastVFX(Meshes.hit, targetCF)
            VFXMaid:AddVFX(endVFX)

            task.wait(0.2)
            UnitRootPart.CFrame = startCF
        end
    end)
    VFXMaid:AddVFX(connection)
    task.wait(1)
end

return Skill
