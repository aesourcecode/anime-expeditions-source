local Framing = {}

export type Options = {
    Zoom: number?,
    FocusOffset: Vector3?, -- Fractions of the reference subject's height, in camera space.
    BodyFill: number?,
    Headroom: number?
}

export type Snapshot = {
    Points: { Vector3 },
    Profile: string,
    Options: Options
}

local BodyParts = {
    Head = true,
    Torso = true,
    UpperTorso = true,
    LowerTorso = true,
    ["Left Arm"] = true,
    ["Right Arm"] = true,
    ["Left Leg"] = true,
    ["Right Leg"] = true,
    LeftUpperArm = true,
    RightUpperArm = true,
    LeftLowerArm = true,
    RightLowerArm = true,
    LeftHand = true,
    RightHand = true,
    LeftUpperLeg = true,
    RightUpperLeg = true,
    LeftLowerLeg = true,
    RightLowerLeg = true,
    LeftFoot = true,
    RightFoot = true
}

local function characterRig(model: Model): Model?
    local function isRig(candidate)
        return candidate:FindFirstChild("Head")
            and (candidate:FindFirstChild("Torso") or candidate:FindFirstChild("UpperTorso"))
            and (candidate:FindFirstChild("Left Leg") or candidate:FindFirstChild("LeftUpperLeg"))
    end
    if isRig(model) then
        return model
    end
    for _, child in model:GetDescendants() do
        if child:IsA("Model") and isRig(child) then
            return child
        end
    end
    return nil
end

local function appendCorners(points: { Vector3 }, part: BasePart)
    for x = -1, 1, 2 do
        for y = -1, 1, 2 do
            for z = -1, 1, 2 do
                table.insert(points, part.CFrame:PointToWorldSpace(part.Size * Vector3.new(x, y, z) / 2))
            end
        end
    end
end

function Framing.Capture(
    model: Model,
    assetType: string?,
    subType: string?,
    options: Options?,
    viewportOffset: CFrame?
): Snapshot
    local points = {}
    local rig = characterRig(model)
    local profile = "Object"

    if rig and (assetType == "Unit" or assetType == "Skin" or assetType == "Emote") then
        profile = if assetType == "Emote" then "Emote" else "Character"
        -- Skin rig parts are intentionally invisible. They provide the same body
        -- reference as the player avatar, without including swords, wings or VFX.
        for _, part in rig:GetChildren() do
            if part:IsA("BasePart") and BodyParts[part.Name] then
                appendCorners(points, part)
            end
        end
    elseif rig and assetType == "Accessory" and subType == "Hat" then
        -- Worn hat representations use the head region, not the whole avatar.
        local head = rig:FindFirstChild("Head") :: BasePart
        appendCorners(points, head)
        for _, part in model:GetDescendants() do
            if part:IsA("BasePart") and part.Transparency < 1 and not BodyParts[part.Name] then
                local position = head.CFrame:PointToObjectSpace(part.Position)
                if position.Y >= -head.Size.Y and position.Magnitude <= head.Size.Magnitude * 2 then
                    appendCorners(points, part)
                end
            end
        end
    else
        -- Standalone hats, wings, mounts and non-humanoid skins fit their actual visible
        -- product. Invisible bases and hitboxes never determine the zoom.
        for _, part in model:GetDescendants() do
            if part:IsA("BasePart") and part.Transparency < 1 then
                appendCorners(points, part)
            end
        end
    end

    -- ModelDisplay has already applied ViewportOffset. Measure the neutral position so
    -- fitting does not cancel an authored animation correction. Keep its rotation: that
    -- is the intended viewing angle for this model.
    local translation = if viewportOffset then viewportOffset.Position else Vector3.zero
    for index, point in points do
        points[index] = point - translation
    end
    return { Points = points, Profile = profile, Options = table.clone(options or {}) }
end

function Framing.Camera(
    snapshot: Snapshot?,
    original: CFrame,
    fieldOfView: number,
    size: Vector2,
    featured: boolean?,
    intro: number?
): CFrame
    if not snapshot or #snapshot.Points == 0 or size.X <= 0 or size.Y <= 0 then
        return original
    end
    local rotation = original.Rotation
    local points = {}
    local minimum = Vector3.new(math.huge, math.huge, math.huge)
    local maximum = Vector3.new(-math.huge, -math.huge, -math.huge)
    for _, corner in snapshot.Points do
        local point = rotation:PointToObjectSpace(corner)
        table.insert(points, point)
        minimum = minimum:Min(point)
        maximum = maximum:Max(point)
    end

    local options = snapshot.Options
    local height = math.max(maximum.Y - minimum.Y, 0.01)
    local center = (minimum + maximum) / 2
    local halfVertical = math.tan(math.rad(math.clamp(fieldOfView, 1, 120)) / 2)
    local halfHorizontal = halfVertical * size.X / size.Y
    local zoom = math.clamp(options.Zoom or 1, 0.25, 3)
    local distance
    local focus = center
    if snapshot.Profile == "Character" or snapshot.Profile == "Emote" then
        local fill = options.BodyFill or (if featured then 1.28 else 1.38)
        if snapshot.Profile == "Emote" then
            fill *= 0.9 -- Reserve a little movement room while keeping the avatar prominent.
        end
        distance = maximum.Z
            + math.max(
                height / (2 * halfVertical * fill * zoom),
                (maximum.X - minimum.X) / (2 * halfHorizontal * 1.7 * zoom)
            )
        local headroom = options.Headroom or (if snapshot.Profile == "Emote" then 0.22 else 0.19)
        focus = Vector3.new(center.X, maximum.Y + height * headroom - (distance - center.Z) * halfVertical, center.Z)
    else
        local fill = (if featured then 1.04 else 1.1) * zoom
        distance = maximum.Z + 0.1
        for _, point in points do
            distance = math.max(
                distance,
                point.Z + math.abs(point.X - center.X) / (halfHorizontal * fill),
                point.Z + math.abs(point.Y - center.Y) / (halfVertical * fill)
            )
        end
    end

    -- Preserve the native entrance without letting its animated pose change the fit.
    local introDistance = (distance - center.Z) * (1 + (1 - math.clamp(intro or 1, 0, 1)) * 0.5)
    local offset = (options.FocusOffset or Vector3.zero) * height
    return rotation * CFrame.new(focus.X + offset.X, focus.Y + offset.Y, center.Z + introDistance + offset.Z)
end

return Framing
