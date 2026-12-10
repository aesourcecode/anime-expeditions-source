--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Play  -  one disturbed Reactor: which pieces are out of place, on what paths, and what happens once
    they rest (Fade and Return: Reactor/After; what Forces do: Reactor/Follow, mixed in). Logic only:
    instances through `display`, the world through `castRay`, so it runs under the luau CLI.
    A piece: { rest = CFrame, halfExt = Vector3, size = number, reach = number }. States: RESTING
    (never pushed), FLYING (on a path), LANDED, GONE, DRIVEN (carried by a Continuous Force,
    Reactor/Driven). A push flies a plain arc at once, replaced by the built path (Rocks/Trajectory)
    within the frame's budget. A Force's strength and Hold are distances in studs.
    With Collapse, a piece with no chain of standing neighbours to a support falls (Reactor/Support).
    Cracked ground (Reactor/Crack): a fixed piece is never pushed; a crust piece an Impulse does not
    throw is stood a little out of place and stays RESTING.
    settings: Hold, HoldSpread, Collapse, isAnchored(index), After ("Stay" | "Fade" | "Return"),
    AfterDelay, AfterTime, closes, MaxPieces, MaxAirTime, wakeBudget, buildBudget, rollGravity(),
    rollBounciness(), rollFriction(), rollTumble(), random().
    display: wake(index) -> stand-ins made, move(indices, frames, count), drop(index), restore(index).
    Play:place() stands every piece up as a stand-in at once. step(dt) -> "active", "dormant" (the
    pieces lie still, nothing more without a new Force) or "done" (all back; throw the play away).
    AfterDelay counts from when nothing moves; a live Force that may yet move a piece holds it.
]]

local Trajectory = require(script.Parent.Parent.Rocks.Trajectory)
local Driven = require(script.Parent.Driven)
local Support = require(script.Parent.Support)
local After = require(script.Parent.After)
local Crack = require(script.Parent.Crack)
local Follow = require(script.Parent.Follow)

local RESTING = 0
local FLYING = 1
local LANDED = 2
local GONE = 3
local DRIVEN = Driven.STATE

local ZERO = Vector3.new(0, 0, 0)
local UP = Vector3.new(0, 1, 0)
local TINY = 1e-4
-- The least a play's Max Air Time counts as.
local LEAST_AIR_TIME = 1
-- How far above a surface a piece buried past its middle starts its flight.
local SURFACE_MARGIN = 0.02

local Play = {}
Play.__index = Play
-- watch, strike, kickAgain, _takeTime, _applyImpulse and _followForces: what Forces do to
-- a play.
for name, method in pairs(Follow.methods) do
    Play[name] = method
end

function Play.new(pieces, settings, display, castRay)
    local self = setmetatable({}, Play)
    self.pieces = pieces
    self.settings = settings
    self.display = display
    self.castRay = castRay
    -- A piece whose built path meets no ground within this many seconds is taken away
    -- then.
    self.airTime = math.max(settings.MaxAirTime, LEAST_AIR_TIME)
    -- Rocks/Trajectory.build's rules for a piece: off walls, from rest (on or in the
    -- ground), ground looked for through its air time, and a roll off an edge falls on.
    self.pathRules = { offWalls = true, fromRest = true, airTime = self.airTime, offEdges = true }
    self.clock = 0
    self.state = table.create(#pieces, RESTING)
    -- Per piece, set at its first launch.
    self.path = {}
    self.pathStart = {}
    self.pathBuilt = {}
    self.gravity = {}
    self.bounciness = {}
    self.friction = {}
    self.lastFrame = {}
    self.landedAfter = {}
    self.holdOf = {}
    -- Reactor/Support's graph, and whether pieces have left since it was last walked.
    self.support = nil
    self.supportStale = false
    -- record -> the pieces it has already reached.
    self.kicks = {}
    self.flying = {}
    -- The pieces a Continuous Force carries, and their live state (Reactor/Driven).
    self.driven = {}
    -- index -> the way a Continuous Force carried the piece (Reactor/Driven).
    self.track = {}
    self.drivePosition = {}
    self.driveRotation = {}
    self.driveVelocity = {}
    self.driveSpin = {}
    self.pendingWake = {}
    self.pendingPush = {}
    -- Cracked ground (Reactor/Crack): the pieces queued or stood out of place, and their
    -- poses.
    self.cracked = {}
    self.crackPower = {}
    self.crackFrame = {}
    self.pendingCrack = {}
    -- record -> true while its later crack is being cut (Reactor/Recrack): that Force
    -- leaves the crust alone until then and kicks it late. "all" while a blade's later
    -- cut is made (Recarve).
    self.recracking = {}
    self.buildQueue = {}
    self.moveIndices = {}
    self.moveFrames = {}
    self.moveCount = 0
    -- Pieces with a stand-in, and pieces whose original is hidden (a faded piece is still
    -- hidden).
    self.awake = 0
    self.hidden = 0
    -- True once Play:place has stood every piece up as a stand-in.
    self.placed = false
    self.phase = "live"
    self.phaseTime = 0
    self.idleFor = 0
    -- held: a live Force may yet move a piece. busy: something moves, is to come or is on
    -- its way back (Reactor/Wounds waits on it).
    self.held = false
    self.busy = false
    -- The time sources of the Forces that moved a piece (record.time, record.ownTime);
    -- the play steps by the slowest.
    self.times = {}
    return self
end

-- Where a piece is for a Force: cracked ground at rest, a piece standing out of place
-- where it stands.
function Play:_position(index)
    if self.state[index] == RESTING then
        local piece = self.pieces[index]
        return ((not piece.strike and self.crackFrame[index]) or piece.rest).Position
    end
    return self.lastFrame[index].Position
end

local function randomAxis(random)
    local axis = Vector3.new(random() * 2 - 1, random() * 2 - 1, random() * 2 - 1)
    if axis.Magnitude < TINY then
        return UP
    end
    return axis.Unit
end

-- A piece's own Hold: the Reactor's, spread by HoldSpread, rolled the first time it is
-- asked for.
function Play:_holdOf(index)
    local hold = self.holdOf[index]
    if hold == nil then
        local settings = self.settings
        hold = settings.Hold * (1 + settings.HoldSpread * (settings.random() * 2 - 1))
        self.holdOf[index] = hold
    end
    return hold
end

-- A piece's own gravity, bounciness and friction, rolled the first time they are asked
-- for.
function Play:_rolled(index)
    local settings = self.settings
    if self.gravity[index] == nil then
        self.gravity[index] = settings.rollGravity()
        self.bounciness[index] = settings.rollBounciness()
        self.friction[index] = settings.rollFriction()
    end
    return self.gravity[index]
end

-- Puts a piece on a plain arc from `frame` and queues the whole path for building.
function Play:_launch(index, frame, velocity, spin)
    local settings = self.settings
    -- Only a flight that starts where a Force let the piece go has that Force's way
    -- before it.
    local track = self.track[index]
    if track and not track.kept then
        self.track[index] = nil
    elseif track then
        track.kept = nil
    end
    self:_rolled(index)
    if spin.Magnitude < TINY then
        spin = randomAxis(settings.random) * settings.rollTumble()
    end
    self.path[index] = Trajectory.ballistic(frame.Position, velocity, frame.Rotation, spin)
    self.pathStart[index] = self.clock
    self.pathBuilt[index] = false
    self.lastFrame[index] = frame
    table.insert(self.buildQueue, index)
    if self.state[index] ~= FLYING then
        self.state[index] = FLYING
        table.insert(self.flying, index)
    end
end

-- Where a resting piece starts its flight: from `stood` (a crack moved it) or its rest;
-- one buried past its middle starts just above the surface, or its flight would never
-- land.
function Play:_surfaced(index, stood)
    local piece = self.pieces[index]
    local rest = stood or piece.rest
    local reach = Support.worldHalf(piece).Y + SURFACE_MARGIN + Crack.buried(piece, rest.Position) + (piece.under or 0)
    local over = self.castRay(rest.Position + UP * reach, UP * -reach)
    if not over then
        return rest
    end
    return rest + UP * (over.Position.Y - rest.Position.Y + SURFACE_MARGIN)
end

-- A push on one piece. A resting piece waits for its stand-in; a moving one is
-- re-launched now.
function Play:_push(index, push)
    local state = self.state[index]
    if state == GONE or self.pieces[index].fixed then
        return
    end
    if state == RESTING then
        if self.placed then
            -- Its stand-in stands there already: it goes now, and counts against no cap.
            self:_launch(index, self:_surfaced(index, self.crackFrame[index]), push, ZERO)
            self.supportStale = true
            return
        end
        if self.pendingPush[index] then
            self.pendingPush[index] += push
            return
        end
        if self.awake + #self.pendingWake >= self.settings.MaxPieces then
            return
        end
        self.pendingPush[index] = push
        table.insert(self.pendingWake, index)
        return
    end
    if state == DRIVEN then
        self.driveVelocity[index] += push
        return
    end
    self:_buildPath(index)
    local elapsed = self.clock - self.pathStart[index]
    local gravity = self.gravity[index]
    local frame = Trajectory.evaluate(self.path[index], elapsed, gravity)
    local velocity, spin = Trajectory.velocity(self.path[index], elapsed, gravity)
    self:_launch(index, frame, velocity + push, spin)
end

-- Stand-ins for the pieces waiting to move, until the frame's budget of new stand-ins is
-- spent.
function Play:_wakePending()
    local pending = self.pendingWake
    local budget = self.settings.wakeBudget
    local taken = 0
    local made = 0
    while taken < #pending and made < budget do
        taken += 1
        local index = pending[taken]
        local push = self.pendingPush[index]
        self.pendingPush[index] = nil
        made += self.display.wake(index) or 1
        self.awake += 1
        self.hidden += 1
        -- A cracked piece flies from where it was stood, or from the surface over that.
        self:_launch(index, self:_surfaced(index, self.crackFrame[index]), push, ZERO)
    end
    if taken == 0 then
        return
    end
    self.supportStale = true
    local remaining = {}
    for position = taken + 1, #pending do
        table.insert(remaining, pending[position])
    end
    self.pendingWake = remaining
end

-- Lets go of every standing piece that has lost its last chain to something that carries
-- it. Those wake over the next frames like any other, and may bring more down in their
-- turn.
function Play:_collapse()
    self.supportStale = false
    local settings = self.settings
    if not settings.Collapse then
        return
    end
    if not self.support then
        self.support = Support.build(self.pieces, settings.isAnchored)
    end
    local fallen = Support.unsupported(self.support, function(index)
        return self.state[index] == RESTING and self.pendingPush[index] == nil
    end)
    for _, index in ipairs(fallen) do
        self:_push(index, ZERO)
    end
end

-- The whole path of one flying piece in place of its plain arc, now, whatever the budget.
-- Nothing to do for a piece whose path is built or that does not fly.
function Play:_buildPath(index)
    if self.state[index] ~= FLYING or self.pathBuilt[index] then
        return
    end
    -- The flight is the last stretch of an unbuilt path: a slide may lead it.
    local plain = self.path[index]
    local start = plain.segs[#plain.segs]
    local built = Trajectory.build(
        start.p0,
        start.v0,
        start.rot0,
        start.w,
        self.pieces[index].halfExt,
        1,
        self.gravity[index],
        self.bounciness[index],
        self.friction[index],
        self.castRay,
        self.pathRules
    )
    if plain.lead then
        built = Trajectory.led(plain.lead, built)
    end
    self.path[index] = built
    self.pathBuilt[index] = true
end

-- Whole paths in place of plain arcs, as many as the frame's budget allows.
function Play:_buildPaths()
    local queue = self.buildQueue
    local taken = math.min(#queue, self.settings.buildBudget)
    if taken == 0 then
        return
    end
    for position = 1, taken do
        self:_buildPath(queue[position])
    end
    local remaining = {}
    for position = taken + 1, #queue do
        table.insert(remaining, queue[position])
    end
    self.buildQueue = remaining
end

-- Hands this frame's poses (flying, then driven pieces) to the display in one go, cut to
-- `count` so they can go straight to BulkMoveTo.
function Play:_flush(count)
    local indices = self.moveIndices
    local frames = self.moveFrames
    for position = count + 1, self.moveCount do
        indices[position] = nil
        frames[position] = nil
    end
    self.moveCount = count
    if count > 0 then
        self.display.move(indices, frames, count)
    end
end

-- Returns how many poses it listed.
function Play:_moveFlying()
    local flying = self.flying
    local count = 0
    local position = 1
    while position <= #flying do
        local index = flying[position]
        -- A piece a Continuous Force took over is dropped from the list here.
        if self.state[index] ~= FLYING then
            local last = #flying
            flying[position] = flying[last]
            flying[last] = nil
            continue
        end
        local path = self.path[index]
        local elapsed = self.clock - self.pathStart[index]
        -- A lost piece leaves before it is listed: one gone stand-in stops the whole
        -- move.
        if self.pathBuilt[index] and path.restT == math.huge and elapsed > self.airTime then
            local last = #flying
            flying[position] = flying[last]
            flying[last] = nil
            self.state[index] = GONE
            self.display.drop(index)
            self.awake -= 1
            continue
        end
        local frame = Trajectory.evaluate(path, elapsed, self.gravity[index])
        self.lastFrame[index] = frame
        count += 1
        self.moveIndices[count] = index
        self.moveFrames[count] = frame

        if self.pathBuilt[index] and elapsed >= path.restT then
            local last = #flying
            flying[position] = flying[last]
            flying[last] = nil
            self.state[index] = LANDED
            self.landedAfter[index] = path.restT
        else
            position += 1
        end
    end
    return count
end

function Play:step(dt)
    self.clock += dt
    self.busy = true
    if self.phase == "fading" then
        return After.fade(self, dt)
    elseif self.phase == "returning" then
        return After.back(self, dt)
    elseif self.phase == "closing" then
        return After.close(self, dt)
    end

    self:_followForces()
    self:_wakePending()
    if self.supportStale then
        self:_collapse()
    end
    self:_buildPaths()
    self:_flush(Crack.settle(self, Driven.step(self, dt, self:_moveFlying())))

    self.busy = #self.flying > 0
        or #self.driven > 0
        or #self.pendingWake > 0
        or #self.pendingCrack > 0
        or next(self.recracking) ~= nil
        or self.held
    if self.busy then
        self.idleFor = 0
        return "active"
    end
    -- A live Force keeps the play at work, but the wait below runs from when the pieces
    -- lay still.
    local followed = next(self.kicks) ~= nil
    if self.hidden == 0 then
        return if followed then "active" else "done"
    end
    local after = self.settings.After
    -- Something to fade or to bring back: what has landed and, for a Return, what is
    -- cracked.
    local settles = self.awake > 0 and After.anyLanded(self)
    if after == "Return" and next(self.crackFrame) ~= nil then
        settles = true
    end
    -- A wound gives its ground back whatever was moved in it (After.close).
    if self.settings.closes then
        settles = true
    end
    if after == "Stay" or not settles then
        return if followed then "active" else "dormant"
    end
    self.idleFor += dt
    if self.idleFor >= self.settings.AfterDelay then
        self.phaseTime = 0
        self.phase = After.begin(self)
    end
    return "active"
end

-- Stands the whole Reactor up as stand-ins, the originals hidden, for a play whose rest
-- poses are elsewhere (Reactor/Pieces.carry). Called once, on a new play.
function Play:place()
    if self.placed then
        return
    end
    self.placed = true
    for index in ipairs(self.pieces) do
        self.display.wake(index)
        self.awake += 1
        self.hidden += 1
    end
end

-- Everything back: stand-ins removed, originals shown. A piece cut again stays out: its
-- pieces stand for it.
function Play:restore()
    for index, piece in ipairs(self.pieces) do
        if self.state[index] ~= RESTING or self.placed or self.crackFrame[index] then
            self.display.restore(index)
            self.state[index] = RESTING
            if piece.retired then
                self.state[index] = GONE
            end
        end
    end
    self.placed = false
    self.flying = {}
    self.driven = {}
    self.track = {}
    self.pendingWake = {}
    self.pendingPush = {}
    self.cracked = {}
    self.crackPower = {}
    self.crackFrame = {}
    self.pendingCrack = {}
    self.buildQueue = {}
    self.kicks = {}
    self:_flush(0)
    self.awake = 0
    self.hidden = 0
    self.phase = "live"
    self.phaseTime = 0
    self.idleFor = 0
end

Play.RESTING = RESTING
Play.FLYING = FLYING
Play.LANDED = LANDED
Play.GONE = GONE
Play.DRIVEN = DRIVEN

return Play
