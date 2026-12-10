local AvatarAnchor = {}

function AvatarAnchor.Normalize(model: Model)
    local root = model:FindFirstChild("HumanoidRootPart")
    if root and root:IsA("BasePart") then
        root.PivotOffset = CFrame.identity
        model.PrimaryPart = root
    end
end

-- Resolve body and cosmetic rigs from their joint rest offsets. Animated transforms must
-- not change camera fitting between visits to the same asset.
function AvatarAnchor.RestFrames(model: Model?): { [BasePart]: CFrame }
    local root = model and model:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        return {}
    end
    local frames = { [root] = CFrame.identity }
    local connections = {}
    for _, joint in model:GetDescendants() do
        if
            not joint:IsA("JointInstance")
            or not joint.Part0
            or not joint.Part1
            or not joint.Part0:IsDescendantOf(model)
            or not joint.Part1:IsDescendantOf(model)
        then
            continue
        end
        local offset = joint.C0 * joint.C1:Inverse()
        connections[joint.Part0] = connections[joint.Part0] or {}
        connections[joint.Part1] = connections[joint.Part1] or {}
        table.insert(connections[joint.Part0], { Part = joint.Part1, Offset = offset })
        table.insert(connections[joint.Part1], { Part = joint.Part0, Offset = offset:Inverse() })
    end
    local queue = { root }
    local index = 1
    while index <= #queue do
        local parent = queue[index]
        for _, edge in connections[parent] or {} do
            if not frames[edge.Part] then
                frames[edge.Part] = frames[parent] * edge.Offset
                table.insert(queue, edge.Part)
            end
        end
        index += 1
    end
    return frames
end

-- Body-only rest bounds keep accessories, mounts, and emote partners from changing the
-- avatar's floor anchor.
function AvatarAnchor.BodyBounds(model: Model?): (Vector3, Vector3)
    local transforms = AvatarAnchor.RestFrames(model)
    if next(transforms) == nil then
        return Vector3.new(-2, -3, -1), Vector3.new(2, 3, 1)
    end
    local minimum = Vector3.new(math.huge, math.huge, math.huge)
    local maximum = -minimum
    for part, transform in transforms do
        if part.Parent ~= model then
            continue
        end
        for _, x in { -0.5, 0.5 } do
            for _, y in { -0.5, 0.5 } do
                for _, z in { -0.5, 0.5 } do
                    local corner = transform * (part.Size * Vector3.new(x, y, z))
                    minimum = minimum:Min(corner)
                    maximum = maximum:Max(corner)
                end
            end
        end
    end
    return minimum, maximum
end

return AvatarAnchor
