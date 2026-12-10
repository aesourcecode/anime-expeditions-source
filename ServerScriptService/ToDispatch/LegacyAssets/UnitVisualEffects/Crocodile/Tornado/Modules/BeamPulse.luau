local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkillVFXUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SkillVFXUtils"))

local BeamPulse = {}

local function faded(sequence: NumberSequence, alpha: number): NumberSequence
    local points = {}
    for i, kp in sequence.Keypoints do
        points[i] = NumberSequenceKeypoint.new(kp.Time, kp.Value + (1 - kp.Value) * alpha, kp.Envelope * (1 - alpha))
    end
    return NumberSequence.new(points)
end

function BeamPulse.Play(params, root: Instance, holdTime: number, fadeTime: number?)
    local timeManager = params.TimeManager
    local task = timeManager.task
    local TweenInfo = timeManager.TweenInfo
    local fade = fadeTime or 0
    local beams = {}

    for _, inst in root:GetDescendants() do
        if inst:IsA("Beam") then
            table.insert(beams, { Object = inst, WasEnabled = inst.Enabled, Transparency = inst.Transparency })
            inst.Enabled = true
        end
    end

    local done = false
    local function restore()
        if done then
            return
        end
        done = true
        for _, entry in beams do
            if entry.Object.Parent then
                entry.Object.Enabled = entry.WasEnabled
                entry.Object.Transparency = entry.Transparency
            end
        end
    end

    task.delay(holdTime, function()
        if done then
            return
        end
        if fade <= 0 then
            restore()
            return
        end

        local tween = SkillVFXUtils:TweenNumber(
            params,
            0,
            1,
            TweenInfo.new(fade, Enum.EasingStyle.Linear),
            function(alpha)
                if done then
                    return
                end
                for _, entry in beams do
                    if entry.Object.Parent then
                        entry.Object.Transparency = faded(entry.Transparency, alpha)
                    end
                end
            end
        )
        tween.Completed:Once(restore)
    end)

    return restore
end

return BeamPulse
