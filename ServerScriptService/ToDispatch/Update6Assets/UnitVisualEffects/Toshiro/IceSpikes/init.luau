const Types = require("@game/ReplicatedStorage/Shared/Types")

const SPIKE_SIZE = Vector3.new(2, 9, 2)
const SPIKE_COLOR = Color3.fromRGB(150, 220, 255)

const Skill = {}

function Skill:Start(_unit: Model, params: Types.SkillParameters)
    for _, spikeCFrame in params.ExtraTargetCFrames or {} do
        const spike = Instance.new("Part")
        spike.Anchored = true
        spike.CanCollide = false
        spike.CanQuery = false
        spike.CanTouch = false
        spike.Material = Enum.Material.Neon
        spike.Color = SPIKE_COLOR
        spike.Size = SPIKE_SIZE
        spike.CFrame = CFrame.new(spikeCFrame.Position)
        spike.Parent = workspace.CurrentCamera
        params.VFXMaid:Add(spike)
    end

    params.TimeManager.task.wait(params.Duration)
end

return Skill
