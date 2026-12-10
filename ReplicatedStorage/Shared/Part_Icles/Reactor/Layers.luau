--[[
    Layers  -  plain blocks of a Reactor that lie on each other crack as ONE ground: a grass
    slab on the block of earth under it. Every piece of such ground is all of it that lies
    nearest one point of the crack: a fragment of each layer the point's cell passes through,
    moved as one piece.

    The engine cuts a part by the cells of ALL the points it is given, those outside the part
    included (measured in Studio, 2026-10-13: a slab cut around 16 points lying in the block
    under it gave 16 fragments whose outlines met that block's to 0.000 studs). So each layer
    is cut around the very same points, and the fragments of one point, told by their Index,
    are one piece. A patch's template is first cut into its layers' slabs by the engine, a
    plane a border, because a fragment keeps the CFrame of what it was cut from: every slab,
    and everything cut from it now or later, has the patch's own frame.

    A stacked ground is { part, frame, size, axis, layers }: frame and size are the box around
    all its layers, in the first block's own turn; axis is the box's own axis the layers lie
    along; layers, in their order along it, are { part, low, high, aligned, slice }: low and
    high along the axis, from the box's middle; aligned when the part is turned as the box is
    (a Texture is carried from such a part alone); slice the layer's own share of the box as a
    ground of its own, for Reactor/GroundDisplay ({ part, frame, size, plain }).
    Stacked: of one footprint, face on face, turned alike but for quarter turns. Blocks that
    only overlap in part crack each on its own, as every block did before.

    A skin is a layer of another kind: a thin part that is no plain block (a mesh part, a
    union: grass over a baseplate) lying flush on an end of a block or of a stack, whatever
    its outline. Its layer has `skin = true`; the ground keeps the blocks' footprint, so what
    of a skin hangs over it is never opened. A skin's share of a patch is what the engine
    finds of the skin inside that share (Reactor/LayerCuts), and what is intact of it is
    drawn by Reactor/SkinDisplay, never as boxes.

    Layers.grounds(parts, others) -> grounds, skins
        The plain blocks of a Reactor as its grounds: a block in no stack and under no skin is
        { part, frame, size }. others: the parts that may be skins, or nil; skins: those that
        are, as a set.
    Layers.inPatch(ground, centre, size) -> shares
        The layers' shares of a patch, a box of that centre and size in the ground's space:
        { { index, offset, size, skin } }, offset from the patch's middle, skin the layer's
        part when it is a skin. A job's `layers`.
    Layers.clip(ground, layer, rectangles, face) -> rectangles
        Rectangles of the ground's face `face` as rectangles of that layer's slice.
    The cut itself is Reactor/LayerCuts.

    Maths only: the parts' CFrame and Size are read and nothing else.
]]

local Sites = require(script.Parent.Sites)

-- Two faces this near lie on each other; two lengths this near are the same.
local FLUSH = 0.05
-- An axis counts as another's when it lies along it this nearly (about a degree).
local SQUARE = 0.9998
-- A share of a patch thinner than this is none.
local THIN = 0.01
-- Stacks are looked for among this many blocks at most: every pair is tried.
local MOST_BLOCKS = 400
-- A skin is no thicker than this share of its own narrower side, and covers at least this
-- share of the face it lies on.
local SKIN_THIN = 0.2
local SKIN_COVER = 0.25
local AXES = { "X", "Y", "Z" }

local Layers = {}

local function along(axis, value)
    if axis == "X" then
        return Vector3.new(value, 0, 0)
    elseif axis == "Y" then
        return Vector3.new(0, value, 0)
    end
    return Vector3.new(0, 0, value)
end

local function withAxis(vector, axis, value)
    if axis == "X" then
        return Vector3.new(value, vector.Y, vector.Z)
    elseif axis == "Y" then
        return Vector3.new(vector.X, value, vector.Z)
    end
    return Vector3.new(vector.X, vector.Y, value)
end

-- The size of a block along another's axes, when its own axes are those in some order
-- (`relative` is its frame in the other's space); nil when it is turned otherwise.
local function sizeAlong(relative, size)
    local turned = { relative.XVector, relative.YVector, relative.ZVector }
    local lengths = {}
    for position, vector in ipairs(turned) do
        local found = nil
        for _, axis in ipairs(AXES) do
            if math.abs(vector[axis]) >= SQUARE then
                found = axis
            end
        end
        if not found or lengths[found] then
            return nil
        end
        lengths[found] = size[AXES[position]]
    end
    return Vector3.new(lengths.X, lengths.Y, lengths.Z)
end

-- The blocks that lie on `root`'s own line along one of its axes with its footprint, by
-- that axis: { part, low, high, aligned }, low and high along the axis from root's
-- middle.
local function inLine(root, parts, taken)
    local byAxis = {}
    local frame = root.CFrame
    local own = root.Size
    for _, other in ipairs(parts) do
        if other ~= root and not taken[other] then
            local relative = frame:ToObjectSpace(other.CFrame)
            local offset = relative.Position
            local axis = nil
            local apart = 0
            for _, name in ipairs(AXES) do
                if math.abs(offset[name]) > FLUSH then
                    axis = name
                    apart += 1
                end
            end
            local size = apart == 1 and sizeAlong(relative, other.Size)
            if size then
                local same = true
                for _, name in ipairs(AXES) do
                    if name ~= axis and math.abs(own[name] - size[name]) > FLUSH then
                        same = false
                    end
                end
                if same then
                    local list = byAxis[axis]
                    if not list then
                        list = {}
                        byAxis[axis] = list
                    end
                    table.insert(list, {
                        part = other,
                        low = offset[axis] - size[axis] / 2,
                        high = offset[axis] + size[axis] / 2,
                        aligned = relative.XVector.X >= SQUARE
                            and relative.YVector.Y >= SQUARE
                            and relative.ZVector.Z >= SQUARE
                    })
                end
            end
        end
    end
    return byAxis
end

-- The stack through `root` along one axis: every candidate that lies face on face with
-- what is stacked so far. Returns its members in their order and its ends, or nil for
-- none.
local function stackOf(root, axis, candidates)
    local half = root.Size[axis] / 2
    local members = { { part = root, low = -half, high = half, aligned = true } }
    local low, high = -half, half
    local grew = true
    while grew do
        grew = false
        for position = #candidates, 1, -1 do
            local candidate = candidates[position]
            if math.abs(candidate.low - high) <= FLUSH then
                high = candidate.high
                table.insert(members, candidate)
                table.remove(candidates, position)
                grew = true
            elseif math.abs(candidate.high - low) <= FLUSH then
                low = candidate.low
                table.insert(members, candidate)
                table.remove(candidates, position)
                grew = true
            end
        end
    end
    if #members < 2 then
        return nil
    end
    table.sort(members, function(first, second)
        return first.low < second.low
    end)
    return members, low, high
end

-- A part of `others` that lies on an end of the stack from `low` to `high` along `axis`
-- of `root` as its skin: { part, low, high, aligned, skin }, or nil.
local function skinOn(root, axis, low, high, others, taken)
    local frame = root.CFrame
    local own = root.Size
    for _, other in ipairs(others) do
        if not taken[other] then
            local relative = frame:ToObjectSpace(other.CFrame)
            local size = sizeAlong(relative, other.Size)
            if size then
                local offset = relative.Position
                local from = offset[axis] - size[axis] / 2
                local to = offset[axis] + size[axis] / 2
                if math.abs(from - high) <= FLUSH or math.abs(to - low) <= FLUSH then
                    local cover = 1
                    local narrow = math.huge
                    for _, name in ipairs(AXES) do
                        if name ~= axis then
                            local shared = math.min(offset[name] + size[name] / 2, own[name] / 2)
                                - math.max(offset[name] - size[name] / 2, -own[name] / 2)
                            cover *= math.max(shared, 0) / own[name]
                            narrow = math.min(narrow, size[name])
                        end
                    end
                    if cover >= SKIN_COVER and size[axis] <= narrow * SKIN_THIN then
                        return { part = other, low = from, high = to, aligned = false, skin = true }
                    end
                end
            end
        end
    end
    return nil
end

local function stacked(root, axis, members, low, high)
    local middle = (low + high) / 2
    local frame = root.CFrame * CFrame.new(along(axis, middle))
    local size = withAxis(root.Size, axis, high - low)
    local layers = table.create(#members)
    for position, member in ipairs(members) do
        local from = member.low - middle
        local to = member.high - middle
        layers[position] = {
            part = member.part,
            low = from,
            high = to,
            aligned = member.aligned,
            skin = member.skin,
            slice = {
                part = member.part,
                frame = frame * CFrame.new(along(axis, (from + to) / 2)),
                size = withAxis(size, axis, to - from),
                plain = not member.aligned
            }
        }
    end
    return { part = root, frame = frame, size = size, axis = axis, layers = layers }
end

-- Adds the skin that lies on the stack, when one does; returns the stack's ends with it.
local function withSkin(root, axis, members, low, high, others, skins)
    local skin = skinOn(root, axis, low, high, others, skins)
    if not skin then
        return false, low, high
    end
    skins[skin.part] = true
    table.insert(members, skin)
    table.sort(members, function(first, second)
        return first.low < second.low
    end)
    return true, math.min(low, skin.low), math.max(high, skin.high)
end

function Layers.grounds(parts, others)
    local grounds = table.create(#parts)
    local taken = {}
    local skins = {}
    local looks = #parts > 1 and #parts <= MOST_BLOCKS
    local skinned = others ~= nil and #others > 0 and #parts <= MOST_BLOCKS
    for _, root in ipairs(parts) do
        if not taken[root] then
            taken[root] = true
            local ground = nil
            if looks then
                local byAxis = inLine(root, parts, taken)
                for _, axis in ipairs(AXES) do
                    local candidates = byAxis[axis]
                    if candidates and not ground then
                        local members, low, high = stackOf(root, axis, candidates)
                        if members then
                            for _, member in ipairs(members) do
                                taken[member.part] = true
                            end
                            if skinned then
                                local _
                                _, low, high = withSkin(root, axis, members, low, high, others, skins)
                            end
                            ground = stacked(root, axis, members, low, high)
                        end
                    end
                end
            end
            -- A block by itself may still lie under a skin, along any of its axes.
            if not ground and skinned then
                for _, axis in ipairs(AXES) do
                    if not ground then
                        local half = root.Size[axis] / 2
                        local members = { { part = root, low = -half, high = half, aligned = true } }
                        local found, low, high = withSkin(root, axis, members, -half, half, others, skins)
                        if found then
                            ground = stacked(root, axis, members, low, high)
                        end
                    end
                end
            end
            table.insert(grounds, ground or { part = root, frame = root.CFrame, size = root.Size })
        end
    end
    return grounds, skins
end

function Layers.inPatch(ground, centre, size)
    local axis = ground.axis
    local low = centre[axis] - size[axis] / 2
    local high = centre[axis] + size[axis] / 2
    local shares = {}
    for index, layer in ipairs(ground.layers) do
        local from = math.max(low, layer.low)
        local to = math.min(high, layer.high)
        if to - from > THIN then
            table.insert(shares, {
                index = index,
                offset = along(axis, (from + to) / 2 - centre[axis]),
                size = withAxis(size, axis, to - from),
                skin = layer.skin and layer.part or nil
            })
        end
    end
    return shares
end

function Layers.clip(ground, layer, rectangles, face)
    if face.axis == ground.axis then
        return rectangles
    end
    local uAxis = Sites.faceAxes(face.axis)
    local middle = (layer.low + layer.high) / 2
    local clipped = {}
    for _, rectangle in ipairs(rectangles) do
        local minU, minV, maxU, maxV = rectangle.minU, rectangle.minV, rectangle.maxU, rectangle.maxV
        if uAxis == ground.axis then
            minU = math.max(minU, layer.low) - middle
            maxU = math.min(maxU, layer.high) - middle
        else
            minV = math.max(minV, layer.low) - middle
            maxV = math.min(maxV, layer.high) - middle
        end
        if maxU - minU > THIN and maxV - minV > THIN then
            table.insert(clipped, { minU = minU, minV = minV, maxU = maxU, maxV = maxV })
        end
    end
    return clipped
end

return Layers
