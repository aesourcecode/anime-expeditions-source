--[[
    Slash  -  what the sides of a cut do. Part of Reactor/Play, split out for size: the
    functions take a play and read and write its own tables. Maths on Vector3 and CFrame
    values, no instances.

    A Linear Force with a Cut (Force/init: record.cut = { mode, pushAlong, pushApart }) carves
    the parts its blade touches (Reactor/Carve). A carved piece carries
    piece.slash = { origin, normal, heading, kerf, by } in the world, one table for the pieces
    of one part, `by` the Force the cut was made for (Reactor/Entries stamps it), and
    piece.side (1 or -1: its side of the cut) or piece.bit (debris of what the blade took out).

    The first time that Force reaches the play its cuts show (waking one piece shows its whole
    part, Reactor/Display) and their sides are let go:
      The side that lies on top of a sloping cut is loose. With no Push Apart it drops onto the
        cut and slides down it under its own weight, then falls: a path led by a slide
        (Rocks/Trajectory.slide). Push Along sends it off along the Force's heading as it
        slides; a level cut with no push only closes. With a Push Apart it is thrown clear at
        once, as any piece is thrown.
      The side under it is carried, and no push moves it. Reactor/Support lets it fall when
        nothing carries it.
      Of an upright cut neither side lies on the other: both stand unless a push throws them,
        each to its own side of the cut.
      A lone side (the blade ended inside the part) is the part with a slot in it: it stands.
    The pushes are distances, as a Force's Strength is (Force/Fields.throwSpeed).
    Bits are thrown by the Force's Strength as its front reaches them, whatever the Reactor's
    Hold: they are loose already.

    A side that stands is kept as a piece of cracked ground is, RESTING with
    play.crackFrame[index] at the pose it stands in: a Return and a restore then know its
    stand-in. A bit is not: it starts its flight as any buried piece does (Play:_surfaced).
    The pieces of a piece that was cut again (Reactor/Recarve) stand where that piece stood,
    which need not be where it rests, so everything here goes by where a side stands now.
    Sides that lie where their piece fell, or fly as it flew, slide nowhere: a push throws
    them, each to its own side of the cut, and without one they go on as they were.

    A slide stops where the world is in its way (one ray along it): the low end of a side that
    is in pieces meets the ground before the rest is over the edge.

    Slash.kick(play, record, kicked)
        Called by Play:_applyImpulse with every Impulse it applies. `kicked` is that Force's
        list of the pieces it has kicked: the sides and the bits it lets go are added to it.
]]

local Trajectory = require(script.Parent.Parent.Rocks.Trajectory)
local Fields = require(script.Parent.Parent.Force.Fields)
local Blade = require(script.Parent.Blade)

local RESTING = 0
local FLYING = 1
local LANDED = 2

local ZERO = Vector3.new(0, 0, 0)
local UP = Vector3.new(0, 1, 0)
local TINY = 1e-4
-- A push under this many studs is no push.
local LEAST_PUSH = 0.05
-- The friction of a fresh cut: its loose side slides on any slope steeper than about 5
-- degrees.
local SLIDE_FRICTION = 0.08
-- An acceleration under this many studs per second squared is no slide.
local LEAST_SLIDE = 1
-- No slide lasts longer than this many seconds.
local MOST_SLIDE = 4
-- The share of its tumble a side takes with it over the edge.
local TIP_SHARE = 0.5
-- A bit strays sideways by up to this share of its speed.
local BIT_STRAY = 0.35
-- Halvings that find when a slide has gone a given way.
local TIME_STEPS = 16

local Slash = {}

-- Where a side stands: where its cut was shown, which is its rest pose unless the piece
-- it was cut from stood out of place.
local function stoodAt(play, index)
    return play.crackFrame[index] or play.pieces[index].rest
end

-- How far a box of half-lengths `half`, standing at `stood`, reaches from its middle
-- along a unit direction.
local function reachAlong(stood, half, direction)
    return math.abs(stood.XVector:Dot(direction)) * half.X
        + math.abs(stood.YVector:Dot(direction)) * half.Y
        + math.abs(stood.ZVector:Dot(direction)) * half.Z
end

-- How far the pieces reach past their common middle along a unit direction: the way their
-- middle has to go before it is over the edge.
local function overhang(play, indices, direction)
    local total = 0
    local farthest = -math.huge
    for _, index in ipairs(indices) do
        local stood = stoodAt(play, index)
        local along = stood.Position:Dot(direction)
        total += along
        farthest = math.max(farthest, along + reachAlong(stood, play.pieces[index].halfExt, direction))
    end
    return farthest - total / #indices
end

-- Where a slide is `time` seconds in, from where it began.
local function slid(velocity, acceleration, settle, settleTime, time)
    local settled = math.min(time / settleTime, 1)
    return velocity * time + acceleration * (0.5 * time * time) + settle * (settled * settled)
end

-- The seconds a piece may slide before the world is in its way: `duration`, or less. One
-- ray along the whole slide finds the surface; the piece then slides until its box, as it
-- stands, touches that surface's plane.
local function clearFor(play, index, velocity, acceleration, settle, settleTime, duration)
    local stood = stoodAt(play, index)
    local half = play.pieces[index].halfExt
    local start = stood.Position
    local travel = slid(velocity, acceleration, settle, settleTime, duration)
    local distance = travel.Magnitude
    if distance < TINY then
        return duration
    end
    local direction = travel / distance
    local hit = play.castRay(start, direction * (distance + reachAlong(stood, half, direction)))
    if not hit then
        return duration
    end
    local normal = hit.Normal
    local seat = hit.Position:Dot(normal) + reachAlong(stood, half, normal)
    local function clear(time)
        return (start + slid(velocity, acceleration, settle, settleTime, time)):Dot(normal) >= seat
    end
    if clear(duration) then
        return duration
    end
    local low, high = 0, duration
    for _ = 1, TIME_STEPS do
        local middle = (low + high) / 2
        if clear(middle) then
            low = middle
        else
            high = middle
        end
    end
    return low
end

-- Puts a standing carved piece on a path of its own. Its stand-in is there already.
local function launch(play, index, path, built)
    play.display.wake(index)
    play.awake += 1
    play.hidden += 1
    play.path[index] = path
    play.pathStart[index] = play.clock
    play.pathBuilt[index] = built
    play.lastFrame[index] = stoodAt(play, index)
    if not built then
        table.insert(play.buildQueue, index)
    end
    play.state[index] = FLYING
    table.insert(play.flying, index)
    play.supportStale = true
end

-- The loose side of a sloping cut, with no Push Apart: `along` is the speed its Push
-- Along gives it. All its pieces take one slide, so a side that is in pieces leaves as
-- one.
local function slideOff(play, indices, slash, downhill, sine, cosine, along)
    local gravity = play:_rolled(indices[1])
    local accel = gravity * (sine - SLIDE_FRICTION * cosine)
    -- It falls onto the cut first: the kerf, straight down.
    local drop = slash.kerf / math.max(cosine, TINY)
    local settle = UP * -drop
    local settleTime = math.sqrt(2 * drop / math.max(gravity, TINY))
    local slides = downhill ~= nil and accel > LEAST_SLIDE
    if not slides and along <= 0 then
        for _, index in ipairs(indices) do
            play:_rolled(index)
            local stood = stoodAt(play, index)
            local lead = Trajectory.slide(stood.Position, ZERO, stood.Rotation, ZERO, settleTime, settle, settleTime)
            launch(play, index, Trajectory.settled(lead, UP), true)
        end
        return
    end

    local velocity = slash.heading * along
    local acceleration = ZERO
    local duration = MOST_SLIDE
    if slides then
        acceleration = downhill * accel
        local length = overhang(play, indices, downhill)
        local start = velocity:Dot(downhill)
        duration = math.min(duration, (-start + math.sqrt(start * start + 2 * accel * length)) / accel)
    end
    if along > 0 then
        duration = math.min(duration, overhang(play, indices, slash.heading) / along)
    end
    for _, index in ipairs(indices) do
        play:_rolled(index)
        local stood = stoodAt(play, index)
        local own = clearFor(play, index, velocity, acceleration, settle, settleTime, duration)
        local lead = Trajectory.slide(stood.Position, velocity, stood.Rotation, acceleration, own, settle, settleTime)
        local finish = stood.Position + slid(velocity, acceleration, settle, settleTime, own)
        local leave = velocity + acceleration * own
        -- Over the edge it tips forward, about the level axis across the way it leaves.
        local level = Vector3.new(leave.X, 0, leave.Z)
        local spin = ZERO
        if level.Magnitude > TINY then
            spin = UP:Cross(level.Unit) * (play.settings.rollTumble() * TIP_SHARE)
        end
        launch(play, index, Trajectory.led(lead, Trajectory.ballistic(finish, leave, stood.Rotation, spin)), false)
    end
end

-- Lets go of the sides of one part's cut. group = { slash, sides = { [1], [-1] }, first
-- }.
local function release(play, group, cut)
    local slash = group.slash
    local sides = group.sides
    -- A blade that ended inside the part left it in one piece: nothing is let go.
    if #sides[1] == 0 or #sides[-1] == 0 then
        return
    end
    local gravity = play:_rolled(group.first)
    local along = 0
    if cut.pushAlong > LEAST_PUSH then
        along = Fields.throwSpeed(cut.pushAlong, gravity)
    end
    local apart = 0
    if cut.pushApart > LEAST_PUSH then
        apart = Fields.throwSpeed(cut.pushApart, gravity)
    end
    local over, downhill, sine, cosine = Blade.slope(slash)
    if over == 0 then
        if along > 0 or apart > 0 then
            for side = -1, 1, 2 do
                for _, index in ipairs(sides[side]) do
                    play:_push(index, slash.heading * along + slash.normal * (side * apart))
                end
            end
        end
        return
    end
    local loose = sides[over]
    if apart > 0 then
        for _, index in ipairs(loose) do
            play:_push(index, slash.heading * along + slash.normal * (over * apart))
        end
        return
    end
    slideOff(play, loose, slash, downhill, sine, cosine, along)
end

-- The sides of a cut that lie where their piece fell or fly as it flew: a push throws
-- each to its own side.
local function throwLoose(play, record, kicked)
    local cut = record.cut
    for index, piece in ipairs(play.pieces) do
        local slash = piece.slash
        local state = play.state[index]
        if
            slash
            and slash.by == record
            and piece.side
            and (state == LANDED or state == FLYING)
            and not kicked[index]
        then
            kicked[index] = true
            local gravity = play:_rolled(index)
            local push = ZERO
            if cut.pushAlong > LEAST_PUSH then
                push += slash.heading * Fields.throwSpeed(cut.pushAlong, gravity)
            end
            if cut.pushApart > LEAST_PUSH then
                push += slash.normal * (piece.side * Fields.throwSpeed(cut.pushApart, gravity))
            end
            if push.Magnitude > TINY then
                play:_push(index, push)
                play:_takeTime(record)
            end
        end
    end
end

-- Shows every part this Force cut and lets its sides go.
local function letGo(play, record, kicked)
    throwLoose(play, record, kicked)
    local groups = {}
    local ordered = {}
    for index, piece in ipairs(play.pieces) do
        local slash = piece.slash
        if slash and slash.by == record and play.state[index] == RESTING and not play.pendingPush[index] then
            local group = groups[slash]
            if not group then
                group = { slash = slash, sides = { [1] = {}, [-1] = {} }, first = index }
                groups[slash] = group
                table.insert(ordered, group)
            end
            if piece.side then
                play.crackFrame[index] = stoodAt(play, index)
                kicked[index] = true
                -- A fixed side stands whatever the cut: a part with a slot, or a ground's
                -- patch.
                if not piece.fixed then
                    table.insert(group.sides[piece.side], index)
                end
            end
        end
    end
    for _, group in ipairs(ordered) do
        play.display.wake(group.first)
        play.hidden += 1
        release(play, group, record.cut)
    end
    if #ordered > 0 then
        play:_takeTime(record)
    end
end

-- The bits the Force's front has reached go, along the way it heads.
local function throwBits(play, record, kicked)
    local field = record.field
    local strength = record.strength
    local heading = Fields.heading(field, strength < 0)
    local origin = field.origin.Position
    local axis = field.origin.LookVector
    local random = play.settings.random
    for index, piece in ipairs(play.pieces) do
        local slash = piece.slash
        local state = play.state[index]
        if
            piece.bit
            and slash.by == record
            and not kicked[index]
            and (state == RESTING or state == LANDED or state == FLYING)
            and not play.pendingPush[index]
        then
            local distance = math.clamp((play:_position(index) - origin):Dot(axis), field.inner, field.range)
            if distance <= record.front then
                kicked[index] = true
                local spread = 1 + record.variation * (random() * 2 - 1)
                local throw = strength * Fields.kept(record.falloff, distance / field.range) * spread
                local speed = Fields.throwSpeed(throw, play:_rolled(index))
                local stray = slash.normal * ((random() * 2 - 1) * BIT_STRAY * speed)
                play:_push(index, heading * speed + stray)
            end
        end
    end
end

function Slash.kick(play, record, kicked)
    if not record.cut then
        return
    end
    local shown = play.slashed
    if not shown then
        shown = setmetatable({}, { __mode = "k" })
        play.slashed = shown
    end
    if not shown[record] then
        shown[record] = true
        letGo(play, record, kicked)
    end
    throwBits(play, record, kicked)
end

return Slash
