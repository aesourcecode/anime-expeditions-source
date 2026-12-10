local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utils = require(Shared:WaitForChild("Utils"))

local ArcProjectile = {}

local function disableCollision(object: Instance)
    if object:IsA("BasePart") then
        object.CanCollide = false
        object.CanQuery = false
        object.CanTouch = false
        object.Anchored = true
        object.Massless = true
    end
    for _, descendant in object:GetDescendants() do
        if descendant:IsA("BasePart") then
            descendant.CanCollide = false
            descendant.CanQuery = false
            descendant.CanTouch = false
            descendant.Anchored = true
            descendant.Massless = true
        end
    end
end

function ArcProjectile.Fire(params: {
    Projectile: Instance,
    Start: Vector3,
    Finish: Vector3,
    Duration: number,
    Height: number,
    TimeManager: any,
    OnLand: () -> ()
})
    local projectile = params.Projectile
    local startPosition = params.Start
    local finishPosition = params.Finish
    local duration = params.Duration
    local height = params.Height
    local timeManager = params.TimeManager
    local particles = timeManager:GetParticles()

    disableCollision(projectile)
    projectile.Parent = workspace.CurrentCamera

    local midPosition = startPosition:Lerp(finishPosition, 0.5) + Vector3.new(0, height, 0)
    local elapsed = 0
    local heartbeat = nil

    projectile:PivotTo(CFrame.new(startPosition))
    particles:AbsoluteEnable(projectile)

    heartbeat = RunService.Heartbeat:Connect(function(deltaTime)
        elapsed += deltaTime * (timeManager.Speed or 1)
        local alpha = math.clamp(elapsed / duration, 0, 1)
        local position = Utils:Bezier(startPosition, midPosition, finishPosition, alpha)
        local lookAt = Utils:Bezier(startPosition, midPosition, finishPosition, math.clamp(alpha + 0.05, 0, 1))
        projectile:PivotTo(CFrame.lookAt(position, lookAt))

        if alpha >= 1 then
            heartbeat:Disconnect()
            particles:AbsoluteDisable(projectile)
            projectile:Destroy()
            params.OnLand()
        end
    end)

    return heartbeat
end

return ArcProjectile
