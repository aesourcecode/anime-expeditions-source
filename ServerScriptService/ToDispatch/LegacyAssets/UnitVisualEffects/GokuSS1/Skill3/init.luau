-- Goku spirit burst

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

    local startTime = timeManager.Time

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill3, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local unitY = UnitRootPartCFrame.Position.Y
    local flatTarget = Vector3.new(TargetPosition.X, unitY, TargetPosition.Z)
    local locations = {
        [1] = UnitRootPartCFrame.Position + Vector3.new(0, 12, 2),
        [2] = flatTarget,
        [3] = UnitRootPartCFrame.Position
    }

    local sequence = {
        { 0.783, "tpOut" },
        { 0.800, "tpIn", 1, Vector3.new(0, 2, 0) },

        { 1.633, "tpOut", nil, Vector3.new(0, 1, 0) },
        { 1.667, "tpIn", 2, Vector3.new(0, 0.5, 0) },

        { 2.000, "hit" },

        { 4.100, "tpOut" },
        { 4.150, "tpIn", 3 }
    }

    local sequenceThread = task.spawn(function()
        for _, event in ipairs(sequence) do
            local timing = event[1]
            local action = event[2]
            local location = event[3]
            local vfxOffset = event[4]

            while timeManager.Time - startTime < timing do
                task.wait()
            end

            if action == "tpOut" then
                local tpFx = VFXCreationForBasicStuff(Meshes.Move3.FlashStep, unit:GetPivot())

                timeManager:GetParticles():AbsoluteEmit(tpFx)
            end

            if action == "tpIn" then
                local cf

                if location == 1 then
                    local tpPos = locations[1]

                    cf = CFrame.lookAt(tpPos, TargetPosition)
                elseif location == 2 then
                    local offset = Vector3.new(0, 0, -7)
                    cf = CFrame.lookAt(flatTarget + offset, flatTarget)
                elseif location == 3 then
                    cf = UnitRootPartCFrame
                end

                unit:PivotTo(cf)

                local fxCF = cf

                if vfxOffset then
                    fxCF = cf * CFrame.new(vfxOffset)
                end

                local tpFx = VFXCreationForBasicStuff(Meshes.Move3.FlashStep, fxCF)

                timeManager:GetParticles():AbsoluteEmit(tpFx)
            end

            if action == "hit" then
                local beam =
                    VFXCreationForBasicStuff(Meshes.Move3.SpiritBurst, unit:GetPivot() * CFrame.new(0, 0, -7.2))

                timeManager:GetParticles():AbsoluteEmit(beam)
            end
        end
    end)
    VFXMaid:Add(sequenceThread)

    task.wait(4.9)
end

return Skill

-- 0.767, 0.817, 1.567, 1,750, 2.000, 4.050, 4.150
