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

local RNG = Random.new()

local function jitterColorSequence(sequence: ColorSequence): ColorSequence
    local function vary(value: number): number
        return math.clamp(value + RNG:NextNumber(-0.06, 0.06), 0, 1)
    end

    local keypoints = {}
    for i, keypoint in sequence.Keypoints do
        local color = keypoint.Value
        keypoints[i] = ColorSequenceKeypoint.new(keypoint.Time, Color3.new(vary(color.R), vary(color.G), vary(color.B)))
    end
    return ColorSequence.new(keypoints)
end

-- Skill
local Skill = {}

function Skill:Start(unit: Model, params: Types.SkillParameters)
    local timeManager = params.TimeManager
    local task = params.TimeManager.task
    local TweenInfo = params.TimeManager.TweenInfo
    local TweenService = timeManager.TweenService

    local UnitRootPart = unit.PrimaryPart
    local UnitRootPartCFrame = params.UnitCFrame
    local TargetRootPartCFrame = params.TargetCFrame
    local SavedDirection = UnitRootPartCFrame.LookVector

    local VFXMaid = params.VFXMaid
    local sound = timeManager:PlaySound(UnitRootPart, Sounds.atk1)
    local animationTrack = timeManager:PlayAnimation(unit, Animations.Attack1, Enum.AnimationPriority.Action3, false)
    VFXMaid:AddVFX(sound)
    VFXMaid:AddVFX(animationTrack)

    local function ArrowProjectile(Arrow, TargetCF, Impact2)
        local thread = task.spawn(function()
            local Arrow = Arrow:Clone()
            Arrow.Parent = EffectsFolder
            Arrow.CFrame = UnitRootPartCFrame + (UnitRootPartCFrame.LookVector * 1)
            VFXMaid:AddVFX(Arrow)

            local info = TweenInfo.new(0.15, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
            local tween = TweenService:Create(Arrow, info, { CFrame = TargetCF })
            tween:Play()
            VFXMaid:AddVFX(tween)
            task.wait(0.15)

            local Impact = Impact2:Clone()
            Impact.Parent = EffectsFolder
            Impact.CFrame = Arrow.CFrame
            VFXMaid:AddVFX(Impact)
            timeManager:Emit(Impact)
            Arrow:Destroy()
        end)

        VFXMaid:AddVFX(thread)
    end

    local function spinCubes(pivotPart: BasePart, cubeTemplate: BasePart)
        local cubes = {}
        local orbits = {}
        for i = 1, 2 do
            local cube = cubeTemplate:Clone()
            cube.Name = "SpinCube"
            cube.Parent = EffectsFolder
            cube.Anchored, cube.CanCollide, cube.CanQuery, cube.CanTouch = true, false, false, false
            cube.Size = Vector3.new(
                math.max(0.05, 0.35 + RNG:NextNumber(-0.3, 0.3)),
                math.max(0.05, 0.35 + RNG:NextNumber(-0.5, 0.5)),
                math.max(0.05, 0.35 + RNG:NextNumber(-0.2, 0.2))
            )
            cube.CFrame = pivotPart.CFrame
            table.insert(cubes, cube)

            local innerTrail = cube:FindFirstChild("InnerTrail")
            local innerTrail2 = cube:FindFirstChild("InnerTrail2")
            if innerTrail and innerTrail2 and innerTrail:IsA("Trail") and innerTrail2:IsA("Trail") then
                innerTrail.Enabled = true
                innerTrail.Lifetime = 0.15
                innerTrail.WidthScale = innerTrail2.WidthScale
                innerTrail.Color = jitterColorSequence(innerTrail2.Color)
            end

            orbits[i] = {
                part = cube,
                angle = math.pi * (i - 1),
                yBase = RNG:NextNumber(-2, 2),
                height = 0.1 + RNG:NextNumber(-0.15, 0.15),
                radius = math.max(0, 4 + RNG:NextNumber(-1, 1)),
                speed = 1 + RNG:NextNumber(-0.25, 0.25),
                phase = RNG:NextNumber(0, math.pi * 2),
                t = 0
            }
        end

        local connection
        connection = RunService.RenderStepped:Connect(function(deltaTime)
            local clockDeltaTime = deltaTime * timeManager:GetCurrentSpeed()
            local alive = false
            for _, orbit in orbits do
                local part = orbit.part
                if part and part.Parent then
                    orbit.t += clockDeltaTime * orbit.speed
                    local progress = math.clamp(orbit.t / 1.1, 0, 1)

                    if progress <= 0.6 then
                        local k = progress / 0.6
                        local r = math.sin(k * math.pi * 0.5) * orbit.radius
                        local swirl = CFrame.Angles(0, k * (math.pi * 2) * 3, 0)
                        local wobble = math.sin(orbit.phase + orbit.t * 2 * 2 * math.pi) * 0.2
                        local offset = Vector3.new(
                            math.cos(orbit.angle) * r,
                            orbit.yBase + r * orbit.height,
                            math.sin(orbit.angle) * r
                        ) + Vector3.new(wobble * 0.3, wobble, wobble * 0.3)
                        part.CFrame = pivotPart.CFrame * swirl * CFrame.new(offset)
                    else
                        local k = (progress - 0.6) / (1 - 0.6)
                        part.CFrame = CFrame.new(part.Position:Lerp(pivotPart.Position, k))

                        local innerTrail = part:FindFirstChild("InnerTrail")
                        local innerTrail2 = part:FindFirstChild("InnerTrail2")
                        if innerTrail and innerTrail2 and innerTrail:IsA("Trail") and innerTrail2:IsA("Trail") then
                            innerTrail.Color = innerTrail2.Color
                            innerTrail.WidthScale = NumberSequence.new(0.1, 0)
                        end
                    end

                    if progress < 1 then
                        alive = true
                    else
                        TweenService:Create(
                            part,
                            TweenInfo.new(0.05, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
                            { Transparency = 1 }
                        ):Play()
                        task.delay(0.15 + 0.1, function()
                            if part and part.Parent then
                                part:Destroy()
                            end
                        end)
                    end
                end
            end

            if not alive then
                connection:Disconnect()
            end
        end)

        VFXMaid:AddVFX(connection)
        VFXMaid:AddVFX(cubes)
    end

    local vfxwow = Meshes.QuinyK:Clone()
    vfxwow.Parent = EffectsFolder
    vfxwow:PivotTo(UnitRootPartCFrame)
    VFXMaid:AddVFX(vfxwow)

    task.wait(0.6)
    timeManager:Emit(vfxwow.ImpactQuicker)
    ArrowProjectile(
        Meshes.QuincyArrow,
        CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection),
        Meshes.ArrowImpact
    )

    task.wait(0.3)
    ArrowProjectile(
        Meshes.QuincyArrow,
        CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection),
        Meshes.ArrowImpact
    )
    timeManager:Emit(vfxwow.ImpactQuicker)

    task.wait(0.3)
    timeManager:Emit(vfxwow.ImpactQuick)
    local thread = task.spawn(function()
        for i = 1, 3, 1 do
            ArrowProjectile(
                Meshes.QuincyArrow,
                CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection)
                    + Vector3.new(math.random(-4, 4), math.random(-2, 2), math.random(-4, 4)),
                Meshes.ArrowImpact
            )
            task.wait(0.1)
        end
    end)
    VFXMaid:AddVFX(thread)

    spinCubes(UnitRootPart, Meshes.Up)

    task.wait(0.9)
    ArrowProjectile(
        Meshes.QuincyArrow,
        CFrame.lookAt(TargetRootPartCFrame.Position, TargetRootPartCFrame.Position + SavedDirection),
        Meshes.ArrowImpactB
    )
    timeManager:Emit(vfxwow.Impactlong)
end

return Skill
