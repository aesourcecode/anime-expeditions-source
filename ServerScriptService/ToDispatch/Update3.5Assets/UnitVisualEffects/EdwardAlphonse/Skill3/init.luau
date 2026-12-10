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
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local TargetPosition = TargetRootPartCFrame.Position
    local VFXMaid = params.VFXMaid

    local RT = unit.HumanoidRootPart
    local Edward = unit:WaitForChild("Edward")
    local EdwardRoot = Edward:WaitForChild("HumanoidRootPart")
    local Alphonse = unit:WaitForChild("Alphonse")
    local sound = Sounds:FindFirstChildOfClass("Sound")
    if sound then
        local playingSound = timeManager:PlaySound(RT, sound, true)
        VFXMaid:Add(playingSound)
    end
    local SavedDirection = EdwardRoot.CFrame.LookVector

    local startpos = RT.CFrame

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

    local function SetRigVisible(rig: Model, isVisible: boolean)
        for _, descendant in rig:GetDescendants() do
            if descendant:IsA("BasePart") then
                descendant.LocalTransparencyModifier = isVisible and 0 or 1
            end
        end
    end

    local function CreateRigVFX(rig: Model)
        local rigClone = rig:Clone()
        rigClone:PivotTo(rig:GetPivot())
        rigClone.Parent = EffectsFolder
        VFXMaid:Add(rigClone)

        for _, descendant in rigClone:GetDescendants() do
            if descendant:IsA("BasePart") then
                descendant.Anchored = descendant.Name == "HumanoidRootPart"
                descendant.CanCollide = false
                descendant.CanQuery = false
                descendant.CanTouch = false
            end
        end

        SetRigVisible(rig, false)
        VFXMaid:Add(function()
            SetRigVisible(rig, true)
        end)

        return rigClone, rigClone:WaitForChild("HumanoidRootPart")
    end

    local function Bezier(subject, duration, ...)
        local points = { ... }
        local root = subject:IsA("Model") and subject.PrimaryPart or subject
        local rotation, wasAnchored = root.CFrame.Rotation, root.Anchored
        root.Anchored = true
        VFXMaid:GiveTasks(function()
            root.Anchored = wasAnchored
        end)

        local elapsed = 0
        while elapsed < duration do
            local a = elapsed / duration
            a = 1 - (1 - a) ^ 3

            local p = table.clone(points)
            for k = #p - 1, 1, -1 do
                for i = 1, k do
                    p[i] = p[i]:Lerp(p[i + 1], a)
                end
            end

            subject:PivotTo(CFrame.new(p[1]) * rotation)
            elapsed += RunService.Heartbeat:Wait() * timeManager.Speed
        end

        subject:PivotTo(CFrame.new(points[#points]) * rotation)
        root.Anchored = wasAnchored
    end
    local from = startpos.Position
    local to = TargetPosition - (TargetPosition - from).Unit * 12
    local mid = (from + to) * 0.5 + Vector3.yAxis * 5

    local EdwardVFX, EdwardVFXRoot = CreateRigVFX(Edward)
    local AlphonseVFX = CreateRigVFX(Alphonse)

    local EdIdle = timeManager:PlayAnimation(EdwardVFX, Animations.EdIdle, Enum.AnimationPriority.Idle, true)
    local AlIdle = timeManager:PlayAnimation(AlphonseVFX, Animations.AlIdle, Enum.AnimationPriority.Idle, true)
    local EdAnim = timeManager:PlayAnimation(EdwardVFX, Animations.Skill1, Enum.AnimationPriority.Action3, false)
    local AlAnim =
        timeManager:PlayAnimation(AlphonseVFX, Animations.Skill1Alphonse, Enum.AnimationPriority.Action3, false)

    VFXMaid:GiveTasks(EdIdle, AlIdle, EdAnim, AlAnim)

    task.wait(0.3)

    local Enable = VFXCreationForBasicStuff(Meshes.Enable, EdwardVFXRoot:GetPivot())
    timeManager:GetParticles():AbsoluteEmit(Enable)

    local thread = task.spawn(function() -- sand explosions
        for i = 1, 8, 1 do
            local GroundWallExplosions = VFXCreationForBasicStuff(
                Meshes.GroundWallExplosions,
                TargetRootPartCFrame + Vector3.new(math.random(-8, 8), -1.5, math.random(-8, 8))
            )
            local scale = math.random(755, 1355) / 1000
            GroundWallExplosions:ScaleTo(scale)
            timeManager:GetParticles():AbsoluteEmit(GroundWallExplosions)
            task.wait(math.random(222, 333) / 1000)
        end
    end)
    VFXMaid:Add(thread)

    local thread = task.spawn(
        function() -- Snakes (you will have to replace this for the actual snake, i just used the cannon to make your life a bit easier lol)
            for i = 1, 8, 1 do
                local SnakeKit = VFXCreationForBasicStuff(
                    Meshes.SnakeAndSummonFX,
                    EdwardVFXRoot.CFrame + Vector3.new(math.random(-3, 3), -1, math.random(-3, 3))
                )
                timeManager:GetParticles():AbsoluteEmit(SnakeKit)

                local Snake = SnakeKit.SnakePlaceHolder.Snake
                local SnakeAnim =
                    timeManager:PlayAnimation(Snake, Animations.Snake, Enum.AnimationPriority.Action3, false)
                VFXMaid:GiveTasks(SnakeAnim)

                local thread = task.spawn(function()
                    TweenService:Create(
                        Snake.PrimaryPart,
                        TweenInfo.new(0.25, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0),
                        { CFrame = TargetRootPartCFrame + Vector3.new(math.random(-4, 4), -2, math.random(-4, 4)) }
                    ):Play()
                    task.wait(0.25)
                    local SnakeExplosion = VFXCreationForBasicStuff(Meshes.SnakeExplosion, Snake:GetPivot())
                    timeManager:GetParticles():AbsoluteEmit(SnakeExplosion)
                    Snake:Destroy()
                end)
                VFXMaid:Add(thread)

                task.wait(math.random(222, 333) / 1000)
            end
        end
    )
    VFXMaid:Add(thread)

    task.wait(3.3)
end

return Skill
