--[[
    Pieces  -  the parts of a Reactor that can be pushed, as records for Reactor/Play:
    { part, rest (its CFrame now), halfExt, size, reach }.
    A part whose shape lies off its CFrame (a union made by GeometryService keeps the CFrame of
    the part it was made of) rests where its shape is: its record carries standOffset, where
    the part sits in that frame, as a shard's does, and box, that frame in the part's space.
    A Model has every BasePart under it; a Reactor that is one part has itself and every
    BasePart under it (Modules/Scatter places copies there). A transformed item inside (an
    emitter with its own RenderTemplate) keeps to itself and is skipped with everything under
    it. Read each time a play starts, so hand edits are picked up.

    With Break = "Blocks" a part is cut into about `pieceCount` blocks (fewer for a very small
    part: Reactor/Sites.count). A plain block-shaped Part is cut here, by arithmetic
    (Reactor/Dice.cut): one record per block, with the same part, blockSize (the block's own
    size), and siblings, one list shared by all the blocks of that part, holding their places in
    the returned array. Any other part is cut by the engine around an even grid of points, and
    its blocks come as shards do (below); one the caller has no shards for stays one piece.
    The cut is the same every time for the same Reactor: each part draws from its own seed.

    With Break = "Shards" a part gives one record per shard the caller has for it:
    shardsOf(part) -> { { template, box, size, standOffset, fixed }, ... } (Reactor/Shards) or
    nil for a part that moves whole. A record's rest is the shard's own box, in the world; it
    carries shard (the template its stand-in is copied from), standOffset and siblings as a
    block does, box (the shard's box in the part's space) and siteIndex and sites (the point it
    was cut around, as its place among the points of the cut; Reactor/Recut finds by them the
    piece a point falls in). Of a part cut as cracked ground (the set has a strike), a base
    shard's record is fixed, and every other record carries strike = { origin, normal, reach,
    crust } in the world, one table for the whole part (Reactor/Crack reads it).
    Of a part carved by a blade (Reactor/Carve: the set has a slash) every record carries
    slash = { origin, normal, heading, kerf } in the world, one table for the whole part, and
    its shard's side (1 or -1) or bit mark (Reactor/Slash reads them). Such a set stands in
    for its part whatever the Break, and may be one record: the part with a slot in it. A bit
    carries `under` as well, how far its top lies under the top of the space it was cut in:
    Reactor/Play starts its flight over that, since a part with a slot stays solid. Every
    record of a set whose side is fixed (the part stands, with a slot) carries partStands,
    which is how Reactor/Display knows to leave that part solid while it is hidden.

    Pieces.parts(reactor) -> the parts collect reads, in its order: the Reactor itself when it
    is a part, then every BasePart under it outside transformed items.
    Pieces.isPlainBlock(part) -> true for a Part whose Shape is Block and that carries no mesh:
    the one kind Break = "Blocks" cuts without the engine.

    Pieces.ofShard(part, rest, shard) -> the record of one shard standing at `rest`, without the
    marks of its set (siblings, strike, sites): Reactor/Recut makes the pieces of a later cut by it.
    Pieces.ofSet(pieces, part, frame, shards, siblings, cut) -> siblings
        Adds one record per shard of a set to `pieces`, standing where the space the set was cut
        in stands (`frame`). siblings: the list the records join, when the set shows together
        with others; made when nil. cut = { size, face = { axis, side } } when that space is not
        the part itself but a patch of it (Reactor/Wounds): every record carries it, and one
        whose box meets a side of the patch is marked atEdge (Reactor/Crack leaves it at rest
        beyond the rim, so the patch's outline never shows against the ground around it).
    Pieces.touchesSide(box, halfExt, cut) -> whether a box of the patch's space meets its side
    Pieces.reachesFace(box, halfExt, cut) -> whether it comes up to the patch's struck face: a
        piece of the crust's lower layer mostly does not, and is marked atFace when it does
        (Reactor/Display gives the ground's Textures to those pieces alone)
    Pieces.ofBlock(part, rest, size) -> the record of one uncut block of a part

    Pieces.carry(pieces, own, origin, fullPose) moves the records of a Reactor that is emitted
    somewhere else (EmitAt, an event) to that place: the parts themselves stay where they are.
]]

local Dice = require(script.Parent.Dice)
local Sites = require(script.Parent.Sites)
local Fissure = require(script.Parent.Fissure)

local Pieces = {}

-- size: the edge of a cube of the volume, what a Force's Size Response goes by. reach:
-- the longest edge.
local function record(part, rest, size)
    return {
        part = part,
        rest = rest,
        halfExt = size / 2,
        size = (size.X * size.Y * size.Z) ^ (1 / 3),
        reach = math.max(size.X, size.Y, size.Z)
    }
end

-- A shape this far off its part's CFrame is told apart from one around it.
local OFF_CENTRE = 0.01

-- The record of a part that moves whole. Its box is where its shape is, which for a
-- result of the engine's solid modelling need not be around its CFrame (measured in
-- Studio, 2026-10-13: 3 studs off for a union of a 12-stud and a 10-stud block).
local function whole(part)
    local extents = part.ExtentsCFrame
    if (extents.Position - part.CFrame.Position).Magnitude < OFF_CENTRE then
        return record(part, part.CFrame, part.Size)
    end
    local piece = record(part, extents, part.ExtentsSize)
    piece.standOffset = extents:ToObjectSpace(part.CFrame)
    -- Reactor/Recarve cuts a whole part in the part's own space: where its box lies in
    -- it.
    piece.box = part.CFrame:ToObjectSpace(extents)
    return piece
end

-- A plain box: a Part whose Shape is Block and that carries no mesh of its own.
function Pieces.isPlainBlock(part)
    if part.ClassName ~= "Part" or part.Shape ~= Enum.PartType.Block then
        return false
    end
    for _, child in ipairs(part:GetChildren()) do
        if child:IsA("DataModelMesh") then
            return false
        end
    end
    return true
end

-- One whole block of a part, standing at `rest`: what Reactor/Display draws as a box of
-- that size in the part's look.
function Pieces.ofBlock(part, rest, size)
    local piece = record(part, rest, size)
    piece.blockSize = size
    return piece
end

-- looks: the layers of a stacked ground (Reactor/Layers), for a shard cut from one: each
-- of its fragments is drawn in the look of its own layer's part.
function Pieces.ofShard(part, rest, shard, looks)
    local piece = record(part, rest, shard.size)
    piece.shard = shard.template
    piece.standOffset = shard.standOffset
    piece.box = shard.box
    piece.siteIndex = shard.siteIndex
    if looks and shard.layer then
        piece.looks = looks
        piece.part = looks[shard.layer].part
        piece.plain = not looks[shard.layer].aligned
        piece.skin = looks[shard.layer].skin
        if shard.parts then
            local layered = table.create(#shard.parts)
            for position, fragment in ipairs(shard.parts) do
                local look = looks[fragment.layer]
                layered[position] = {
                    shard = fragment.template,
                    layer = fragment.layer,
                    part = look.part,
                    plain = not look.aligned,
                    skin = look.skin,
                    standOffset = fragment.standOffset,
                    offset = fragment.offset,
                    halfExt = fragment.size / 2
                }
            end
            piece.layered = layered
        end
    end
    return piece
end

-- A box this near a side of its patch meets it.
local EDGE_SLACK = 0.05

-- How far a box of half-lengths `half` at `frame` reaches up from its middle.
local function halfHeight(frame, half)
    return math.abs(frame.XVector.Y) * half.X + math.abs(frame.YVector.Y) * half.Y + math.abs(frame.ZVector.Y) * half.Z
end

function Pieces.touchesSide(box, halfExt, cut)
    local alongX = box:VectorToWorldSpace(Vector3.new(halfExt.X, 0, 0))
    local alongY = box:VectorToWorldSpace(Vector3.new(0, halfExt.Y, 0))
    local alongZ = box:VectorToWorldSpace(Vector3.new(0, 0, halfExt.Z))
    local uAxis, vAxis = Sites.faceAxes(cut.face.axis)
    for _, axis in ipairs({ uAxis, vAxis }) do
        local reach = math.abs(alongX[axis]) + math.abs(alongY[axis]) + math.abs(alongZ[axis])
        if math.abs(box.Position[axis]) + reach > cut.size[axis] / 2 - EDGE_SLACK then
            return true
        end
    end
    return false
end

function Pieces.reachesFace(box, halfExt, cut)
    local axis = cut.face.axis
    local alongX = box:VectorToWorldSpace(Vector3.new(halfExt.X, 0, 0))
    local alongY = box:VectorToWorldSpace(Vector3.new(0, halfExt.Y, 0))
    local alongZ = box:VectorToWorldSpace(Vector3.new(0, 0, halfExt.Z))
    local reach = math.abs(alongX[axis]) + math.abs(alongY[axis]) + math.abs(alongZ[axis])
    return box.Position[axis] * cut.face.side + reach > cut.size[axis] / 2 - EDGE_SLACK
end

-- How far the top of a piece lies under the top of the box `size` at `frame` it was cut
-- out of: debris of something that still stands starts its flight that much higher
-- (Play:_surfaced).
function Pieces.underTop(frame, size, piece)
    local top = frame.Position.Y + halfHeight(frame, size / 2)
    return math.max(top - piece.rest.Position.Y - halfHeight(piece.rest, piece.halfExt), 0)
end

function Pieces.ofSet(pieces, part, frame, shards, siblings, cut, looks)
    local strike = nil
    if shards.strike then
        strike = {
            origin = frame:PointToWorldSpace(shards.strike.origin),
            normal = frame:VectorToWorldSpace(shards.strike.normal),
            reach = shards.strike.reach,
            crust = shards.strike.crust
        }
        -- A split's path (Reactor/Fissure), out of the cut's space into the world.
        if shards.strike.path then
            strike.path = Fissure.moved(shards.strike.path, frame, false)
        end
    end
    local slash = nil
    if shards.slash then
        slash = {
            origin = frame:PointToWorldSpace(shards.slash.origin),
            normal = frame:VectorToWorldSpace(shards.slash.normal),
            heading = frame:VectorToWorldSpace(shards.slash.heading),
            kerf = shards.slash.kerf
        }
    end
    local partStands = nil
    if slash then
        for _, shard in ipairs(shards) do
            if shard.fixed then
                partStands = true
            end
        end
    end
    siblings = siblings or table.create(#shards)
    for _, shard in ipairs(shards) do
        local piece = Pieces.ofShard(part, frame * shard.box, shard, looks)
        piece.siblings = siblings
        piece.cut = cut
        piece.slash = slash
        piece.partStands = partStands
        piece.baked = shard.baked
        piece.side = shard.side
        piece.bit = shard.bit
        if shard.bit then
            local size = part.Size
            if cut then
                size = cut.size
            end
            piece.under = Pieces.underTop(frame, size, piece)
        end
        if shard.fixed then
            piece.fixed = true
            -- What a blade left of a ground's patch is the ground's own surface there.
            if slash and cut and Pieces.reachesFace(shard.box, piece.halfExt, cut) then
                piece.atFace = true
            end
        else
            piece.strike = strike
            piece.sites = shards.sites
            if cut and Pieces.touchesSide(shard.box, piece.halfExt, cut) then
                piece.atEdge = true
            end
            if cut and Pieces.reachesFace(shard.box, piece.halfExt, cut) then
                piece.atFace = true
            end
        end
        table.insert(pieces, piece)
        table.insert(siblings, #pieces)
    end
    return siblings
end

-- One record per shard of a part, or false when the caller has none for it.
local function addShards(pieces, part, shardsOf)
    local shards = shardsOf and shardsOf(part) or nil
    if not shards or #shards == 0 or (#shards < 2 and not shards.slash) then
        return false
    end
    Pieces.ofSet(pieces, part, part.CFrame, shards)
    return true
end

local function add(pieces, part, breakMode, pieceCount, shardsOf)
    local plainBlock = breakMode == "Blocks" and Pieces.isPlainBlock(part)
    -- What the engine cut of a part stands in for it: its shards, the blocks of a part
    -- that is no plain box, or what a blade left of it, whatever the Break.
    if addShards(pieces, part, shardsOf) then
        return
    end
    if not plainBlock then
        table.insert(pieces, whole(part))
        return
    end
    local blocks = Dice.cut(part.Size, Sites.count(part.Size, pieceCount), Sites.sequence(#pieces * 7919 + 13))
    if #blocks == 1 then
        table.insert(pieces, record(part, part.CFrame, part.Size))
        return
    end
    local siblings = table.create(#blocks)
    for _, block in ipairs(blocks) do
        local piece = record(part, part.CFrame * CFrame.new(block.offset.X, block.offset.Y, block.offset.Z), block.size)
        piece.blockSize = block.size
        piece.siblings = siblings
        table.insert(pieces, piece)
        table.insert(siblings, #pieces)
    end
end

local function visit(parent, parts)
    for _, child in ipairs(parent:GetChildren()) do
        if not child:GetAttribute("Transformed") then
            if child:IsA("BasePart") and not child:IsA("Terrain") then
                table.insert(parts, child)
            end
            visit(child, parts)
        end
    end
end

function Pieces.parts(reactor)
    local parts = {}
    if reactor:IsA("BasePart") then
        table.insert(parts, reactor)
    end
    visit(reactor, parts)
    return parts
end

-- Rewrites every rest pose for a Reactor whose frame is `own` and that is emitted at
-- `origin`. A full pose brings the layout into the origin's frame; otherwise it is only
-- moved there and every piece keeps its rotation.
function Pieces.carry(pieces, own, origin, fullPose)
    -- A strike is shared by the pieces of its crack, a slash by those of its cut: each is
    -- moved once.
    local strikes = {}
    local slashes = {}
    for _, piece in ipairs(pieces) do
        if piece.strike then
            strikes[piece.strike] = true
        end
        if piece.slash then
            slashes[piece.slash] = true
        end
    end
    if fullPose then
        for _, piece in ipairs(pieces) do
            piece.rest = origin * own:ToObjectSpace(piece.rest)
        end
        for strike in pairs(strikes) do
            strike.origin = origin:PointToWorldSpace(own:PointToObjectSpace(strike.origin))
            strike.normal = origin:VectorToWorldSpace(own:VectorToObjectSpace(strike.normal))
            if strike.path then
                strike.path = Fissure.moved(Fissure.moved(strike.path, own, true), origin, false)
            end
        end
        for slash in pairs(slashes) do
            slash.origin = origin:PointToWorldSpace(own:PointToObjectSpace(slash.origin))
            slash.normal = origin:VectorToWorldSpace(own:VectorToObjectSpace(slash.normal))
            slash.heading = origin:VectorToWorldSpace(own:VectorToObjectSpace(slash.heading))
        end
        return
    end
    local shift = origin.Position - own.Position
    for _, piece in ipairs(pieces) do
        piece.rest = piece.rest + shift
    end
    for strike in pairs(strikes) do
        strike.origin = strike.origin + shift
        if strike.path then
            strike.path = Fissure.moved(strike.path, CFrame.new(shift), false)
        end
    end
    for slash in pairs(slashes) do
        slash.origin = slash.origin + shift
    end
end

-- leftOut(part) -> true for a part that gives no records: a ground, whose cracks are
-- wounds of their own (Reactor/Wounds).
function Pieces.collect(reactor, breakMode, pieceCount, shardsOf, leftOut)
    local pieces = {}
    for _, part in ipairs(Pieces.parts(reactor)) do
        if not (leftOut and leftOut(part)) then
            add(pieces, part, breakMode, pieceCount or 50, shardsOf)
        end
    end
    return pieces
end

return Pieces
