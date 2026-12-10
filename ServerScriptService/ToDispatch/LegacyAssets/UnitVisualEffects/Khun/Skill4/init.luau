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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill4, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local OrginCF = TargetRootPartCFrame + Vector3.new(0, -0.2, 0)

    local Cube = VFXCreationForBasicStuff(
        Meshes.Cube,
        TargetRootPartCFrame * CFrame.Angles(math.rad(0), math.rad(-180), math.rad(0)) + Vector3.new(0, 1, 0)
    )
    Cube:PivotTo(Cube:GetPivot() + Vector3.new(0, -5.6, 0))
    local SpawnFX = VFXCreationForBasicStuff(Meshes.Spawn, OrginCF)
    timeManager:GetParticles():AbsoluteEmit(SpawnFX)

    task.wait(0.25)
    Cube.PrimaryPart.Transparency = 0
    local animationTrackCube =
        timeManager:PlayAnimation(Cube, Animations.Skill4Cube, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrackCube)
    task.wait(0.4)
    EmitDetached(Cube.PrimaryPart.Bone.Extra)
    task.wait(0.25)
    EmitDetached(Cube.PrimaryPart.Bone.Charge)
    task.wait(0.25)
    local ChargeUpFX = VFXCreationForBasicStuff(Meshes.Chargeup, OrginCF)
    timeManager:GetParticles():AbsoluteEmit(ChargeUpFX)
    task.wait(0.6)
    local ShootFX = VFXCreationForBasicStuff(Meshes.Shoot, OrginCF)
    timeManager:GetParticles():AbsoluteEmit(ShootFX)

    task.wait(0.6)
    EmitDetached(Cube.PrimaryPart.Bone.Spawn)
    Cube.PrimaryPart.Transparency = 1

    task.wait(0.6)
end

return Skill
