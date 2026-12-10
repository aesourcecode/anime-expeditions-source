--[[
    Driven  -  the pieces of a play that a Continuous Force is carrying (wind, a tornado, a pull).
    Part of Reactor/Play, split out for size: it reads and writes the play's own tables.

    A Continuous Force is a flow: its Strength is the speed, in studs per second, it carries a
    piece at, along the direction Force/Fields gives. A carried piece takes up that speed within
    a fraction of a second (GRIP). Gravity still holds it down unless the flow rises: a wind along
    the ground rolls pieces over it, while a rising flow carries a piece up at the flow's own
    speed, slower where the Force has faded, until the piece leaves the shape and falls.
    Each piece is stepped live, one floor ray and one wall ray a step, only while a Force holds
    it; when none does it is put back on a built path (Play:_launch) and lands like any other.

    A carried piece's way is kept (play.track[index] = { frames, times }: a pose every
    TRACK_EVERY seconds from the moment a Force took hold of it, thinned when it grows long),
    so that Reactor/After's Return can take it back the way it came, round the tornado and
    all. A piece a Force let go and takes up again out of the same flight keeps one way, the
    flight between included. Play:_launch drops the way of a piece that is launched from
    anywhere but where a Force let it go: a Return would jump from one to the other.

    capture(play, record) takes in the pieces a Continuous record has reached.
    poseAt(track, seconds) -> the pose `seconds` after the Force took hold.
    step(play, dt, count) advances every driven piece and adds its pose to the play's move lists
    from position count + 1; returns the new count.
]]

local Fields = require(script.Parent.Parent.Force.Fields)
local Trajectory = require(script.Parent.Parent.Rocks.Trajectory)

local RESTING = 0
local FLYING = 1
local LANDED = 2
local GONE = 3
local DRIVEN = 4

local ZERO = Vector3.new(0, 0, 0)
local TINY = 1e-4
-- A carried piece's way: a pose this often, and at most this many before every other
-- goes.
local TRACK_EVERY = 0.05
local TRACK_MOST = 160
-- Steps of at most this long, and no more than a few a frame.
local STEP_SECONDS = 1 / 60
local MAX_STEPS = 3
-- How fast a piece takes up the Force's speed, per second.
local GRIP = 6
-- How far below a piece the floor ray looks beyond the piece's own half height.
local FLOOR_MARGIN = 0.1
-- A flow whose upward part is at least this share of its speed spares a piece gravity
-- altogether; a level flow spares none.
local LIFTING_SHARE = 0.25
-- Turbulence: how fast the gusts change, and how far apart two pieces' gusts are.
local GUST_RATE = 1.7
local GUST_SPREAD = 0.37

local Driven = {}

Driven.STATE = DRIVEN

-- How far a turned box reaches along a unit direction.
local function support(rotation, halfExt, direction)
    return math.abs(rotation.XVector:Dot(direction)) * halfExt.X
        + math.abs(rotation.YVector:Dot(direction)) * halfExt.Y
        + math.abs(rotation.ZVector:Dot(direction)) * halfExt.Z
end

-- What the Continuous Forces of a play ask of a piece at `position`: the velocity to
-- carry it at, the share of gravity it is spared (0 for a level flow, 1 for one that
-- rises), and whether any Force holds it at all.
local function flowAt(play, index, position)
    local piece = play.pieces[index]
    local velocity = ZERO
    local held = false
    for record in pairs(play.kicks) do
        if record.actsAs == "Continuous" and not record.ended then
            local strength = record.strength
            local direction, distance, distance01 = Fields.sample(record.field, position, strength < 0)
            if direction and distance <= record.front then
                local share = Fields.kept(record.falloff, distance01)
                    * Fields.sizeShare(piece.size, record.sizeResponse)
                local gust = 1
                if record.turbulence > 0 then
                    gust = 1
                        + record.turbulence
                            * 2
                            * math.noise(play.clock * GUST_RATE, index * GUST_SPREAD, record.seed * 10)
                end
                velocity += direction * (math.abs(strength) * share * gust)
                held = true
            end
        end
    end
    local speed = velocity.Magnitude
    local rising = 0
    if speed > TINY then
        rising = math.clamp(velocity.Y / (speed * LIFTING_SHARE), 0, 1)
    end
    return velocity, rising, held
end

-- Takes a piece that is out of place off its path and into the flow, from where it is.
-- Adds a pose to a way, `seconds` after its start. One that has grown long keeps every
-- other.
local function note(track, seconds, frame)
    table.insert(track.frames, frame)
    table.insert(track.times, seconds)
    track.due = seconds + track.every
    if #track.frames <= TRACK_MOST then
        return
    end
    local frames, times = {}, {}
    for place = 1, #track.frames, 2 do
        table.insert(frames, track.frames[place])
        table.insert(times, track.times[place])
    end
    if times[#times] ~= seconds then
        table.insert(frames, frame)
        table.insert(times, seconds)
    end
    track.frames = frames
    track.times = times
    track.every *= 2
end

function Driven.poseAt(track, seconds)
    local frames, times = track.frames, track.times
    local last = #times
    if seconds <= times[1] then
        return frames[1]
    elseif seconds >= times[last] then
        return frames[last]
    end
    local low, high = 1, last
    while high - low > 1 do
        local middle = (low + high) // 2
        if times[middle] <= seconds then
            low = middle
        else
            high = middle
        end
    end
    return frames[low]:Lerp(frames[high], (seconds - times[low]) / (times[high] - times[low]))
end

-- The way of a piece a Force takes hold of at `frame`. Out of the flight the last Force
-- let it go into, it carries on with the way it has, the flight so far added to it.
local function wayFrom(play, index, frame, elapsed)
    local track = play.track[index]
    if not track or track.releasedAt ~= play.pathStart[index] then
        play.track[index] =
            { frames = { frame }, times = { 0 }, every = TRACK_EVERY, due = TRACK_EVERY, started = play.clock }
        return
    end
    local released = track.releasedAt - track.started
    local flown = track.every
    while flown < elapsed do
        note(track, released + flown, Trajectory.evaluate(play.path[index], flown, play.gravity[index]))
        flown += track.every
    end
    note(track, released + elapsed, frame)
    track.releasedAt = nil
end

local function enter(play, index)
    -- Its place and speed are read off its flight: the whole path, not the arc that knows
    -- no ground.
    play:_buildPath(index)
    local elapsed = play.clock - play.pathStart[index]
    local gravity = play.gravity[index]
    local frame = Trajectory.evaluate(play.path[index], elapsed, gravity)
    wayFrom(play, index, frame, elapsed)
    local velocity, spin = Trajectory.velocity(play.path[index], elapsed, gravity)
    if spin.Magnitude < TINY then
        spin = play.path[index].segs[1].w
    end
    play.drivePosition[index] = frame.Position
    play.driveRotation[index] = frame.Rotation
    play.driveVelocity[index] = velocity
    play.driveSpin[index] = spin
    play.state[index] = DRIVEN
    table.insert(play.driven, index)
end

-- What a Continuous record would do to a piece that was at `position`: whether it would
-- carry it (faster than the piece's Hold), and whether its front is still on its way
-- there.
local function reaches(play, record, index, position, pulls)
    local direction, distance, distance01 = Fields.sample(record.field, position, pulls)
    if not direction then
        return false, false
    end
    if distance > record.front then
        return false, true
    end
    local speed = math.abs(record.strength)
        * Fields.kept(record.falloff, distance01)
        * Fields.sizeShare(play.pieces[index].size, record.sizeResponse)
    return speed > play:_holdOf(index), false
end

-- The pieces a Continuous record has reached: a resting one is woken (it joins the flow
-- on a later frame, once it has its stand-in), one already out of place joins now. A
-- Force that would carry a piece no faster than Hold leaves it be. The play's wait is
-- held up (play.held, Reactor/Follow) by a piece inside the shape that the front has yet
-- to reach, and by one that lies outside the flow while its own place is inside: gone
-- back there it would be carried off again.
function Driven.capture(play, record)
    local pulls = record.strength < 0
    for index, piece in ipairs(play.pieces) do
        local state = play.state[index]
        if state ~= DRIVEN and state ~= GONE then
            local carried, awaited = reaches(play, record, index, play:_position(index), pulls)
            if carried then
                if state == RESTING then
                    play:_push(index, ZERO)
                elseif state == FLYING or state == LANDED then
                    enter(play, index)
                end
                play:_takeTime(record)
            elseif awaited then
                play.held = true
            elseif state ~= RESTING and reaches(play, record, index, piece.rest.Position, pulls) then
                play.held = true
            end
        end
    end
end

-- One step of one piece. Returns its new position, velocity and rotation.
local function advance(play, index, position, velocity, rotation, flow, spared, stepSeconds)
    local piece = play.pieces[index]
    local gravity = play.gravity[index]
    velocity += (flow - velocity) * math.min(GRIP * stepSeconds, 1)
    velocity += Vector3.new(0, -gravity * (1 - spared) * stepSeconds, 0)
    local move = velocity * stepSeconds

    -- Walls: what lies ahead along the level part of the move.
    local level = Vector3.new(move.X, 0, move.Z)
    local levelDistance = level.Magnitude
    if levelDistance > TINY then
        local ahead = level / levelDistance
        local wall = play.castRay(position, ahead * (levelDistance + support(rotation, piece.halfExt, ahead)))
        if wall then
            local into = move:Dot(wall.Normal)
            if into < 0 then
                move -= wall.Normal * into
            end
            local speedInto = velocity:Dot(wall.Normal)
            if speedInto < 0 then
                velocity -= wall.Normal * speedInto
            end
        end
    end

    -- Floor: the piece may not sink below its own half height above what is under it.
    local halfHeight = support(rotation, piece.halfExt, Vector3.new(0, 1, 0))
    local floor = play.castRay(position, Vector3.new(0, -(halfHeight + math.max(-move.Y, 0) + FLOOR_MARGIN), 0))
    if floor then
        local lowest = floor.Position.Y + halfHeight
        if position.Y + move.Y < lowest then
            move = Vector3.new(move.X, lowest - position.Y, move.Z)
            if velocity.Y < 0 then
                velocity = Vector3.new(velocity.X, 0, velocity.Z)
            end
        end
    end

    local spin = play.driveSpin[index]
    local turn = spin.Magnitude
    if turn * stepSeconds > TINY then
        rotation = CFrame.fromAxisAngle(spin / turn, turn * stepSeconds) * rotation
    end
    return position + move, velocity, rotation
end

function Driven.step(play, dt, count)
    local driven = play.driven
    if #driven == 0 or dt <= 0 then
        return count
    end
    local steps = math.clamp(math.ceil(dt / STEP_SECONDS), 1, MAX_STEPS)
    local stepSeconds = dt / steps
    local place = 1
    while place <= #driven do
        local index = driven[place]
        local position = play.drivePosition[index]
        local velocity = play.driveVelocity[index]
        local rotation = play.driveRotation[index]
        local held = true
        for _ = 1, steps do
            local flow, spared, inside = flowAt(play, index, position)
            if not inside then
                held = false
                break
            end
            position, velocity, rotation = advance(play, index, position, velocity, rotation, flow, spared, stepSeconds)
        end

        local frame = rotation + position
        play.lastFrame[index] = frame
        local track = play.track[index]
        local carried = play.clock - track.started
        if held then
            if carried >= track.due then
                note(track, carried, frame)
            end
            play.drivePosition[index] = position
            play.driveVelocity[index] = velocity
            play.driveRotation[index] = rotation
            count += 1
            play.moveIndices[count] = index
            play.moveFrames[count] = frame
            place += 1
        else
            -- No Force holds it any more: back onto a built path, from here, at this
            -- speed.
            local last = #driven
            driven[place] = driven[last]
            driven[last] = nil
            play.state[index] = LANDED
            -- Its way ends where its flight begins: Play:_launch keeps a way marked so.
            note(track, carried, frame)
            track.kept = true
            track.releasedAt = play.clock
            play:_launch(index, frame, velocity, play.driveSpin[index])
        end
    end
    return count
end

return Driven
