--[[
    Sites  -  the points a part is broken around with Break = "Shards". The engine cuts one shard
    per point: the part of the solid that is nearer to that point than to any other (a Voronoi
    cell). So the number of points is the number of shards, and where the points are thick the
    shards are small. Numbers only, no instances.

    Sites.count(size, pieces) -> how many points a part of `size` gets
        `pieces` held to Sites.MAX, and to fewer for a part too small to give that many shards
        of LEAST_VOLUME each. Under 2 the part is not cut.
    Sites.even(size, count, random) -> { Vector3 }
        anywhere in the part's box: shards of about one size.
    Sites.aroundHit(size, count, hit, random) -> { Vector3 }
        NEAR_SHARE of the points near `hit`, the rest anywhere: small shards where the part was
        struck, large ones away from it.
    Sites.hitIn(size, point) -> the point of the part's box nearest to `point`
    Sites.face(size, point) -> axis ("X" | "Y" | "Z"), side (1 | -1)
        the face of the part's box that lies nearest to `point`: the one a Force there strikes.
        Of faces about as near, the largest: a slab struck beside its edge cracks in its top.
    Sites.faceAxes(axis) -> the two axes a face normal to `axis` lies in: its u and its v
    Sites.underFace(size, axis, side, u, v, depth) -> the point of the part at (u, v) of a face,
        `depth` under it
    Sites.alongFace(axis, u, v, normal) -> the vector with `u` and `v` along the face's two axes
        and `normal` along `axis`
    Sites.probes(size, axis, side, u, v, reach) -> { Vector3 }: places just under a face, at
        (u, v) and on three rings around it out to `reach`, to ask a Force's field at
    Sites.cracks(size, count, hit, reach, random, options) -> { Vector3 }, strike, split
        cracked ground: the points of a crust under the struck face, in rings around the hit
        (rubble at the hit, cracks running out from it that fork, long pieces past the reach).
        `count` is how many places the rings lay. A crust of LEAST_LAYERED studs or more is cut
        in two layers: every place gives two points, one high in the crust and one low, a little
        apart to either side, so a piece's sides are stepped and not one upright wall. The
        places are then held to half of Sites.MAX, and the points are about twice `count`.
        strike = { origin, normal, reach, crust }: the hit laid onto the struck face, that face's
        outward normal, how far the rings go (`reach`, drawn in when the face is smaller) and
        how thick the crust is.
        split = { inCrust, inBase }: two points, one over the other; cut around them alone, the
        part falls into the crust and the base under it, with a flat face between. The other
        points are then for the crust only. nil for a part too thin for both: it is cut straight
        through, and its crust is all of it.
        `hit` may lie outside the part: a part beside the one struck gets the outer rings.
        options (all optional):
          face = { axis, side } names the face to crack; without it, Sites.face(size, hit). A
            patch of a ground (Reactor/Wounds) names its ground's face: a narrow patch of a
            thick ground has a side larger than its top.
          fill: the face is cut whatever the rings give it. A patch beside the hit that gets
            fewer than two of their places has `count` of them, two at least, spread over it
            (beside a split, whose count is not the patch's own, just two).
            Reactor/Shards asks it for a ground's patches; Reactor/Recut never does, since a
            later crack cuts only where its rings fall.
          crust: the thickness to lay the points in, for a part that is cut already
            (Reactor/Recut: a later crack keeps the first cut's crust).
          line = { path, reach, seed }: a split along a Linear Force (Reactor/Fissure.of, in
            the part's space). The places are laid along the path and not in rings, `reach` is
            the line's own, the crust is as thick as for a round crack as wide as the path is
            long, and the strike carries the path. `count` is then the places of the WHOLE
            split, laid once, and the part keeps those that fall in it: a part the path only
            crosses gets that stretch's places and no more. With a seed the places are drawn
            from it, so every part one split crosses takes its places from one layout.
    Sites.LAYERS: the most points one place gives (2).
    Sites.RUN_ON: how many times the reach the outermost cracks run to; a part farther from
        the hit than that gets none of them.
    Sites.sequence(seed) -> random: numbers from 0 to 1, the same for the same seed
    Sites.seedAt(point) -> a seed that is the same for the same place: a Force emitted again
        where it was cuts ground that is whole as it did (a later crack of ground that is
        cracked adds a step of its own, Reactor/Recrack)
    Points and `hit` are offsets in the part's own space; points keep a little inside the box.
    `random` gives 0 to 1; the same sequence gives the same points. A point that falls outside
    the solid itself (the corner of a ball's box) cuts no shard, so a round part gives a few
    fewer than asked.
]]

local Fissure = require(script.Parent.Fissure)

local Sites = {}

Sites.MAX = 240
Sites.LAYERS = 2
-- The average shard is never smaller than this, in cubic studs: a half-stud cube.
local LEAST_VOLUME = 0.125
-- Points stay within this share of the box, clear of its faces.
local INSET = 0.95
-- aroundHit: the share of the points gathered near the hit, how far from it they reach as
-- a share of the part's longest edge, and how strongly they crowd toward it (under 1
-- crowds).
local NEAR_SHARE = 0.7
local NEAR_REACH = 0.4
local CROWDING = 0.6

local AXES = { "X", "Y", "Z" }
local SIDES = { 1, -1 }
-- face: a face this much farther off than the nearest still counts as near as it.
local FACE_SLACK = 0.25
-- cracks: the share of the crust's points that is rubble right at the hit, and how far
-- out it lies (share of the reach).
local RUBBLE_SHARE = 0.1
local RUBBLE_REACH = 0.12
-- Bands crowd toward the hit: band i of n ends at (i / n) ^ BAND_CROWDING of the reach.
local BAND_CROWDING = 1.3
-- A crack forks where its piece would be this many times wider than deep.
local FORK_AT = 2.4
-- How unevenly the cracks leave the hit (share of their even spacing), and how far a
-- piece's point strays across its band (share of the band's depth).
local UNEVEN = 0.3
local ACROSS = 0.3
-- Past the reach the cracks run on as long pieces, to this many times the reach.
local RUN_ON = 1.9
Sites.RUN_ON = RUN_ON
local MOST_BANDS = 14
-- The crust is this share of the reach thick, never under LEAST_CRUST studs nor over
-- CRUST_SHARE of the part; a part that leaves no room for that has no base.
local CRUST_REACH_SHARE = 0.075
local LEAST_CRUST = 0.5
local CRUST_SHARE = 0.45
-- A crust this thick is cut in two layers; a thinner one would give flakes.
local LEAST_LAYERED = 1
-- How deep each layer's points lie, as shares of the crust.
local UPPER = 0.28
local LOWER = 0.72
-- How far the two points of one place stand to either side of it, as a share of the way
-- to the nearest other place.
local STAGGER = 0.3

function Sites.sequence(seed)
    local state = seed % 2147483647
    return function()
        state = (state * 48271 + 11) % 2147483647
        return state / 2147483647
    end
end

function Sites.seedAt(point)
    return math.floor(math.abs(point.X * 31.7 + point.Y * 57.3 + point.Z * 17.1) * 1000) % 2147483646 + 1
end

function Sites.count(size, pieces)
    local wanted = math.floor(math.min(pieces, Sites.MAX))
    local room = math.floor(size.X * size.Y * size.Z / LEAST_VOLUME)
    return math.max(math.min(wanted, room), 0)
end

local function anywhere(size, random)
    return Vector3.new((random() - 0.5) * size.X, (random() - 0.5) * size.Y, (random() - 0.5) * size.Z) * INSET
end

function Sites.even(size, count, random)
    local points = table.create(count)
    for index = 1, count do
        points[index] = anywhere(size, random)
    end
    return points
end

function Sites.hitIn(size, point)
    local half = size / 2
    return Vector3.new(
        math.clamp(point.X, -half.X, half.X),
        math.clamp(point.Y, -half.Y, half.Y),
        math.clamp(point.Z, -half.Z, half.Z)
    )
end

function Sites.aroundHit(size, count, hit, random)
    local points = table.create(count)
    local reach = math.max(size.X, size.Y, size.Z) * NEAR_REACH
    local near = math.floor(count * NEAR_SHARE)
    for index = 1, count do
        if index > near then
            points[index] = anywhere(size, random)
        else
            local direction = Vector3.new(random() - 0.5, random() - 0.5, random() - 0.5)
            if direction.Magnitude < 1e-4 then
                direction = Vector3.new(0, 1, 0)
            end
            local offset = hit + direction.Unit * (reach * random() ^ CROWDING)
            points[index] = Sites.hitIn(size, offset) * INSET
        end
    end
    return points
end

-- How far `point` lies from the face of the box across `axis` on `side`, as a rectangle.
local function faceDistance(size, point, axis, side)
    local squared = (point[axis] - side * size[axis] / 2) ^ 2
    for _, other in ipairs(AXES) do
        if other ~= axis then
            local past = math.max(math.abs(point[other]) - size[other] / 2, 0)
            squared += past * past
        end
    end
    return math.sqrt(squared)
end

function Sites.face(size, point)
    local bestAxis, bestSide = "Y", 1
    local least, bestArea = math.huge, 0
    for _, axis in ipairs(AXES) do
        local area = size.X * size.Y * size.Z / size[axis]
        for _, side in ipairs(SIDES) do
            local distance = faceDistance(size, point, axis, side)
            local clearlyNearer = distance < least * (1 - FACE_SLACK)
            local asNearAndLarger = distance <= least * (1 + FACE_SLACK) and area > bestArea
            if clearlyNearer or asNearAndLarger then
                bestAxis, bestSide = axis, side
                least, bestArea = distance, area
            end
        end
    end
    return bestAxis, bestSide
end

-- The two axes a face normal to `axis` lies in.
local function faceAxes(axis)
    if axis == "X" then
        return "Y", "Z"
    elseif axis == "Y" then
        return "X", "Z"
    end
    return "X", "Y"
end

-- A point of the part from its place (u, v) in a face and its depth under that face.
local function underFace(size, axis, side, u, v, depth)
    local along = side * (size[axis] / 2 - depth)
    if axis == "X" then
        return Vector3.new(along, u, v)
    elseif axis == "Y" then
        return Vector3.new(u, along, v)
    end
    return Vector3.new(u, v, along)
end

-- The angle after `angle` in a ring of angles that goes once round.
local function nextIn(angles, index)
    local following = angles[index % #angles + 1]
    if following <= angles[index] then
        following += 2 * math.pi
    end
    return following
end

-- The ring's places (u, v) around (hitU, hitV), for `count` points. inside(u, v) keeps a
-- place.
local function rings(count, hitU, hitV, reach, random, inside)
    local places = {}
    local function add(u, v)
        -- A place outside the part cuts nothing: it is left out, never pushed onto the
        -- edge.
        if inside(u, v) then
            table.insert(places, { u, v })
        end
    end

    local rubble = math.floor(count * RUBBLE_SHARE)
    for _ = 1, rubble do
        local angle = random() * 2 * math.pi
        local radius = reach * RUBBLE_REACH * math.sqrt(random())
        add(hitU + math.cos(angle) * radius, hitV + math.sin(angle) * radius)
    end

    -- More cracks leave the hit the more pieces there are to make.
    local cracksAtHit = math.clamp(math.round(math.sqrt(count) * 0.9), 6, 16) + math.floor(random() * 3)
    local angles = {}
    local turn = random() * 2 * math.pi
    for index = 1, cracksAtHit do
        angles[index] = turn + (index - 1 + (random() - 0.5) * 2 * UNEVEN) / cracksAtHit * 2 * math.pi
    end

    local function edges(band, bands)
        local inner = reach * (RUBBLE_REACH + (1 - RUBBLE_REACH) * ((band - 1) / bands) ^ BAND_CROWDING)
        local outer = reach * (RUBBLE_REACH + (1 - RUBBLE_REACH) * (band / bands) ^ BAND_CROWDING)
        return inner, outer
    end
    -- The points `bands` bands take, forks counted in, with the long pieces past the
    -- reach.
    local function cost(bands)
        local total = 0
        local across = cracksAtHit
        for band = 1, bands do
            local inner, outer = edges(band, bands)
            if math.pi * (inner + outer) / across > FORK_AT * (outer - inner) then
                across *= 2
            end
            total += across
        end
        return total + across
    end
    local bands = 1
    while bands < MOST_BANDS and cost(bands + 1) <= count - rubble do
        bands += 1
    end

    for band = 1, bands + 1 do
        local inner, outer = edges(math.min(band, bands), bands)
        if band > bands then
            inner = reach
            outer = reach * RUN_ON
        end
        local depth = outer - inner
        if band <= bands and math.pi * (inner + outer) / #angles > FORK_AT * depth then
            local forked = {}
            for index, angle in ipairs(angles) do
                table.insert(forked, angle)
                table.insert(forked, angle + (nextIn(angles, index) - angle) * (0.5 + (random() - 0.5) * 0.3))
            end
            angles = forked
        end
        for index, angle in ipairs(angles) do
            -- A piece's point sits midway between its two cracks.
            local along = (angle + nextIn(angles, index)) / 2
            local radius = (inner + outer) / 2 + (random() - 0.5) * 2 * ACROSS * depth
            add(hitU + math.cos(along) * radius, hitV + math.sin(along) * radius)
        end
    end
    return places
end

-- About `count` places (two or more asked) spread over a face of half-lengths halfU and
-- halfV: a grid of cells about as wide as they are long, each place off its cell's middle
-- by up to SPREAD_JITTER of the cell.
local SPREAD_JITTER = 0.25
local function spread(count, halfU, halfV, random)
    local columns = math.clamp(math.round(math.sqrt(count * halfU / halfV)), 1, count)
    local rows = math.max(math.round(count / columns), 1)
    local places = {}
    for row = 1, rows do
        for column = 1, columns do
            local u = (2 * (column - 0.5 + (random() - 0.5) * 2 * SPREAD_JITTER) / columns - 1) * halfU * INSET
            local v = (2 * (row - 0.5 + (random() - 0.5) * 2 * SPREAD_JITTER) / rows - 1) * halfV * INSET
            table.insert(places, { u, v })
        end
    end
    return places
end

-- The points of a crust for its places: one at the crust's middle for each, or, in a
-- crust thick enough, a high one and a low one staggered to either side. lay(u, v, depth)
-- -> Vector3.
local function layered(places, crust, halfU, halfV, random, lay)
    local points = {}
    if crust < LEAST_LAYERED then
        for _, place in ipairs(places) do
            table.insert(points, lay(place[1], place[2], crust / 2))
        end
        return points
    end
    local limitU, limitV = halfU * INSET, halfV * INSET
    for index, place in ipairs(places) do
        local gap = 2 * math.max(halfU, halfV)
        for other, candidate in ipairs(places) do
            if other ~= index then
                gap = math.min(gap, math.sqrt((candidate[1] - place[1]) ^ 2 + (candidate[2] - place[2]) ^ 2))
            end
        end
        local angle = random() * 2 * math.pi
        local du = math.cos(angle) * gap * STAGGER
        local dv = math.sin(angle) * gap * STAGGER
        table.insert(
            points,
            lay(math.clamp(place[1] + du, -limitU, limitU), math.clamp(place[2] + dv, -limitV, limitV), crust * UPPER)
        )
        table.insert(
            points,
            lay(math.clamp(place[1] - du, -limitU, limitU), math.clamp(place[2] - dv, -limitV, limitV), crust * LOWER)
        )
    end
    return points
end

Sites.faceAxes = faceAxes
Sites.underFace = underFace

function Sites.alongFace(axis, u, v, normal)
    if axis == "X" then
        return Vector3.new(normal, u, v)
    elseif axis == "Y" then
        return Vector3.new(u, normal, v)
    end
    return Vector3.new(u, v, normal)
end

-- How far under the face a probe lies.
local PROBE_DEPTH = 0.5

function Sites.probes(size, axis, side, u, v, reach)
    local points = { underFace(size, axis, side, u, v, PROBE_DEPTH) }
    for ring = 1, 3 do
        local radius = reach * ring * 0.3
        for step = 1, 8 do
            local angle = step / 8 * 2 * math.pi
            table.insert(
                points,
                underFace(size, axis, side, u + math.cos(angle) * radius, v + math.sin(angle) * radius, PROBE_DEPTH)
            )
        end
    end
    return points
end

function Sites.cracks(size, count, hit, reach, random, options)
    local face = options and options.face
    local fill = options and options.fill
    local line = options and options.line
    local axis, side = Sites.face(size, hit)
    if face then
        axis, side = face.axis, face.side
    end
    local uAxis, vAxis = faceAxes(axis)
    local halfU, halfV = size[uAxis] / 2, size[vAxis] / 2
    local hitU, hitV = hit[uAxis], hit[vAxis]
    local function inside(u, v)
        return math.abs(u) < halfU * INSET and math.abs(v) < halfV * INSET
    end

    local crustReach = reach
    if line then
        reach = line.reach
        crustReach = line.path.length
        -- The crust is cut off its base under the split's middle.
        local middle = Fissure.at(line.path, 0.5)
        hitU, hitV = middle[uAxis], middle[vAxis]
    else
        -- The rings are drawn in to the face: none of the points is spent beyond its far
        -- corner.
        local farthest = math.sqrt((math.abs(hitU) + halfU) ^ 2 + (math.abs(hitV) + halfV) ^ 2)
        reach = math.min(reach, farthest / 1.2)
        crustReach = reach
    end

    local thickness = size[axis]
    local crust = math.min(math.max(crustReach * CRUST_REACH_SHARE, LEAST_CRUST), thickness * CRUST_SHARE)
    if options and options.crust then
        crust = options.crust
    end
    local split = nil
    if crust >= LEAST_CRUST then
        -- One point in the crust and one under it, in line: the cut between them is flat.
        local apart = math.min(crust, thickness - crust) / 2
        local u = math.clamp(hitU, -halfU * INSET, halfU * INSET)
        local v = math.clamp(hitV, -halfV * INSET, halfV * INSET)
        split = {
            inCrust = underFace(size, axis, side, u, v, crust - apart),
            inBase = underFace(size, axis, side, u, v, crust + apart)
        }
    else
        crust = thickness
    end
    if crust >= LEAST_LAYERED then
        count = math.min(count, Sites.MAX // Sites.LAYERS)
    end

    local seed = math.floor(random() * 2147483645) + 1
    local places = {}
    local spare = count
    if line then
        local along = Fissure.places(
            count,
            line.path,
            reach,
            RUN_ON,
            Sites.sequence(line.seed or seed),
            function(position)
                return inside(position[uAxis], position[vAxis])
            end
        )
        for index, position in ipairs(along) do
            places[index] = { position[uAxis], position[vAxis] }
        end
        spare = 2
    else
        -- Places that fall outside the part are lost (a hit near an edge loses many): the
        -- rings are drawn again for more, from the same numbers, until about as many are
        -- kept as asked.
        places = rings(count, hitU, hitV, reach, Sites.sequence(seed), inside)
        local asked = count
        for _ = 1, 16 do
            if #places >= count * 0.95 then
                break
            end
            asked = math.ceil(asked * 1.12)
            local more = rings(asked, hitU, hitV, reach, Sites.sequence(seed), inside)
            if #more > count then
                break
            end
            places = more
        end
    end
    if fill and #places < 2 then
        places = spread(math.max(spare, 2), halfU, halfV, Sites.sequence(seed))
    end
    local points = layered(places, crust, halfU, halfV, Sites.sequence(seed + 7), function(u, v, depth)
        return underFace(size, axis, side, u, v, depth)
    end)

    local strike = {
        origin = underFace(size, axis, side, hitU, hitV, 0),
        normal = underFace(Vector3.new(2, 2, 2), axis, side, 0, 0, 0),
        reach = reach,
        crust = crust
    }
    if line then
        strike.path = line.path
    end
    return points, strike, split
end

return Sites
