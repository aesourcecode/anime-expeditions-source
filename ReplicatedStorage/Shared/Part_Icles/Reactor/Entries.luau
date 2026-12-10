--[[
    Entries  -  the entry of a Reactor that is not at rest: its play, its display and its place
    on the engine's list. Part of the Reactor mixin (Reactor/init), split out for size: every
    function takes the Particle table as `self` and reads and writes the two tables init keeps
    on it, _reactorPlays (reactor -> entry) and _reactorCutting (reactor -> cutting state).

    An entry is { reactor, group, play, pData or nil, cracksAgain, pieceCount, breaks, cracks,
    wounds, cutBy }: breaks is whether the Reactor's Break gives a part pieces of its own, cutBy
    the Force its first cut was made for.
    play is over every part but the grounds: a plain block-shaped part of a Reactor with
    Break = "Shards" and Shard Pattern "Cracks" is never cut whole. Its cracks are wounds
    (Reactor/Wounds, entry.wounds; nil for a Reactor without grounds), each with a play of its
    own, and what is intact of it is drawn by Reactor/GroundDisplay. A Reactor stood up
    somewhere else (an emit at an origin) has no grounds: all of it is in the one play.
    A cutting state is { records, place, emitCtx, owner, ticket }: what waits for a Reactor's
    shards, and the pass its cut is one of (Reactor/Batch; nil for a cut nobody was told for).
    An entry may have an owner (Reactor/Owned): its reactor is then the emitted copy of a mesh
    part-icle that a Force has reached (Reactor/HandOver), not a Reactor of the user's. Its
    settings are the owner's, it has no grounds, its play is listed under the part-icle's own
    item and play, and discarding it ends the copy.

    Entries.entryFor(self, reactor, emitCtx, record, owner) -> entry | nil, cutting state
        The entry of a Reactor, made if it is at rest. nil when it has no pieces or no settings.
        nil and the cutting state when its shards have to be cut first (Reactor/Shards): the
        caller leaves with that state what it wanted the entry for. `record` is the Force that
        asks, if one does; `owner` is given for a copy (above).
    Entries.resume(self, entry) -> boolean   puts a play back on the engine's list; false when
                                             the particle cap refused it
    Entries.putBack(entry)                   the Reactor as built: play restored, wounds closed
    Entries.discard(self, entry, natural)    puts it back and forgets the entry; an owned one's
                                             copy goes with it (natural: Owned.gone)
    Entries.follow(self, entry, record, late)
        A Force a Reactor that is out of place could feel: its plays follow it, and an Impulse
        cracks it. late: the Force reached the Reactor a while ago (an answer held for its
        pass, Reactor/Batch), so an Impulse strikes at once: it may be over by now.
    Entries.owe(cutting, record)             a Reactor whose shards are being cut owes this
                                             Force an entry
    Entries.step(entry, step, dt, override, frozen) -> "active" | "dormant" | "done"
        Steps the play by `step` seconds and the wounds by their own time (Reactor/Wounds).
    Entries.crackAgain(self, entry, record, kicked)
        An Impulse has reached a Reactor that is out of place: cracked ground cracks again where
        it is (Reactor/Recrack), and a Force with a Cut cuts the pieces its blade touches again
        (Reactor/Recarve). Nothing for any other Reactor and Force.
    Entries.forget(cutting)                  drops what waits for a Reactor's shards
    Entries.emitOrigin(emitCtx) -> origin, fullPose | nil
    Entries.prepare(self, item)              cuts a Reactor's shards ahead (PrepareReactor),
                                             and asks the engine which of its meshes it cuts
]]

local RangeMod = require(script.Parent.Parent.Range)
local Play = require(script.Parent.Play)
local Pieces = require(script.Parent.Pieces)
local Support = require(script.Parent.Support)
local Display = require(script.Parent.Display)
local Shards = require(script.Parent.Shards)
local CutPlan = require(script.Parent.CutPlan)
local Recrack = require(script.Parent.Recrack)
local Recarve = require(script.Parent.Recarve)
local Wounds = require(script.Parent.Wounds)
local Owned = require(script.Parent.Owned)
local Patches = require(script.Parent.Patches)
local GroundDisplay = require(script.Parent.GroundDisplay)
local Batch = require(script.Parent.Batch)

-- Pieces given a stand-in, and paths built, per Reactor per frame.
local WAKE_BUDGET = 100
local BUILD_BUDGET = 150
-- A piece is carried by the world when something that is not its Reactor lies this close
-- under it.
local ANCHOR_REACH = 0.3
-- No strip of a ground between two wounds, or a wound and its edge, is thinner than this.
local GROUND_SNAP = 2

local Entries = {}

local function playSettings(data, isAnchored)
    return {
        Hold = data.Hold,
        HoldSpread = data.HoldSpread,
        Collapse = data.Collapse,
        isAnchored = isAnchored,
        After = data.After,
        AfterDelay = data.AfterDelay,
        AfterTime = data.AfterTime,
        MaxPieces = data.MaxPieces,
        MaxAirTime = data.MaxAirTime,
        wakeBudget = WAKE_BUDGET,
        buildBudget = BUILD_BUDGET,
        random = math.random,
        rollGravity = function()
            return RangeMod.RandomValueFromRange(data.Gravity)
        end,
        rollBounciness = function()
            return RangeMod.RandomValueFromRange(data.Bounciness)
        end,
        rollFriction = function()
            return RangeMod.RandomValueFromRange(data.Friction)
        end,
        rollTumble = function()
            return math.rad(RangeMod.RandomValueFromRange(data.TumbleSpeed))
        end
    }
end

-- A Reactor's own frame, which an origin stands in for.
local function hostFrame(reactor)
    if reactor:IsA("Model") then
        return reactor:GetPivot()
    end
    return reactor.CFrame
end

-- Where an emit puts the Reactor: an origin and whether its rotation counts, or nil in
-- place.
function Entries.emitOrigin(emitCtx)
    if not emitCtx then
        return nil
    end
    local origin = nil
    if emitCtx.EventOriginResolver then
        origin = emitCtx.EventOriginResolver()
    end
    origin = origin or emitCtx.EventOriginCF
    if not origin then
        return nil
    end
    return origin, emitCtx.UseFullOrigin == true
end

-- Whether a Reactor's plain blocks are grounds: cracked where they are struck, never cut
-- whole. The copy of a part-icle that reacted is never one (GetDataRig.readReacting:
-- NoGrounds).
local function hasGrounds(data, emitCtx)
    return data.Break == "Shards"
        and data.ShardPattern == "Cracks"
        and Entries.emitOrigin(emitCtx) == nil
        and not data.NoGrounds
end

-- The item's Hit Filter (GetDataRig.readReactor): a ray meets only what its collision
-- group collides with, and never what it excludes. Every ray of a play is cast with these
-- params.
local function applyHitFilter(params, data)
    if data.HitGroup and data.HitGroup ~= "" then
        -- The group may have been deleted in the collision editor since it was picked.
        pcall(function()
            params.CollisionGroup = data.HitGroup
        end)
    end
    for _, instance in ipairs(data.HitExcludes or {}) do
        params:AddToFilter(instance)
    end
end

-- A play over some pieces of a Reactor, and its display. Rays skip the runtime's own
-- folders and, piece by piece, the originals that are hidden; the pieces still standing
-- stay solid to the ones in the air. keepOriginals: the pieces are a wound's, whose
-- ground is hidden and shown by Reactor/GroundDisplay.
local function makePlay(self, reactor, data, pieces, keepOriginals)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.RespectCanCollide = true
    params.FilterDescendantsInstances = { self:GetFolder(), self:GetPoolFolder() }
    applyHitFilter(params, data)

    local display = Display.new(pieces, self:GetFolder(), Display.serverOnly(), keepOriginals)
    local showStandIn = display.wake
    local filtered = {}
    display.wake = function(index)
        local made = showStandIn(index)
        local original = display.original(index)
        -- Cracked ground is left in the rays' way: its base stands, and its pieces land
        -- on it.
        if not filtered[original] and not Display.cracked(pieces[index]) then
            filtered[original] = true
            params:AddToFilter(original)
        end
        return made
    end
    local function castRay(origin, displacement)
        return workspace:Raycast(origin, displacement, params)
    end

    -- What carries a piece is the world under it, the Reactor itself left out of the ray.
    local worldParams = RaycastParams.new()
    worldParams.FilterType = Enum.RaycastFilterType.Exclude
    worldParams.RespectCanCollide = true
    worldParams.FilterDescendantsInstances = { reactor, self:GetFolder(), self:GetPoolFolder() }
    applyHitFilter(worldParams, data)
    local function isAnchored(index)
        local piece = pieces[index]
        if piece.fixed then
            return true
        end
        local drop = Support.worldHalf(piece).Y + ANCHOR_REACH
        return workspace:Raycast(piece.rest.Position, Vector3.new(0, -drop, 0), worldParams) ~= nil
    end

    local settings = playSettings(data, isAnchored)
    -- A wound gives its ground back when it is done, after a Fade too
    -- (Reactor/After.close).
    settings.closes = keepOriginals == true
    -- A part cut whole into cracked ground mends as a wound does, after a Fade too, and
    -- takes the After of the Force that cracks it (Reactor/Follow), which a wound's group
    -- does itself.
    if not keepOriginals then
        for _, piece in ipairs(pieces) do
            if piece.strike then
                settings.closes = true
                settings.takesAfter = true
                break
            end
        end
    end
    return Play.new(pieces, settings, display, castRay), display
end

-- The wounds of a Reactor's grounds, or nil when it has none.
local function woundsOf(self, entry, reactor, data, grounds)
    if #grounds == 0 then
        return nil
    end
    local groundDisplay = GroundDisplay.new(self:GetFolder(), Display.serverOnly(), Shards.without)
    return Wounds.new({
        grounds = grounds,
        pieceCount = data.Pieces,
        maxPieces = data.MaxPieces,
        after = data.After,
        afterDelay = data.AfterDelay,
        snap = GROUND_SNAP,
        -- A wound asked for as a Force is told shows with the rest of that pass
        -- (Reactor/Batch).
        cut = function(jobs, done)
            local ticket = Batch.take()
            Patches.cut(jobs, function(sets)
                Batch.give(ticket, function()
                    done(sets)
                end)
            end)
        end,
        play = function(pieces)
            return makePlay(self, reactor, data, pieces, true)
        end,
        draw = groundDisplay.draw,
        isCurrent = function()
            return self._reactorPlays[reactor] == entry
        end,
        revive = function()
            if not Entries.resume(self, entry) then
                Entries.discard(self, entry)
            end
        end
    })
end

-- The entry of a Reactor at rest, or nil when it has neither pieces nor grounds. With an
-- emitCtx that carries an origin the stand-ins start at that place, not at the parts.
local function newEntry(self, reactor, data, emitCtx, shardSets, owner)
    local grounds = {}
    local isGround = {}
    if hasGrounds(data, emitCtx) then
        -- Blocks that lie on each other are one ground, a skin on them a layer of it
        -- (Reactor/Layers).
        grounds, isGround = CutPlan.grounds(reactor)
    end
    local pieces = Pieces.collect(reactor, data.Break, data.Pieces, shardSets and function(part)
        return shardSets[part]
    end, function(part)
        return isGround[part] == true
    end)
    if #pieces == 0 and #grounds == 0 then
        return nil
    end
    if owner then
        Owned.mark(pieces, owner)
    end
    local origin, fullPose = Entries.emitOrigin(emitCtx)
    if origin then
        Pieces.carry(pieces, hostFrame(reactor), origin, fullPose)
    end

    local entry = {
        reactor = reactor,
        group = data.Group,
        play = makePlay(self, reactor, data, pieces, false),
        pData = nil,
        -- Reactor/Recrack: whether later Impulses crack this ground again, and those that
        -- wait to.
        cracksAgain = data.Break == "Shards" and data.ShardPattern == "Cracks",
        pieceCount = data.Pieces,
        breaks = CutPlan.byEngine(data),
        cracks = {}
    }
    entry.wounds = woundsOf(self, entry, reactor, data, grounds)
    if owner then
        Owned.adopt(entry, owner)
    end
    return entry
end

function Entries.resume(self, entry)
    if entry.pData then
        return true
    end
    -- An owned entry's play is its part-icle's: Disable, SetTimescale and a PlayHandle
    -- find it by them.
    local owner = entry.owner
    local source = owner and owner.source or entry.reactor
    local pData = {
        Type = "Reactor",
        VisualPart = nil,
        StartTime = os.clock(),
        TotalKeyFrames = 1,
        CurrentStep = -1,
        LifeTime = math.huge,
        PartLife = 0,
        Graphs = {},
        Seeds = {},
        _effectiveElapsed = 0,
        _sourceItem = source,
        _entry = entry
    }
    pData._onReclaim = function()
        if entry.pData == pData then
            entry.pData = nil
        end
    end
    self._seedTsOverride(pData, source)
    entry.pData = pData
    self:_registerEmit(pData, owner and owner.context)
    return entry.pData == pData
end

function Entries.putBack(entry)
    entry.play:restore()
    if entry.wounds then
        entry.wounds:restore()
    end
end

function Entries.discard(self, entry, natural)
    Entries.putBack(entry)
    self._reactorPlays[entry.reactor] = nil
    Owned.gone(self, entry.owner, natural == true)
end

-- `kicked` is the record's list of the pieces it has kicked in the play.
function Entries.crackAgain(self, entry, record, kicked)
    if record.actsAs ~= "Impulse" then
        return
    end
    local function isCurrent()
        return self._reactorPlays[entry.reactor] == entry
    end
    local function revive()
        if not Entries.resume(self, entry) then
            Entries.discard(self, entry)
        end
    end
    -- A Force with a Cut carves and cracks nothing; its own first cut needs no second.
    if record.cut then
        if entry.cutBy ~= record then
            Recarve.request(entry, record, kicked, isCurrent, revive)
        end
        return
    end
    if entry.cracksAgain then
        Recrack.request(entry, record, kicked, isCurrent, revive)
    end
end

function Entries.follow(self, entry, record, late)
    local play = entry.play
    local follows, kicked
    if late then
        follows, kicked = play:answer(record, record.cut ~= nil and entry.cutBy ~= record)
        -- A copy's pieces were let go as its entry was made: they move whatever the Force
        -- does.
        follows = follows or entry.owner ~= nil
    else
        follows = play:watch(record)
    end
    local wounds = entry.wounds
    if wounds then
        -- The grounds crack whatever the other parts' play is doing.
        wounds:strike(record)
        if wounds:watch(record) or wounds:busy() then
            follows = true
        end
    end
    if not follows then
        return
    end
    if not Entries.resume(self, entry) then
        Entries.discard(self, entry)
        return
    end
    Entries.crackAgain(self, entry, record, kicked or play.kicks[record])
end

function Entries.step(entry, step, dt, override, frozen)
    local status = entry.play:step(step)
    if not entry.wounds then
        return status
    end
    local woundStatus = entry.wounds:step(dt, override, frozen)
    if status == "active" or woundStatus == "active" then
        return "active"
    end
    if status == "done" and woundStatus == "done" then
        return "done"
    end
    return "dormant"
end

-- A first cut made for a Force is that Force's: the strikes of cracked ground and the
-- cuts of a blade say whose they are. Reactor/Crack tells by it the pieces a Force's
-- split reaches, Reactor/Slash the sides a Force's cut lets go.
local function cutFor(entry, record)
    entry.cutBy = record
    for _, piece in ipairs(entry.play.pieces) do
        if piece.strike and not piece.strike.by then
            piece.strike.by = record
        end
        if piece.slash and not piece.slash.by then
            piece.slash.by = record
        end
    end
end

-- Has a Reactor's missing shards cut and, when they are kept, gives it the entry it was
-- owed: stood up when an emit asked for that, following the Forces that are still alive
-- and struck once by the Impulses that are over. A restore empties the state (forget,
-- below): the cut goes on and is kept, and nobody is owed an entry any more. The engine
-- may refuse a cut at once, without yielding (a part that is not Archivable). The caller
-- has not yet said what it wanted the entry for then, so the answer waits until it has.
local function startCutting(self, reactor, data, sets, jobs, hit, record, owner)
    local state = { records = {}, place = false, emitCtx = nil, owner = owner }
    self._reactorCutting[reactor] = state
    local asked = false
    local function answer()
        if self._reactorCutting[reactor] ~= state then
            return
        end
        self._reactorCutting[reactor] = nil
        local wanted = state.place or #state.records > 0
        if not wanted or not self.Connection or not reactor.Parent or self._reactorPlays[reactor] then
            -- A copy that gets no entry is ended: nothing else would ever take it away.
            Owned.gone(self, owner, false)
            return
        end
        for _, job in ipairs(jobs) do
            sets[job.part] = Shards.get(job.part, job.key) or nil
        end
        local entry = newEntry(self, reactor, data, state.emitCtx, sets, owner)
        if not entry then
            Owned.gone(self, owner, false)
            return
        end
        self._reactorPlays[reactor] = entry
        if record then
            cutFor(entry, record)
        end
        -- A copy's pieces were let go as its entry was made (Reactor/Owned.adopt).
        local live = state.place or owner ~= nil
        if state.place then
            entry.play:place()
        end
        local kickedBy = {}
        for _, record in ipairs(state.records) do
            local struck, kicked = entry.play:answer(record, record.cut ~= nil and entry.cutBy ~= record)
            live = struck or live
            kickedBy[record] = kicked
        end
        if not live or not Entries.resume(self, entry) then
            Entries.discard(self, entry)
            return
        end
        -- The cut was made around the first of them; any other Impulse that came
        -- meanwhile cracks the ground again at its own place.
        if hit then
            Recrack.opened(entry, state.records, hit)
        end
        for _, record in ipairs(state.records) do
            Entries.crackAgain(self, entry, record, kickedBy[record])
            if entry.wounds then
                entry.wounds:strike(record)
            end
        end
    end
    -- The cut is in: the answer waits for the other cuts of its pass, if it is one of a
    -- pass.
    local function kept()
        if not asked then
            asked = true
            task.defer(kept)
            return
        end
        Batch.give(state.ticket, answer)
    end
    Shards.prepare(jobs, kept)
    asked = true
    return state
end

-- A Reactor whose shards are being cut owes this Force an entry. Told inside a pass
-- (Reactor/Batch), its cut becomes one of the pass's, and its entry waits for the others.
function Entries.owe(cutting, record)
    if not table.find(cutting.records, record) then
        table.insert(cutting.records, record)
    end
    if not cutting.ticket then
        cutting.ticket = Batch.take()
    end
end

-- The Reactor is being put back as built: nobody is owed an entry any more.
function Entries.forget(cutting)
    if cutting then
        table.clear(cutting.records)
        cutting.place = false
        cutting.emitCtx = nil
    end
end

function Entries.entryFor(self, reactor, emitCtx, record, owner)
    local entry = self._reactorPlays[reactor]
    if entry then
        return entry
    end
    local cutting = self._reactorCutting[reactor]
    if cutting then
        return nil, cutting
    end
    local data = owner and owner.settings or self:GetData(reactor)
    if not data then
        return nil
    end
    local sets = nil
    local strike = CutPlan.strike(data, record)
    local hit = strike and strike.hit
    if CutPlan.byEngine(data) or (strike and strike.blade) then
        local jobs
        sets, jobs = CutPlan.of(reactor, data, hasGrounds(data, emitCtx), strike)
        if #jobs > 0 then
            return nil, startCutting(self, reactor, data, sets, jobs, hit, strike and record, owner)
        end
    end
    entry = newEntry(self, reactor, data, emitCtx, sets, owner)
    self._reactorPlays[reactor] = entry
    if entry and strike then
        cutFor(entry, record)
    end
    -- The cut is around this Force's hit: it asks for no later crack at that place.
    if entry and hit then
        Recrack.opened(entry, { record }, hit)
    end
    return entry
end

-- Returns at once; the cut takes a few frames. Nothing to cut for a Reactor that is out
-- of place, that the engine does not cut, or whose points gather around a hit that has
-- not come. Its meshes are asked about whatever its Break: a Force's blade cuts any part
-- it touches.
function Entries.prepare(self, item)
    if self._reactorPlays[item] or self._reactorCutting[item] then
        return
    end
    for _, part in ipairs(Pieces.parts(item)) do
        Shards.judge(part)
    end
    local data = self:GetData(item)
    -- A skin's first cut is slow in the engine: it is asked about ahead
    -- (Reactor/Shards.warm).
    if data and hasGrounds(data, nil) then
        local _, isGround = CutPlan.grounds(item)
        for part in pairs(isGround) do
            if not Pieces.isPlainBlock(part) then
                Shards.warm(part)
            end
        end
    end
    if not data or not CutPlan.byEngine(data) or CutPlan.waitsForHit(data) then
        return
    end
    local sets, jobs = CutPlan.of(item, data, false, nil)
    if #jobs > 0 then
        startCutting(self, item, data, sets, jobs)
    end
end

return Entries
