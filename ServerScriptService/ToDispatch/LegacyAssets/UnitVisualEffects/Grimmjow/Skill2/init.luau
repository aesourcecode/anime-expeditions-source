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
    local SavedDirection = RT.CFrame.LookVector

    local function VFXCreationForBasicStuff(TheFX, CFrameset, Parent)
        local Part = TheFX:Clone()
        Part:PivotTo(CFrameset)
        if Parent then
            Part.Parent = Parent
        else
            Part.Parent = EffectsFolder
        end
        VFXMaid:AddVFX(Part)
        return Part
    end

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action3, false)
    local sound = timeManager:PlaySound(unit.PrimaryPart, Sounds:FindFirstChildOfClass("Sound"))
    VFXMaid:GiveTasks(animationTrack, sound)

    local mainf = VFXCreationForBasicStuff(Meshes.atk2, UnitRootPartCFrame)
    timeManager:Emit(mainf)

    task.wait(0.5)
    local bluemitbeam = Meshes.Emitbluebeam:Clone()
    bluemitbeam.Parent = unit:FindFirstChild("Right Arm")
    timeManager:Emit(bluemitbeam)
    VFXMaid:AddVFX(bluemitbeam)

    local Trail = VFXCreationForBasicStuff(Meshes.Trail, UnitRootPartCFrame * CFrame.new(0.171, 0.234, -1.464))
    local EmitVFX = VFXCreationForBasicStuff(Meshes.emit1, UnitRootPartCFrame)
    timeManager:Emit(EmitVFX)

    local Trail1 = VFXCreationForBasicStuff(Meshes.Trail1, UnitRootPartCFrame * CFrame.new(0.171, 0.234, -1.464))
    TweenService:Create(Trail1, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
        Position = Trail1.Position + Vector3.new(0, 6, 0),
        Orientation = Vector3.new(0, 500, 0)
    }):Play()

    task.wait(2.1)
    timeManager:ToggleParticles(Trail.Star, false)

    task.wait(0.15)
    local Dash = VFXCreationForBasicStuff(Meshes.emitdash, UnitRootPartCFrame)
    timeManager:Emit(Dash)

    local travelTime, zigZagAmount, zigZagWidth = 0.3, 4, 7
    local startPos = RT.Position
    local dirUnit = RT.CFrame.LookVector
    local rightVector = RT.CFrame.RightVector
    local endPos = startPos + (dirUnit * 65)

    local startTime = timeManager.Time
    local connection

    connection = RunService.Heartbeat:Connect(function()
        local alpha = math.min((timeManager.Time - startTime) / travelTime, 1)

        if alpha >= 1 then
            connection:Disconnect()
            Trail.CFrame = CFrame.lookAt(endPos, endPos + dirUnit)
            timeManager:ToggleParticles(Trail, false)
            timeManager:Debris(Trail, 3)

            local aa = Meshes.atk2:FindFirstChild("aa")
            if aa then
                local EmitVFX = VFXCreationForBasicStuff(Meshes.aa, Trail.CFrame)
                timeManager:Emit(EmitVFX)
            end
            return
        end

        local t = alpha * zigZagAmount
        local sign = (math.floor(t) % 2 == 0) and 1 or -1
        local offset = (1 - math.abs((t % 1) * 2 - 1)) * zigZagWidth * sign

        local finalPos = startPos:Lerp(endPos, alpha) + (rightVector * offset)
        Trail.CFrame = CFrame.lookAt(finalPos, finalPos + dirUnit)
    end)

    VFXMaid:AddVFX(connection)
end

return Skill
