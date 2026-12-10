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
    local SavedDirection = RT.CFrame.LookVector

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    task.wait(0.4)

    local Jump = VFXCreationForBasicStuff(Meshes.Jump, UnitRootPartCFrame)
    timeManager:GetParticles():AbsoluteEmit(Jump)
    local jumpTween = TweenService:Create(RT, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
        CFrame = CFrame.lookAt(
            (RT.CFrame + Vector3.new(0, 7, 0)).Position + (RT.CFrame.LookVector * 6),
            TargetRootPartCFrame.Position
        )
    })
    VFXMaid:Add(jumpTween)
    jumpTween:Play()
    task.wait(0.2)
    local bag = unit:FindFirstChild("Bag")

    if bag then
        local BagFX = Meshes.BagFX:Clone()
        BagFX.Parent = bag
        timeManager:Emit(BagFX)
        VFXMaid:Add(BagFX)
    end

    local ActiveFX = VFXCreationForBasicStuff(Meshes.FXAtSend, RT:GetPivot() + Vector3.new(0, 0.5, 0))
    timeManager:GetParticles():AbsoluteEmit(ActiveFX)

    task.wait(0.2)

    local knivesThread = task.spawn(function()
        for i = 1, 6, 1 do
            task.wait(0.3)

            local threadd = task.spawn(function()
                local Knife = VFXCreationForBasicStuff(
                    Meshes.Knife,
                    RT:GetPivot() * CFrame.Angles(math.rad(0), math.rad(-90), math.rad(0))
                )
                local recoilTween =
                    TweenService:Create(RT, TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                        CFrame = CFrame.lookAt(
                            RT.CFrame.Position + (RT.CFrame.LookVector * -1),
                            TargetRootPartCFrame.Position
                        )
                    })
                VFXMaid:Add(recoilTween)
                recoilTween:Play()
                local fxRecoilTween = TweenService:Create(
                    ActiveFX.PrimaryPart,
                    TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
                    {
                        CFrame = CFrame.lookAt(
                            RT.CFrame.Position + (RT.CFrame.LookVector * -1),
                            TargetRootPartCFrame.Position
                        )
                    }
                )
                VFXMaid:Add(fxRecoilTween)
                fxRecoilTween:Play()
                TweenModelForward(
                    ActiveFX,
                    ActiveFX.PrimaryPart,
                    -1,
                    TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
                )

                local knifeTween =
                    TweenService:Create(Knife, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
                        CFrame = TargetRootPartCFrame * CFrame.Angles(math.rad(0), math.rad(-90), math.rad(0))
                            + Vector3.new(math.random(-4, 4), -1, math.random(-4, 4))
                    })
                VFXMaid:Add(knifeTween)
                knifeTween:Play()
                task.wait(0.2)
                local Impact = VFXCreationForBasicStuff(Meshes.Impact, Knife:GetPivot())
                timeManager:GetParticles():AbsoluteEmit(Impact)
                Knife:Destroy()
            end)
            VFXMaid:Add(threadd)
        end
        task.wait(0.35)
        local returnTween =
            TweenService:Create(RT, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                CFrame = UnitRootPartCFrame
            })
        VFXMaid:Add(returnTween)
        returnTween:Play()
    end)
    VFXMaid:Add(knivesThread)

    task.wait(3.3)
end

return Skill
