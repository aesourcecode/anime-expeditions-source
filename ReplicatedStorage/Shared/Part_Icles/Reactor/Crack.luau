--[[
    Crack  -  cracked ground: what a part cut with the "Cracks" pattern (Reactor/Sites.cracks)
    does when a Force strikes it. Part of Reactor/Play, split out for size: the functions that
    take a play read and write its own tables. Maths on Vector3 and CFrame values, no instances.

    Such a part is a crust of pieces in rings around the hit, over a base that never moves
    (piece.fixed). A crust piece carries piece.strike = { origin, normal, reach, crust }, in the
    world: the hit on the struck face, that face's outward normal, how far the rings go and how
    thick the crust is. One table is shared by the crust pieces of one crack: Reactor/Pieces
    makes a part's first, Reactor/Recut one for each later crack of the same part.

    A split along a Linear Force (Reactor/Fissure) has strike.path as well: everything below
    is then measured from that path and not from one point, the reach is how far its hairlines
    lie to either side, and it narrows to its ends as a leaf does. strike.by is the Force a
    strike was made for (set by whoever asked for the crack: Reactor/Wounds, Reactor/Recrack).

    By how far it lies from the hit along the struck face, as a share of the reach, a piece is
      in the crater (under CRATER)   thrown when the Force beats its Hold, as any piece is; one
                                     that holds is sunk into the part and tipped toward the hit
      on the rim (under RIM)         never thrown: heaved a little out of the part, its inner
                                     edge the higher one
      beyond                         never thrown: moved by a hair, which is what makes the
                                     crack between two pieces show
    No two pieces are moved alike: each rolls its own share of the sink, the tip and a twist.

    A piece that joined a crack whole (piece.joined, Reactor/Recut) and is wider than that
    crack's crater counts as beyond the rim wherever its middle lies: a plate cannot sink into
    a crater narrower than itself.

    Crack.share(piece) -> number         that distance over the reach
    Crack.shareAt(strike, position) -> number
                                         the same for any place in the world
    Crack.outsizes(piece, strike) -> boolean
                                         whether the piece is wider, across the crack, than the
                                         crack's crater. Reactor/Recut always cuts such a piece
                                         around the crack's points, whatever room the play has
    Crack.reached(piece, record, pulls) -> direction, distance, distance01, or nil
                                         a piece of the split a Force made, which that Force's
                                         own narrow shape may not reach: where it lies along
                                         the split, as Force/Fields.sample gives it
    Crack.holds(piece) -> boolean        true outside the crater: no Force throws the piece
    Crack.buried(piece, position) -> studs
                                         how far the piece's middle lies under its struck face,
                                         straight down, at `position` (where a crack stood it;
                                         its rest when nil): a piece of the crust's lower layer
                                         has others over it, and a sunk one the ground. 0 for a
                                         face that is no floor, and for a piece that is not of
                                         cracked ground. Reactor/Play starts a thrown piece's
                                         flight over that face
    Crack.power(strike, strength) -> 0 to 1
                                         how hard a Force of that Strength cracks: a crater sinks
                                         STRENGTH_DEPTH of the Strength, in studs, and no deeper
                                         than one crack sinks it at most
    Crack.pose(piece, random, from, power) -> CFrame
                                         where the piece stands once struck (random gives 0 to 1),
                                         moved on from `from`: where an earlier crack left it,
                                         its rest when nil. Outside the crater it is lifted and
                                         turned on from there. In the crater it lies as it fell:
                                         tipped afresh, sunk as deep as one crack sinks it and
                                         deeper by what it had sunk before. Never through its
                                         crust, never out of it, never tilted past MOST_TILT.
                                         power (1 when left out) scales what the crater and the
                                         rim do; beyond the rim a piece moves by its hair
                                         whatever the power, so a weak Force still shows cracks.
    Crack.strike(play, index, strength)  a crust piece a Force has reached and not thrown: queued,
                                         with the power of that Force's Strength.
                                         Not one along the side of a ground's patch (atEdge) beyond
                                         the rim: moved by a hair it would draw the patch's outline
    Crack.settle(play, count) -> count   gives the queued pieces their stand-ins, within the
                                         frame's wake budget, and adds their poses to the play's
                                         move lists after the `count` poses already there
    Crack.returning(play, progress, count) -> count
                                         the poses of the cracked pieces on their way back to
                                         rest (Reactor/After's Return), added the same way

    A cracked piece stays RESTING: it stands, only not quite where it stood. play.cracked[index]
    is true from the moment it is queued, play.crackPower[index] is the power it was queued with,
    play.crackFrame[index] is its pose once it has one; a piece thrown later starts from that
    pose, or from the surface over it when a crack sank it (Play:_surfaced).
]]

local Fissure = require(script.Parent.Fissure)
local Fields = require(script.Parent.Parent.Force.Fields)

local RESTING = 0

local CRATER = Fissure.CRATER
local RIM = Fissure.RIM
-- How far the piece at the hit sinks, as a share of the crust's thickness: its top stays
-- above the base it stands on.
local DEPTH_SHARE = 0.7
-- The studs a crater sinks for each stud of the Force's Strength, up to that depth.
local STRENGTH_DEPTH = 0.2
-- The least of that depth a crater piece sinks, at the crater's edge.
local EDGE_SINK = 0.19
-- Degrees a crater piece is tipped toward the hit, at the crater's edge and at the hit.
local EDGE_TIP = 8
local HIT_TIP = 24
local CRATER_TWIST = 26
-- The rim: how far out of the part it is heaved (share of the depth), and its tip and
-- twist.
local RIM_LIFT = 0.17
local RIM_TIP = 9
local RIM_TWIST = 9
-- Beyond the rim: a hair.
local HAIR_LIFT = 0.027
local HAIR_TIP = 1.2
-- With every crack it has taken, a piece is at most this share of its crust under its
-- rest or over it.
local MOST_SINK = 0.95
local MOST_LIFT = 0.6
-- And its struck face leans at most this many degrees from how it rests. One crack alone
-- stays under it (36 degrees of tip with 13 of twist lean a face by 38).
local MOST_TILT = 40
-- A struck face whose normal points up at least this much is a floor.
local FLOOR_LIKE = 0.7
local TINY = 1e-4

local Crack = {}

-- Degrees between two unit vectors.
local function between(first, second)
    return math.deg(math.acos(math.clamp(first:Dot(second), -1, 1)))
end

-- A place over the struck face, seen from the hit: its distance as a share of the reach,
-- and the unit direction out from the hit along the face. For a split, seen from its
-- path, with the share of the way along it as a third value.
local function fromStrike(strike, position)
    if strike.path then
        local away, along, outward = Fissure.from(strike.path, position)
        return away / (strike.reach * Fissure.leaf(along)), outward, along
    end
    local normal = strike.normal
    local offset = position - strike.origin
    local flat = offset - normal * offset:Dot(normal)
    local distance = flat.Magnitude
    if distance > TINY then
        return distance / strike.reach, flat / distance
    end
    -- Right at the hit there is no way out: any direction along the face serves.
    local along = normal:Cross(Vector3.new(1, 0, 0))
    if along.Magnitude < TINY then
        along = normal:Cross(Vector3.new(0, 0, 1))
    end
    return 0, along.Unit
end

-- Whether a piece's box reaches farther from its middle, in the direction `outward`, than
-- the crater is wide there (`along`: the share of the way along a split, nil for a round
-- crack).
local function widerThanCrater(piece, strike, outward, along)
    local own = piece.rest:VectorToObjectSpace(outward)
    local half = piece.halfExt
    local reaches = math.abs(own.X) * half.X + math.abs(own.Y) * half.Y + math.abs(own.Z) * half.Z
    local crater = strike.reach * CRATER
    if along then
        crater *= Fissure.leaf(along)
    end
    return reaches > crater
end

local function fromHit(piece)
    local strike = piece.strike
    local share, outward, along = fromStrike(strike, piece.rest.Position)
    if piece.joined and share < RIM and widerThanCrater(piece, strike, outward, along) then
        share = RIM
    end
    return share, outward, along
end

function Crack.share(piece)
    local share = fromHit(piece)
    return share
end

function Crack.shareAt(strike, position)
    local share = fromStrike(strike, position)
    return share
end

function Crack.outsizes(piece, strike)
    local _, outward, along = fromStrike(strike, piece.rest.Position)
    return widerThanCrater(piece, strike, outward, along)
end

function Crack.holds(piece)
    return piece.strike ~= nil and Crack.share(piece) >= CRATER
end

function Crack.buried(piece, position)
    local strike = piece.strike
    if not strike or strike.normal.Y < FLOOR_LIKE then
        return 0
    end
    local under = (strike.origin - (position or piece.rest.Position)):Dot(strike.normal)
    return math.max(under, 0) / strike.normal.Y
end

function Crack.reached(piece, record, pulls)
    local strike = piece.strike
    if not strike or not strike.path or strike.by ~= record then
        return nil
    end
    local share, _, along = fromHit(piece)
    if share > 1 then
        return nil
    end
    local field = record.field
    local distance = field.inner + along * (field.range - field.inner)
    return Fields.heading(field, pulls), distance, distance / field.range
end

function Crack.power(strike, strength)
    return math.clamp(math.abs(strength) * STRENGTH_DEPTH / (strike.crust * DEPTH_SHARE), 0, 1)
end

function Crack.pose(piece, random, from, power)
    local strike = piece.strike
    local normal = strike.normal
    local share, outward = fromHit(piece)
    local depth = strike.crust * DEPTH_SHARE
    local felt = 1
    if power ~= nil then
        felt = power
    end
    local lift, tip, twist
    if share < CRATER then
        local near = 1 - share / CRATER
        lift = -depth * (EDGE_SINK + (1 - EDGE_SINK) * near ^ 1.3) * (0.7 + 0.6 * random()) * felt
        tip = (EDGE_TIP + (HIT_TIP - EDGE_TIP) * near) * (0.5 + random()) * felt
        twist = (random() - 0.5) * CRATER_TWIST * felt
    elseif share < RIM then
        local rim = 1 - (share - CRATER) / (RIM - CRATER)
        lift = depth * RIM_LIFT * rim * (0.5 + random()) * felt
        tip = -RIM_TIP * rim * (0.4 + random()) * felt
        twist = (random() - 0.5) * RIM_TWIST * rim * felt
    else
        lift = depth * HAIR_LIFT * (random() - 0.5)
        tip = (random() - 0.5) * HAIR_TIP
        twist = 0
    end
    -- About this axis a positive turn raises the piece's outer edge and lowers its inner
    -- one.
    local axis = outward:Cross(normal)
    local turn = CFrame.fromAxisAngle(axis, math.rad(tip)) * CFrame.fromAxisAngle(outward, math.rad(twist))
    local rest = from or piece.rest
    local moved = (rest.Position - piece.rest.Position):Dot(normal)
    local facing = rest.Rotation
    if share < CRATER then
        -- A piece cut out of a tipped one is handed its place in it, which may lie over
        -- the face.
        facing = piece.rest.Rotation
        lift += math.min(moved, 0) - moved
    end
    lift = math.clamp(lift, -strike.crust * MOST_SINK - moved, strike.crust * MOST_LIFT - moved)
    -- Of a turn that would lean the piece too far, only the share that stays within is
    -- given.
    local turned = turn * facing
    local faceOut = piece.rest:VectorToObjectSpace(normal)
    local leans = between(facing:VectorToWorldSpace(faceOut), normal)
    local wouldLean = between(turned:VectorToWorldSpace(faceOut), normal)
    if wouldLean > MOST_TILT and wouldLean > leans then
        local share = math.clamp((MOST_TILT - leans) / (wouldLean - leans), 0, 1)
        turned = facing:Lerp(turned, share)
    end
    return CFrame.new(rest.Position + normal * lift) * turned
end

function Crack.strike(play, index, strength)
    if play.cracked[index] or play.state[index] ~= RESTING or play.pendingPush[index] then
        return
    end
    -- Along its patch's side and beyond the rim a piece stays at rest
    -- (Reactor/Pieces.ofSet).
    local piece = play.pieces[index]
    if piece.atEdge and Crack.share(piece) >= RIM then
        return
    end
    play.cracked[index] = true
    play.crackPower[index] = Crack.power(piece.strike, strength)
    table.insert(play.pendingCrack, index)
end

function Crack.settle(play, count)
    local pending = play.pendingCrack
    if #pending == 0 then
        return count
    end
    local budget = play.settings.wakeBudget
    local taken = 0
    local made = 0
    while taken < #pending and made < budget do
        taken += 1
        local index = pending[taken]
        -- One thrown since it was queued flies from where it stood.
        if play.state[index] == RESTING and not play.pendingPush[index] then
            made += play.display.wake(index) or 1
            play.hidden += 1
            local frame =
                Crack.pose(play.pieces[index], play.settings.random, play.crackFrame[index], play.crackPower[index])
            play.crackFrame[index] = frame
            count += 1
            play.moveIndices[count] = index
            play.moveFrames[count] = frame
        end
    end
    local remaining = {}
    for position = taken + 1, #pending do
        table.insert(remaining, pending[position])
    end
    play.pendingCrack = remaining
    return count
end

function Crack.returning(play, progress, count)
    for index, frame in pairs(play.crackFrame) do
        if play.state[index] == RESTING then
            count += 1
            play.moveIndices[count] = index
            play.moveFrames[count] = frame:Lerp(play.pieces[index].rest, progress)
        end
    end
    return count
end

return Crack
