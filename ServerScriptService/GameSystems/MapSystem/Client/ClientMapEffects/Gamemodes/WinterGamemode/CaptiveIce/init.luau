local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.WinterRules)

--[[
The ice around captives and blizzard-frozen units. The mesh is a pillar with a wide base,
so it's sized from the model's own bounds: wide enough that the pillar, not just the base,
covers the model, and tall enough to reach over its head. Works for any model size.
]]

local CaptiveIce = {}

const TEMPLATE = script.Ice

-- Bounds of the visible parts, in a frame that sits at the model's pivot and only turns
-- around Y, so a tilted root doesn't tip the ice over
local function getBounds(model: Model): (CFrame, Vector3, Vector3)
    local pivot = model:GetPivot()
    local look = pivot.LookVector * Vector3.new(1, 0, 1)
    local frame = if look.Magnitude > 1e-3 then CFrame.lookAlong(pivot.Position, look) else CFrame.new(pivot.Position)

    local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
    for _, part in model:GetDescendants() do
        if not part:IsA("BasePart") or part.Transparency >= 1 then
            continue
        end
        local half = part.Size / 2
        for _, corner in
            {
                Vector3.new(1, 1, 1),
                Vector3.new(1, 1, -1),
                Vector3.new(1, -1, 1),
                Vector3.new(1, -1, -1),
                Vector3.new(-1, 1, 1),
                Vector3.new(-1, 1, -1),
                Vector3.new(-1, -1, 1),
                Vector3.new(-1, -1, -1)
            }
        do
            local point = frame:PointToObjectSpace(part.CFrame:PointToWorldSpace(half * corner))
            low, high = low:Min(point), high:Max(point)
        end
    end

    if low.X == math.huge then
        local cframe, size = model:GetBoundingBox()
        local center = frame:PointToObjectSpace(cframe.Position)
        return frame, center - size / 2, center + size / 2
    end
    return frame, low, high
end

-- Size and place the ice so it covers the model
function CaptiveIce.Fit(ice: BasePart, model: Model)
    local config = Rules.Captives.Ice
    local frame, low, high = getBounds(model)
    local size = high - low
    local center = (low + high) / 2

    local height = (size.Y + config.Padding) / config.PillarHeight + config.Sink
    -- Wings and big weapons can poke out rather than turn the ice into a wide slab
    local maxWidth = height * config.MaxWidth
    local x = math.min((size.X + config.Padding * 2) / config.PillarWidth, maxWidth)
    local z = math.min((size.Z + config.Padding * 2) / config.PillarWidth, maxWidth)
    -- Keeps thin models from getting a flat sheet of ice
    local minDepth = math.max(x, z) * config.MinDepth

    ice.Size = Vector3.new(math.max(x, minDepth), height, math.max(z, minDepth))
    ice.CFrame = frame * CFrame.new(center.X, low.Y - config.Sink + height / 2, center.Z)
end

-- Returns a function that removes it again
function CaptiveIce.Encase(model: Model): () -> ()
    local ice = TEMPLATE:Clone()
    CaptiveIce.Fit(ice, model)

    -- Welded to the root so it follows the model if it moves
    local root = model.PrimaryPart
    if root then
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = root
        weld.Part1 = ice
        weld.Parent = ice
        ice.Anchored = false
    end
    ice.Name = `{model.Name}Ice`
    ice.Parent = workspace

    local connection = model.Destroying:Connect(function()
        ice:Destroy()
    end)
    return function()
        connection:Disconnect()
        ice:Destroy()
    end
end

return CaptiveIce
