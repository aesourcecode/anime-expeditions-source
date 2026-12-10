--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Scatter  -  fills a region with copies of the user's own pieces, as real parts inside a Reactor.
      Scatter.points(width, depth, distance, count, random, inside, share) -> { { x, z }, ... }: up to
        `count` places no two closer than `distance` (Poisson-disk sampling), spread over the whole
        rectangle; `inside(x, z)` keeps them to a shape covering `share` of it
      Scatter.outline(shape, width, depth, hollow) -> inside, share ("Circle", or "Box": nil, 1)
      Scatter.upright(frame, size) -> frame, size: a Region part's box seen from above
      Scatter.fill(reactor, settings) -> placed, problem, wanted: clones the Pieces (else the Reactor's
        own parts) over the Region (else a square around them) into its "Scattered" folder, each set
        on what lies under it; a new Fill replaces the last
      Scatter.clear(reactor) -> removed; also distance, openSide, ensureValue, sequence
    settings: Count, Spacing, Turn, SizeMin, SizeMax, Seed, Shape ("Box" | "Circle" | "Region shape"), Hollow.
    Mutates LIVE user content: parts under the Reactor (the caller holds the undo waypoints). The
    Pieces and the Region are only read.
    Cross-file: the copies react because Reactor/Pieces takes every part under a Reactor, and
    Reactor/init's roughBounds reaches as far as they lie.
]]

local Index = require(script.Parent.Part.Reactor.Index)
local TypeRegistry = require(script.Parent.Part.TypeRegistry)

local Scatter = {}

Scatter.FOLDER = "Scattered"
Scatter.SOURCE = "ScatterSource"
Scatter.REGION = "ScatterRegion"
-- The most pieces one Fill places; the Count row is held to it.
Scatter.MAX_COUNT = 2000

local TRIES = 24
local LEAST_DISTANCE = 0.1
-- A count with room to spare is sampled at this share of the even spacing (about a
-- quarter more places than asked): above 0.8 some seeds come out short, below 0.7 shows
-- gaps.
local SPREAD_SHARE = 0.75
local SPREAD_LIMIT = 4
-- Whole-region tries once no place has room beside it; a thin shape gets more, up to
-- MOST_DARTS.
local DARTS = 40
local MOST_DARTS = 2000
-- Places tried for the first one, which a shape may refuse.
local FIRST_TRIES = 200
-- Rays that measure how much of the Region's box its own outline covers.
local OUTLINE_PROBES = 240
local MOST_HOLLOW = 0.95
-- How far below the Region's top a surface is looked for.
local DROP_REACH = 1000
-- No Region: the filled square's side, in piece distances per square root of the count.
local OPEN_SHARE = 1.5
local LEAST_SCALE = 0.05

-- A source of numbers from 0 to 1 that is the same for the same seed.
function Scatter.sequence(seed)
    local state = math.floor(seed) % 2147483647 + 1
    return function()
        state = (state * 48271 + 11) % 2147483647
        return state / 2147483647
    end
end

local function sample(width, depth, distance, limit, random, inside, share)
    local darts = math.min(math.ceil(DARTS / math.max(share, DARTS / MOST_DARTS)), MOST_DARTS)
    local points = {}
    local cell = distance / math.sqrt(2)
    local columns = math.max(math.ceil(width / cell), 1)
    local rows = math.max(math.ceil(depth / cell), 1)
    local grid = {}
    local active = {}

    local function cellOf(x, z)
        local column = math.clamp(math.floor((x + width / 2) / cell), 0, columns - 1)
        local row = math.clamp(math.floor((z + depth / 2) / cell), 0, rows - 1)
        return column, row
    end
    local function fits(x, z)
        if math.abs(x) > width / 2 or math.abs(z) > depth / 2 then
            return false
        end
        if inside and not inside(x, z) then
            return false
        end
        local column, row = cellOf(x, z)
        for nearColumn = math.max(column - 2, 0), math.min(column + 2, columns - 1) do
            for nearRow = math.max(row - 2, 0), math.min(row + 2, rows - 1) do
                local other = grid[nearColumn * rows + nearRow]
                if other then
                    local offsetX, offsetZ = other.x - x, other.z - z
                    if offsetX * offsetX + offsetZ * offsetZ < distance * distance then
                        return false
                    end
                end
            end
        end
        return true
    end
    local function add(x, z)
        local point = { x = x, z = z }
        local column, row = cellOf(x, z)
        grid[column * rows + row] = point
        table.insert(points, point)
        table.insert(active, point)
    end
    -- Anywhere in the region: gaps between far-apart pieces are out of reach of any one
    -- piece's ring.
    local function dart()
        for _ = 1, darts do
            local x, z = (random() - 0.5) * width, (random() - 0.5) * depth
            if fits(x, z) then
                add(x, z)
                return true
            end
        end
        return false
    end

    for _ = 1, FIRST_TRIES do
        local x, z = (random() - 0.5) * width, (random() - 0.5) * depth
        if fits(x, z) then
            add(x, z)
            break
        end
    end
    if #points == 0 then
        return points
    end
    while #points < limit do
        if #active == 0 then
            if not dart() then
                break
            end
        else
            local pick = math.floor(random() * #active) + 1
            local from = active[pick]
            local placed = false
            for _ = 1, TRIES do
                local angle = random() * math.pi * 2
                local reach = distance * (1 + random())
                local x, z = from.x + math.cos(angle) * reach, from.z + math.sin(angle) * reach
                if fits(x, z) then
                    add(x, z)
                    placed = true
                    break
                end
            end
            if not placed then
                active[pick] = active[#active]
                active[#active] = nil
            end
        end
    end
    return points
end

function Scatter.points(width, depth, distance, count, random, inside, share)
    if count < 1 or width <= 0 or depth <= 0 or (share ~= nil and share <= 0) then
        return {}
    end
    distance = math.max(distance, LEAST_DISTANCE)
    local spread = math.max(distance, SPREAD_SHARE * math.sqrt(width * depth * (share or 1) / count))
    local points = sample(width, depth, spread, count * SPREAD_LIMIT, random, inside, share or 1)

    -- More than asked: keep an even draw of them.
    if #points > count then
        for index = #points, 2, -1 do
            local swap = math.floor(random() * index) + 1
            points[index], points[swap] = points[swap], points[index]
        end
        for index = #points, count + 1, -1 do
            points[index] = nil
        end
    end
    return points
end

function Scatter.outline(shape, width, depth, hollow)
    if shape ~= "Circle" then
        return nil, 1
    end
    local inner = math.clamp(hollow or 0, 0, MOST_HOLLOW)
    local function inside(x, z)
        local along = x / (width / 2)
        local across = z / (depth / 2)
        local radius = math.sqrt(along * along + across * across)
        return radius <= 1 and radius >= inner
    end
    return inside, math.pi / 4 * (1 - inner * inner)
end

-- Centre to centre: the clear ground plus the widest a piece can be, so Spacing 0 lets
-- pieces touch.
function Scatter.distance(spacing, span)
    return math.max(spacing, 0) + math.max(span, 0)
end

function Scatter.openSide(distance, count)
    return OPEN_SHARE * math.max(distance, LEAST_DISTANCE) * math.sqrt(math.max(count, 1))
end

function Scatter.upright(frame, size)
    local axes = {
        { direction = frame.XVector, length = size.X },
        { direction = frame.YVector, length = size.Y },
        { direction = frame.ZVector, length = size.Z }
    }
    local tallest = 1
    for index = 2, 3 do
        if math.abs(axes[index].direction.Y) > math.abs(axes[tallest].direction.Y) then
            tallest = index
        end
    end
    -- The two that are left, in X, Y, Z order: the first gives the footprint its heading.
    local first = axes[tallest % 3 + 1]
    local second = axes[(tallest + 1) % 3 + 1]
    if tallest == 2 then
        first, second = axes[1], axes[3]
    end
    local heading = Vector3.new(first.direction.X, 0, first.direction.Z)
    if heading.Magnitude < 1e-4 then
        heading = Vector3.new(1, 0, 0)
    end
    local upright = CFrame.fromMatrix(frame.Position, heading.Unit, Vector3.new(0, 1, 0))
    return upright, Vector3.new(first.length, axes[tallest].length, second.length)
end

local function valueOf(reactor, name)
    local holder = reactor:FindFirstChild(name)
    if holder and holder:IsA("ObjectValue") then
        return holder.Value
    end
    return nil
end

function Scatter.ensureValue(reactor, name)
    local holder = reactor:FindFirstChild(name)
    if not holder or not holder:IsA("ObjectValue") then
        holder = Instance.new("ObjectValue")
        holder.Name = name
        holder.Parent = reactor
    end
    return holder
end

function Scatter.source(reactor)
    return valueOf(reactor, Scatter.SOURCE)
end

function Scatter.region(reactor)
    return valueOf(reactor, Scatter.REGION)
end

-- The picked part or model, or the parts and models directly in a picked folder.
local function variantsOf(source)
    if source:IsA("BasePart") then
        return { source }
    end
    local variants = {}
    for _, child in ipairs(source:GetChildren()) do
        if child:IsA("BasePart") or child:IsA("Model") then
            table.insert(variants, child)
        end
    end
    if #variants == 0 and source:IsA("Model") then
        return { source }
    end
    return variants
end

-- No Pieces: the Reactor's part itself, or what lies directly in its Model.
local function ownVariants(reactor)
    if reactor:IsA("BasePart") then
        return { reactor }
    end
    local variants = {}
    for _, child in ipairs(reactor:GetChildren()) do
        if (child:IsA("BasePart") or child:IsA("Model")) and not child:GetAttribute("Transformed") then
            table.insert(variants, child)
        end
    end
    return variants
end

local function sizeOf(variant)
    if variant:IsA("Model") then
        local _, size = variant:GetBoundingBox()
        return size
    end
    return variant.Size
end

local function frameOf(variant)
    if variant:IsA("Model") then
        return variant:GetPivot()
    end
    return variant.CFrame
end

-- How wide a piece of `size` can be on the ground, whichever way it is turned.
local function spanOf(size, turn)
    if turn == "Any way" then
        return size.Magnitude
    end
    return math.sqrt(size.X * size.X + size.Z * size.Z)
end

-- How far a turned box of `size` reaches upward from its centre.
local function riseOf(rotation, size)
    return (
        math.abs(rotation.XVector.Y) * size.X
        + math.abs(rotation.YVector.Y) * size.Y
        + math.abs(rotation.ZVector.Y) * size.Z
    ) / 2
end

-- The world box around the Reactor's own parts (not the scattered ones), or nil.
local function ownBox(reactor)
    local scattered = reactor:FindFirstChild(Scatter.FOLDER)
    local parts = reactor:GetDescendants()
    table.insert(parts, reactor)
    local low, high = nil, nil
    for _, part in ipairs(parts) do
        if part:IsA("BasePart") and not (scattered and part:IsDescendantOf(scattered)) then
            local frame, size = part.CFrame, part.Size
            local half = Vector3.new(
                math.abs(frame.XVector.X) * size.X
                    + math.abs(frame.YVector.X) * size.Y
                    + math.abs(frame.ZVector.X) * size.Z,
                math.abs(frame.XVector.Y) * size.X
                    + math.abs(frame.YVector.Y) * size.Y
                    + math.abs(frame.ZVector.Y) * size.Z,
                math.abs(frame.XVector.Z) * size.X
                    + math.abs(frame.YVector.Z) * size.Y
                    + math.abs(frame.ZVector.Z) * size.Z
            ) / 2
            low = (low or frame.Position - half):Min(frame.Position - half)
            high = (high or frame.Position + half):Max(frame.Position + half)
        end
    end
    return low, high
end

-- No Region: a `side`-wide square around the Reactor's parts, up to the nearest ceiling
-- or half its width, so pieces find rising ground and stay under a roof.
local function openRegion(reactor, side, params)
    local low, high = ownBox(reactor)
    if not low then
        return nil
    end
    local centre = (low + high) / 2
    local top = high.Y + side / 2
    local ceiling = workspace:Raycast(Vector3.new(centre.X, high.Y, centre.Z), Vector3.new(0, side / 2, 0), params)
    if ceiling then
        top = math.max(ceiling.Position.Y - LEAST_DISTANCE, high.Y)
    end
    return {
        frame = CFrame.new(centre.X, (low.Y + top) / 2, centre.Z),
        size = Vector3.new(side, top - low.Y, side)
    }
end

-- The Region part's outline from above: a ray down through the box at x, z meets the part
-- or not. Returns inside, share (measured with rays too).
local function regionOutline(part, frame, size, width, depth, random)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { part }
    local reach = Vector3.new(0, -(size.Y + 2), 0)
    local function inside(x, z)
        return workspace:Raycast(frame * Vector3.new(x, size.Y / 2 + 1, z), reach, params) ~= nil
    end
    local met = 0
    for _ = 1, OUTLINE_PROBES do
        if inside((random() - 0.5) * width, (random() - 0.5) * depth) then
            met += 1
        end
    end
    return inside, met / OUTLINE_PROBES
end

-- An ordinary part: a copied Reactor loses its marks, settings and field.
local function plainCopy(variant)
    local copy = variant:Clone()
    if not copy then
        return nil
    end
    if copy:GetAttribute("IsReactor") then
        Index.unmark(copy)
        for _, name in ipairs({ TypeRegistry.CONFIG_NAME, Scatter.FOLDER, Scatter.SOURCE, Scatter.REGION }) do
            local child = copy:FindFirstChild(name)
            if child then
                child:Destroy()
            end
        end
    end
    return copy
end

local function placeCopy(variant, ground, rotation, scale, folder)
    local copy = plainCopy(variant)
    if not copy then
        return false
    end
    if copy:IsA("Model") then
        copy:ScaleTo(copy:GetScale() * scale)
        copy:PivotTo(CFrame.new(ground) * rotation)
        -- A model's pivot may be anywhere: its box is set over the place, underside on
        -- the ground.
        local boxFrame, boxSize = copy:GetBoundingBox()
        local lowest = boxFrame.Position.Y - riseOf(boxFrame, boxSize)
        copy:PivotTo(
            copy:GetPivot()
                + Vector3.new(ground.X - boxFrame.Position.X, ground.Y - lowest, ground.Z - boxFrame.Position.Z)
        )
        for _, descendant in ipairs(copy:GetDescendants()) do
            if descendant:IsA("BasePart") then
                descendant.Anchored = true
            end
        end
    else
        copy.Size = variant.Size * scale
        copy.CFrame = CFrame.new(ground + Vector3.new(0, riseOf(rotation, copy.Size), 0)) * rotation
        copy.Anchored = true
    end
    copy.Parent = folder
    return true
end

function Scatter.fill(reactor, settings)
    if not (reactor:IsA("Model") or reactor:IsA("BasePart")) then
        return 0, "Not a Reactor", 0
    end
    local source = Scatter.source(reactor)
    local variants = nil
    if source then
        variants = variantsOf(source)
    else
        variants = ownVariants(reactor)
    end
    if #variants == 0 then
        return 0, "Pick Pieces", 0
    end
    local picked = Scatter.region(reactor)
    if picked and not picked:IsA("BasePart") then
        return 0, "Needs a part", 0
    end

    local wanted = math.clamp(math.floor(settings.Count), 0, Scatter.MAX_COUNT)
    local smallest = math.max(math.min(settings.SizeMin, settings.SizeMax), LEAST_SCALE)
    local largest = math.max(settings.SizeMin, settings.SizeMax, LEAST_SCALE)
    local span = 0
    for _, variant in ipairs(variants) do
        span = math.max(span, spanOf(sizeOf(variant), settings.Turn) * largest)
    end
    local distance = Scatter.distance(settings.Spacing, span)

    -- Pieces settle on what would carry them in a play: not the Reactor, the Region, the
    -- Pieces or the camera's unsaved content (stand-ins, previews), and nothing a part
    -- passes through.
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.RespectCanCollide = true
    local left = { reactor, workspace.CurrentCamera }
    if source then
        table.insert(left, source)
    end
    if picked then
        table.insert(left, picked)
    end
    params.FilterDescendantsInstances = left

    -- With no Region the Reactor's own outline is no shape to fill: the square it is.
    local shape = settings.Shape
    if shape == "Region shape" and not picked then
        shape = "Box"
    end
    if shape == "Region shape" and not picked.CanQuery then
        return 0, "CanQuery?", wanted
    end

    local region = nil
    if picked then
        local frame, size = Scatter.upright(picked.CFrame, picked.Size)
        region = { frame = frame, size = size }
    else
        -- A circle covers less of its square than the square does: wider, so the count
        -- still fits.
        local _, covered = Scatter.outline(shape, 1, 1, settings.Hollow)
        region = openRegion(reactor, Scatter.openSide(distance, wanted) / math.sqrt(covered) + span, params)
    end
    if not region then
        return 0, "Pick a Region", wanted
    end

    -- Places keep half a piece's width from the edge, so no piece hangs over it.
    local random = Scatter.sequence(settings.Seed)
    local width = math.max(region.size.X - span, LEAST_DISTANCE)
    local depth = math.max(region.size.Z - span, LEAST_DISTANCE)
    local inside, share = nil, 1
    if shape == "Region shape" then
        inside, share = regionOutline(picked, region.frame, region.size, width, depth, random)
    else
        inside, share = Scatter.outline(shape, width, depth, settings.Hollow)
    end
    local points = Scatter.points(width, depth, distance, wanted, random, inside, share)

    Scatter.clear(reactor)
    local folder = Instance.new("Folder")
    folder.Name = Scatter.FOLDER
    folder.Parent = reactor

    local placed = 0
    for _, point in ipairs(points) do
        local variant = variants[math.floor(random() * #variants) + 1]
        local scale = smallest + (largest - smallest) * random()
        -- Upright keeps a piece as it was built and turns it about the vertical.
        local rotation = CFrame.Angles(0, random() * math.pi * 2, 0) * frameOf(variant).Rotation
        if settings.Turn == "Any way" then
            rotation = CFrame.Angles(random() * math.pi * 2, random() * math.pi * 2, random() * math.pi * 2)
        end
        local top = region.frame * Vector3.new(point.x, region.size.Y / 2, point.z)
        local ground = top - Vector3.new(0, region.size.Y, 0)
        local hit = workspace:Raycast(top, Vector3.new(0, -DROP_REACH, 0), params)
        if hit then
            ground = hit.Position
        end
        if placeCopy(variant, ground, rotation, scale, folder) then
            placed += 1
        end
    end
    return placed, nil, wanted
end

function Scatter.clear(reactor)
    local folder = reactor:FindFirstChild(Scatter.FOLDER)
    if not folder then
        return 0
    end
    local removed = #folder:GetChildren()
    -- Taken out, not destroyed: Studio's undo gives back only what was not destroyed.
    folder.Parent = nil
    return removed
end

return Scatter
