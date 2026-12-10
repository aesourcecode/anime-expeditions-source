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

    -- BASICALLY ; orignally i coded it to emit attachments under bones, but was told
    -- thats unoptimized Below is just some claude stuff, it grabs the attachment, gets
    -- it's properties and emits an attachmennt under a regular part instead
    local function EmitDetached(attachment: Attachment, extraLifetime: number?)
        local holder = Instance.new("Part")
        holder.Name = attachment.Name .. "_EmitHolder"
        holder.Size = Vector3.new(0.05, 0.05, 0.05)
        holder.Transparency = 1
        holder.Anchored = true
        holder.CanCollide = false
        holder.CanQuery = false
        holder.CanTouch = false
        holder.CastShadow = false
        holder.Massless = true
        holder.CFrame = attachment.WorldCFrame

        local clone = attachment:Clone()

        if clone:IsA("Bone") then
            local swap = Instance.new("Attachment")
            swap.Name = clone.Name
            for _, child in clone:GetChildren() do
                child.Parent = swap
            end
            clone:Destroy()
            clone = swap
        end

        clone.CFrame = CFrame.identity
        clone.Parent = holder

        holder.Parent = EffectsFolder
        VFXMaid:Add(holder)

        timeManager:TrackParticles(holder)
        timeManager:Emit(clone)

        local longestLifetime = 0
        for _, descendant in clone:GetDescendants() do
            if descendant:IsA("ParticleEmitter") then
                longestLifetime = math.max(longestLifetime, descendant.Lifetime.Max)
            end
        end
        timeManager:Debris(holder, longestLifetime + (extraLifetime or 1))

        return holder
    end

    local function TweenModelForward(model, directionPart, distance, tweenInfo)
        local direction = directionPart.CFrame.LookVector * Vector3.new(1, 0, 1)
        if direction.Magnitude > 0 then
            direction = direction.Unit
        end
        for _, part in model:GetDescendants() do
            if part:IsA("BasePart") then
                local partTween = TweenService:Create(part, tweenInfo, {
                    CFrame = part.CFrame + direction * distance
                })
                VFXMaid:Add(partTween)
                partTween:Play()
            end
        end
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local OrginCF = TargetRootPartCFrame + Vector3.new(0, -0.2, 0)

    local function CalculateImpactPos(boneWorldCFrame, enemyPos, enemyRadius, setY)
        local lookVector = -boneWorldCFrame.LookVector
        local distanceToEnemy = (enemyPos - boneWorldCFrame.Position).Magnitude
        local distanceForward = math.max(distanceToEnemy - enemyRadius, 0)
        local impactPos = boneWorldCFrame.Position + (lookVector * distanceForward)

        impactPos = impactPos + Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))

        return Vector3.new(impactPos.X, TargetRootPartCFrame.Y - 1, impactPos.Z)
    end

    local function CubeySpawn()
        local thread = task.spawn(function()
            local Cube = VFXCreationForBasicStuff(
                Meshes.Cube,
                TargetRootPartCFrame * CFrame.Angles(math.rad(0), math.rad(-180), math.rad(0)) + Vector3.new(0, 1, 0)
            )
            local randomPos = (
                UnitRootPartCFrame + Vector3.new(math.random(-6, 6), math.random(-1, 2), math.random(-6, 6))
            )
            Cube:PivotTo(
                CFrame.lookAt(randomPos.Position, TargetRootPartCFrame.Position) * CFrame.Angles(0, math.rad(180), 0)
            )
            EmitDetached(Cube.PrimaryPart.Bone.Spawn)
            local animationTrackCube =
                timeManager:PlayAnimation(Cube, Animations.SkillCube, Enum.AnimationPriority.Action3, false)
            VFXMaid:GiveTasks(animationTrackCube)

            task.wait(0.35)
            EmitDetached(Cube.PrimaryPart.Bone.Charge)
            task.wait(0.5)
            local Shoot = VFXCreationForBasicStuff(Meshes.Shoot, Cube.PrimaryPart.Bone.WorldCFrame)
            timeManager:GetParticles():AbsoluteEmit(Shoot)

            local impactPos = CalculateImpactPos(Cube.PrimaryPart.Bone.WorldCFrame, TargetRootPartCFrame.Position, 5, 5)

            local Trail = VFXCreationForBasicStuff(Meshes.LazerbeamTrail, Cube.PrimaryPart.Bone.WorldCFrame)
            local trailTween =
                TweenService:Create(Trail, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
                    Position = impactPos
                })
            VFXMaid:Add(trailTween)
            trailTween:Play()

            task.wait(0.1)

            local Impact = VFXCreationForBasicStuff(Meshes.Impact, CFrame.new(impactPos))
            local ScaleRandom = math.random(600, 1400) / 1000
            Impact:ScaleTo(ScaleRandom)
            timeManager:GetParticles():AbsoluteEmit(Impact)

            task.wait(0.3)
            EmitDetached(Cube.PrimaryPart.Bone.Charge)
            task.wait(0.5)
            local Shoot = VFXCreationForBasicStuff(Meshes.Shoot, Cube.PrimaryPart.Bone.WorldCFrame)
            timeManager:GetParticles():AbsoluteEmit(Shoot)

            local impactPos = CalculateImpactPos(Cube.PrimaryPart.Bone.WorldCFrame, TargetRootPartCFrame.Position, 5, 5)

            local Trail = VFXCreationForBasicStuff(Meshes.LazerbeamTrail, Cube.PrimaryPart.Bone.WorldCFrame)
            local trailTween =
                TweenService:Create(Trail, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
                    Position = impactPos
                })
            VFXMaid:Add(trailTween)
            trailTween:Play()

            task.wait(0.1)

            local Impact = VFXCreationForBasicStuff(Meshes.Impact, CFrame.new(impactPos))
            local ScaleRandom = math.random(600, 1400) / 1000
            Impact:ScaleTo(ScaleRandom)
            timeManager:GetParticles():AbsoluteEmit(Impact)
            task.wait(0.3)
            local Explode = VFXCreationForBasicStuff(Meshes.EndExplosion, Cube.PrimaryPart.Bone.WorldCFrame)
            timeManager:GetParticles():AbsoluteEmit(Explode)
            Cube:Destroy()
        end)
        VFXMaid:Add(thread)
    end

    local cubesThread = task.spawn(function()
        for i = 1, 4, 1 do
            CubeySpawn()
            task.wait(0.2)
        end
    end)
    VFXMaid:Add(cubesThread)

    task.wait(3.8)
end

return Skill
