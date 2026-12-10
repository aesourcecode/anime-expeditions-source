-- Goku spirit barrage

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

    local radius = 4
    local startTime = timeManager.Time
    local unitY = UnitRootPartCFrame.Position.Y
    local flatTarget = Vector3.new(TargetPosition.X, unitY, TargetPosition.Z)
    local flatBack = (UnitRootPartCFrame.Position - TargetPosition) * Vector3.new(1, 0, 1)
    local forward = flatBack.Magnitude > 0 and flatBack.Unit or -UnitRootPartCFrame.LookVector
    local right = forward:Cross(Vector3.yAxis).unit

    local frontOffset = forward * radius

    local backDistance = radius * 0.5
    local sideDistance = radius * 0.866

    local offsets = {
        frontOffset,
        (-forward * backDistance) - (right * sideDistance),
        (-forward * backDistance) + (right * sideDistance)
    }

    local positions = {}

    for _, offset in ipairs(offsets) do
        table.insert(positions, flatTarget + offset)
    end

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

    local animationTrack = timeManager:PlayAnimation(unit, Animations.Skill2, Enum.AnimationPriority.Action, false)
    VFXMaid:GiveTasks(animationTrack)

    local soundInstance = Sounds:FindFirstChildOfClass("Sound")
    if soundInstance then
        local sound = timeManager:PlaySound(unit.PrimaryPart, soundInstance, true)
        VFXMaid:GiveTasks(sound)
    end

    local effects = {
        Meshes.Move2.Hit,
        Meshes.Move2.Hit2,
        Meshes.Move2.KickUp
    }

    local sequence = {
        { 0.733, "tpOut" },
        { 0.95, "tpIn", 1 },

        { 1.317, "hit", 1 },

        { 1.550, "tpOut" },
        { 1.600, "tpIn", 2 },

        { 1.767, "hit", 2 },

        { 1.900, "tpOut" },
        { 1.950, "tpIn", 3 },

        { 2.5, "hit", 3 },

        { 3.017, "tpOut" },
        { 3.25, "tpIdle" }
    }

    local sequenceThread = task.spawn(function()
        for _, event in ipairs(sequence) do
            local timing = event[1]
            local action = event[2]
            local posIndex = event[3]

            while timeManager.Time - startTime < timing do
                task.wait()
            end

            if action == "tpOut" then
                local fx = VFXCreationForBasicStuff(Meshes.Move2.InstantT, unit:GetPivot())

                timeManager:GetParticles():AbsoluteEmit(fx)
            end

            if action == "tpIn" then
                local tpPos = positions[posIndex]

                local lookDir = (flatTarget - tpPos).Unit
                local finalPos = tpPos - (lookDir * 2)
                local cf = CFrame.lookAt(finalPos, flatTarget)

                unit:PivotTo(cf)

                local tpFx = VFXCreationForBasicStuff(Meshes.Move2.InstantT, cf)

                timeManager:GetParticles():AbsoluteEmit(tpFx)
            end

            if action == "hit" then
                local effectMesh = effects[posIndex]

                local Fx = VFXCreationForBasicStuff(effectMesh, unit:GetPivot())

                timeManager:GetParticles():AbsoluteEmit(Fx)
            end

            if action == "tpIdle" then
                unit:PivotTo(UnitRootPartCFrame)

                local tpFx = VFXCreationForBasicStuff(Meshes.Move2.InstantT, UnitRootPartCFrame)

                timeManager:GetParticles():AbsoluteEmit(tpFx)
            end
        end
    end)
    VFXMaid:Add(sequenceThread)

    task.wait(4)
end

return Skill
