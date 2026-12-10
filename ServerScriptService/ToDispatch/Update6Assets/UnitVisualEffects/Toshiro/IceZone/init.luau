const Types = require("@game/ReplicatedStorage/Shared/Types")

const EDGE_THICKNESS = 0.5
const EDGE_COLOR = Color3.fromRGB(150, 220, 255)
const EDGE_TRANSPARENCY = 0.3

const Skill = {}

function Skill:Start(_unit: Model, params: Types.SkillParameters)
    const corners = params.ExtraTargetCFrames or {}

    for index, corner in corners do
        const from = corner.Position
        const to = corners[index % #corners + 1].Position

        const edge = Instance.new("Part")
        edge.Anchored = true
        edge.CanCollide = false
        edge.CanQuery = false
        edge.CanTouch = false
        edge.Material = Enum.Material.Neon
        edge.Color = EDGE_COLOR
        edge.Transparency = EDGE_TRANSPARENCY
        edge.Size = Vector3.new(EDGE_THICKNESS, EDGE_THICKNESS, (to - from).Magnitude)
        edge.CFrame = CFrame.lookAt((from + to) / 2, to)
        edge.Parent = workspace.CurrentCamera
        params.VFXMaid:Add(edge)
    end

    params.TimeManager.task.wait(params.Duration)
end

return Skill
