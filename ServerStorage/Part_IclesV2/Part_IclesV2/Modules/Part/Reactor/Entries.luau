--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Entries  -  the entry of a Reactor that is not at rest: its play, display and place on the engine's
    list. Part of the Reactor mixin: functions take the Particle table as `self` and use its
    _reactorPlays (reactor -> entry) and _reactorCutting (reactor -> cutting state).
    An entry: { reactor, group, play, pData?, cracksAgain, pieceCount, breaks, cracks, wounds, cutBy }.
    The play covers every part but the grounds, whose cracks are wounds (Reactor/Wounds). A cutting
    state: { records, place, emitCtx, owner, ticket }. An owned entry (Reactor/Owned) is the emitted
    copy of a mesh part-icle a Force reached; ending it ends the copy.
      Entries.entryFor(self, reactor, emitCtx, record, owner) -> entry | nil, cutting state (shards first)
      Entries.resume(self, entry) -> false when the particle cap refused it
      Entries.putBack(entry), Entries.discard(self, entry, natural)
      Entries.follow(self, entry, record, late), Entries.owe(cutting, record), Entries.forget(cutting)
      Entries.step(entry, step, dt, override, frozen) -> "active" | "dormant" | "done"
      Entries.crackAgain(self, entry, record, kicked)   Recrack or Recarve
      Entries.emitOrigin(emitCtx) -> origin, fullPose | nil
      Entries.prepare(self, item)   cuts a Reactor's shards ahead (PrepareReactor)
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

-- Whether a Reactor's plain blocks are grounds (cracked where struck, never cut whole);
-- never for a reacting copy.
local function hasGrounds(data, emitCtx)
    return data.Break == "Shards"
        and data.ShardPattern == "Cracks"
        and Entries.emitOrigin(emitCtx) == nil
        and not data.NoGrounds
end

-- The Hit Filter: every ray of a play meets only what its collision group collides with,
-- and never what it excludes.
local function applyHitFilter(params, data)
    if data.HitGroup and data.HitGroup ~= "" then
        -- The group may have been deleted since.
        pcall(function()
            params.CollisionGroup = data.HitGroup
        end)
    end
    for _, instance in ipairs(data.HitExcludes or {}) do
        params:AddToFilter(instance)
    end
end

-- A play over some of a Reactor's pieces, and its display. Rays skip the runtime's
-- folders and the hidden originals; standing pieces stay solid to flying ones.
-- keepOriginals: a wound's pieces.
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
    -- A wound gives its ground back when done (Reactor/After.close).
    settings.closes = keepOriginals == true
    -- A part cut whole into cracked ground mends as a wound does, with its cracking
    -- Force's After.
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
        -- A wound asked for in a pass shows with the rest of the pass (Reactor/Batch).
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

-- The entry of a Reactor at rest, or nil with neither pieces nor grounds. With an origin,
-- the stand-ins start there.
local function newEntry(self, reactor, data, emitCtx, shardSets, owner)
    local grounds = {}
    local isGround = {}
    if hasGrounds(data, emitCtx) then
        -- Blocks lying on each other are one ground, a skin on them a layer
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
        -- Whether later Impulses crack this ground again (Reactor/Recrack).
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
    -- An owned play is listed under its part-icle, so Disable, SetTimescale and a
    -- PlayHandle find it.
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
        -- A copy's pieces were let go when its entry was made.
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

-- A first cut is its Force's: Reactor/Crack and Reactor/Slash tell by it what that Force
-- reaches.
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

-- Has a Reactor's shards cut and then gives it the entry it was owed: placed if an emit
-- asked, following live Forces, struck once by ended Impulses. A restore empties the
-- state. A refusal may come at once, so the answer waits until the caller has said what
-- it wanted.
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
            -- A copy with no entry is ended; nothing else would remove it.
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
        -- The cut was around the first hit; other Impulses meanwhile crack again at their
        -- own places.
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
    -- The answer waits for the other cuts of its pass.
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

-- A Reactor being cut owes this Force an entry; inside a pass it waits for the others.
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

-- Returns at once; the cut takes frames. Its meshes are asked about whatever its Break: a
-- blade cuts any part.
function Entries.prepare(self, item)
    if self._reactorPlays[item] or self._reactorCutting[item] then
        return
    end
    for _, part in ipairs(Pieces.parts(item)) do
        Shards.judge(part)
    end
    local data = self:GetData(item)
    -- A skin's first cut is slow: warmed ahead (Reactor/Shards).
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
