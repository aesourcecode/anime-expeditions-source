--[[
    Wounds  -  the cracks of a Reactor's ground parts. Logic only: instances, the engine's cut
    and the plays are reached through what Wounds.new is handed, so all of it runs under the
    luau CLI.

    A ground is a plain block-shaped part with Break = "Shards" and Shard Pattern "Cracks". It
    is never cut whole. An Impulse that reaches it opens a wound: a square of its struck face
    around the hit, a little wider than the Force can move, or for a Linear Force that lies
    along the face a strip around its split (Reactor/Footprint), less what open wounds hold
    already (Reactor/Ground). Each rectangle of that area is cut as cracked ground from a template
    of its own (Reactor/Patches), and the pieces are one ordinary Reactor/Play. A Force with a
    Cut carves instead (Footprint.ofBlade): its wound is the ground under its blade, with a gash
    as wide and as deep as the blade, whichever side of the ground its Force stands on (a
    crack is of the face it strikes, a cut goes through). Where it crosses a wound that is
    open already, what
    stands there of an earlier gash is cut again (Reactor/Recarve); cracked ground is left as
    it is, so a gash stops at an open crack. The rest of the
    ground is drawn as boxes around the open wounds (Reactor/GroundDisplay). A wound whose play
    is done gives its ground back, and a ground with no wound left is shown whole again.

    Wounds that touch are one GROUP, and a group heals as one: a crack near another shares
    ground with it (its crater may be the other's pieces, cracked again through
    Reactor/Recrack), so if one healed alone the other would be left cut off along a straight
    edge. A group waits its Delay from the moment the last of its pieces has come to rest
    after the last crack that touched it, and then every wound of it goes back together. What
    it does then (After) and how long it waits are the Reactor's, or those of the last Force
    that cracked it and has a word of its own (record.after, Force/Registry). Cracks that do
    not touch are groups of their own and heal each on its own time. A group that is on its
    way back when a new crack needs its ground is closed at once.

    The cut takes a few frames. A wound holds its ground from the moment it is asked for, and
    shows (pieces in, boxes redrawn) when its pieces are there; until then its ground is still
    drawn intact. The Force that asked has passed by then and kicks late (Play:strike).

    Wounds.new(options) -> wounds
        grounds     { { part, frame, size }, ... }: frame is the part's place in the world
        pieceCount  the Reactor's Pieces: the points a whole square is cut around, unless the
                    Force names a count of its own (record.pieces)
        maxPieces   the Reactor's Max Pieces: the pieces that may be open at once over all
                    its grounds (Reactor/WoundBudget). A crack that would pass it sends the
                    oldest groups back early, a quick Return each (a wound with pieces in
                    the air goes at once), so the newest crack always shows. A group never
                    makes room for a crack of its own: that crack is cut into what room is
                    left, and into half as much again where it lands on plates too wide to
                    show it whole (Reactor/Recut).
        after, afterDelay   the Reactor's After and Delay
        snap        the least width of a strip of ground, in studs
        cut(jobs, done)   jobs: one per rectangle (Reactor/Footprint.job): a template of
                    `size` cracked around `hit`, or along `line`, in the template's own space.
                    done(sets): sets[position] = shards (Reactor/Shards) or false. A whole
                    job is kept by Reactor/Patches, and a kept one is answered at once.
        play(pieces, record) -> play, display   a play over the pieces whose display leaves the
                    ground itself alone
        draw(ground, rectangles, face)   the intact rest of a ground as rectangles of its
                    face; rectangles = nil: the ground is whole again
        isCurrent() -> whether these wounds are still their Reactor's
        revive()    the Reactor has work again
    wounds:watch(record) -> boolean   the open wounds a Force could reach follow it
    wounds:strike(record)             an Impulse cracks the grounds it reaches. Safe to call
                                      again for the same Force: one that has not moved half its
                                      Range since it last cracked does nothing
    wounds:step(dt, override, frozen) -> "active" | "dormant" | "done"
        Steps every wound by its own time: the slowest of the Forces that moved its pieces
        (Force/Registry), or `override` when given; `frozen` stops them all. "active" as well
        while a group waits to heal. A group's wait runs while nothing moves in its wounds
        (Reactor/Play: busy); a Force that is merely still alive does not hold it up.
    wounds:restore()                  every wound closed, every ground whole
    wounds:busy() -> whether a wound is still being cut
    wounds:count() -> open wounds, their live pieces
]]

local Ground = require(script.Parent.Ground)
local Footprint = require(script.Parent.Footprint)
local Sites = require(script.Parent.Sites)
local Pieces = require(script.Parent.Pieces)
local Recrack = require(script.Parent.Recrack)
local Recarve = require(script.Parent.Recarve)
local WoundBudget = require(script.Parent.WoundBudget)
local Blade = require(script.Parent.Blade)
local Index = require(script.Parent.Index)
local Fields = require(script.Parent.Parent.Force.Fields)
local Registry = require(script.Parent.Parent.Force.Registry)

-- A wound follows a Force that reaches a ball this many times its square's half-diagonal:
-- its debris lies around it.
local WATCH_REACH = 1.5
-- A Force that travels cracks again once it has moved this share of its Range.
local STRIKE_AGAIN = 0.5
-- The seconds a wound takes to return when it makes room for a new one.
local QUICK_RETURN = 0.25

local Wounds = {}
Wounds.__index = Wounds
Wounds.PATCH_REACH = Footprint.PATCH_REACH
-- _held, _send, _makeRoom and _room: what the wounds hold against Max Pieces.
for name, method in pairs(WoundBudget.methods) do
    Wounds[name] = method
end
local livePieces = WoundBudget.livePieces

function Wounds.new(options)
    local self = setmetatable({}, Wounds)
    self.grounds = options.grounds
    self.pieceCount = options.pieceCount
    self.maxPieces = options.maxPieces
    self.after = options.after
    self.afterDelay = options.afterDelay
    self.snap = options.snap
    self.cut = options.cut
    self.play = options.play
    self.draw = options.draw
    self.isCurrent = options.isCurrent
    self.revive = options.revive
    -- Every wound that holds ground, oldest first; one being cut has no play yet.
    self.open = {}
    -- The groups of wounds that touch, oldest first: { wounds, idle, after, delay, sent,
    -- leaving }.
    self.groups = {}
    -- record -> where it last cracked; a record that is over is forgotten with it.
    self.struck = setmetatable({}, { __mode = "k" })
    return self
end

-- A ground with nothing held is free to crack on any face again.
local function settle(ground)
    if ground.sheet and ground.sheet:isWhole() then
        ground.sheet = nil
        ground.face = nil
    end
end

-- Sends a group back early, all of it, so none of its cracks is left cut off. A wound
-- with pieces in the air cannot return yet: it goes at once.
function Wounds:_leave(group)
    group.leaving = true
    for _, wound in ipairs(table.clone(group.wounds)) do
        local play = wound.play
        if play.phase == "live" and (#play.flying > 0 or #play.driven > 0 or #play.pendingWake > 0) then
            self:_close(wound)
            settle(wound.ground)
        end
    end
    self:_send(group, "Return", QUICK_RETURN)
end

-- What of a ground is drawn as intact: all of it but the wounds that show.
function Wounds:_draw(ground)
    local sheet = ground.sheet
    local unshown = {}
    local shown = false
    for _, wound in ipairs(self.open) do
        if wound.ground == ground then
            if wound.shown then
                shown = true
            else
                unshown[wound] = true
            end
        end
    end
    if not sheet or not shown then
        self.draw(ground, nil, nil)
    else
        self.draw(ground, sheet:remainder(unshown), ground.face)
    end
end

function Wounds:_close(wound, quiet)
    if wound.closed then
        return
    end
    wound.closed = true
    table.remove(self.open, table.find(self.open, wound))
    table.clear(wound.cracks)
    local group = wound.group
    table.remove(group.wounds, table.find(group.wounds, wound))
    if #group.wounds == 0 then
        table.remove(self.groups, table.find(self.groups, group))
    end
    -- The play is thrown away with its wound: only what it shows has to go.
    if wound.display then
        wound.display.clear()
    end
    local ground = wound.ground
    if ground.sheet then
        ground.sheet:release(wound)
    end
    if not quiet then
        self:_draw(ground)
    end
end

-- A crack has touched a group: its wait starts again. A Force may say what the ground
-- does after its crack, in place of the Reactor's After and Delay (record.after,
-- Force/Registry): a group takes the word of the last Force to crack it. One that is
-- leaving keeps leaving.
local function touch(group, record)
    group.idle = 0
    if record.after and not group.leaving then
        group.after = record.after
        group.delay = record.afterDelay
    end
end

-- The ground keeps its face and its sheet: whoever closes a group is about to claim on
-- it.
function Wounds:_closeGroup(group)
    for _, wound in ipairs(table.clone(group.wounds)) do
        self:_close(wound)
    end
end

-- Two groups a crack touches both become one, the older of them.
function Wounds:_merge(first, second)
    if not first or first == second then
        return second
    end
    local older, newer = first, second
    if table.find(self.groups, second) < table.find(self.groups, first) then
        older, newer = second, first
    end
    for _, wound in ipairs(newer.wounds) do
        wound.group = older
        table.insert(older.wounds, wound)
    end
    table.remove(self.groups, table.find(self.groups, newer))
    return older
end

-- A wound that is open and still its Reactor's: what Reactor/Recrack asks before it
-- answers.
local function stillOpen(self, wound)
    return function()
        return not wound.closed and self.isCurrent()
    end
end

-- A later Force on a wound that shows: a blade cuts what stands in it again
-- (Reactor/Recarve), any other Impulse cracks it again where its rings fall
-- (Reactor/Recrack).
function Wounds:_again(wound, record, kicked)
    touch(wound.group, record)
    self:_room(wound)
    local again = if record.cut then Recarve else Recrack
    again.request(wound, record, kicked, stillOpen(self, wound), self.revive)
end

-- A later Impulse on a wound that is open. One still being cut keeps the record until its
-- pieces are there.
function Wounds:_crackAgain(wound, record)
    local play = wound.play
    if not play then
        table.insert(wound.waiting, record)
        return
    end
    if play:watch(record) then
        -- A later cut adds pieces: older groups make room for it, as they do for a new
        -- wound, and it may add as many as the budget then has room for (Reactor/Recut).
        -- A blade's cut is made whatever the room, its debris only while there is some
        -- (Reactor/Recarve): old debris is swept for it, and no wound is sent back.
        if record.cut then
            self:_sweep(Footprint.bladePieces(record.cut.mode))
        else
            self:_makeRoom((record.pieces or self.pieceCount) * Sites.LAYERS, wound.group)
        end
        self:_again(wound, record, play.kicks[record])
    end
end

-- The pieces of a wound are there: it shows, and the Forces that wait for it strike.
function Wounds:_show(wound, jobs, sets)
    if wound.closed or not self.isCurrent() then
        return
    end
    local ground = wound.ground
    local pieces = {}
    local siblings = {}
    for position, job in ipairs(jobs) do
        local shards = sets[position]
        if shards and (#shards >= 2 or shards.slash) then
            Pieces.ofSet(
                pieces,
                ground.part,
                job.frame,
                shards,
                siblings,
                { size = job.size, face = job.face },
                ground.layers
            )
        else
            -- The engine gave no cut: this rectangle stands in whole, and never moves. Of
            -- a stacked ground (Reactor/Layers) it is a block of each layer.
            local blocks = job.layers or { { offset = Vector3.zero, size = job.size } }
            for _, share in ipairs(blocks) do
                local part = ground.part
                if share.index then
                    part = ground.layers[share.index].part
                end
                local piece = Pieces.ofBlock(part, job.frame * CFrame.new(share.offset), share.size)
                piece.fixed = true
                piece.siblings = siblings
                table.insert(pieces, piece)
                table.insert(siblings, #pieces)
            end
        end
    end
    -- The strikes are this Force's: Reactor/Crack tells by that which pieces its split
    -- reaches.
    for _, piece in ipairs(pieces) do
        if piece.strike then
            piece.strike.by = wound.record
        end
        if piece.slash then
            piece.slash.by = wound.record
        end
    end
    local play, display = self.play(pieces, wound.record)
    wound.play = play
    wound.display = display
    wound.shown = true
    -- When a wound goes back is its group's to say (step, below).
    play.settings.After = "Stay"
    touch(wound.group, wound.record)
    -- Waking one piece stands the whole wound in, at rest (Reactor/Display: siblings).
    display.wake(1)
    self:_draw(ground)

    play:strike(wound.record)
    for _, record in ipairs(wound.waiting) do
        local struck, kicked = play:strike(record)
        if struck then
            self:_again(wound, record, kicked)
        end
    end
    table.clear(wound.waiting)
    self.revive()
end

-- One ground under one Impulse.
function Wounds:_crack(ground, record, hit, reach)
    local size = ground.size
    local hitInPart = ground.frame:PointToObjectSpace(hit)
    -- A Force farther from the ground than its Range moves none of it.
    if (hitInPart - Sites.hitIn(size, hitInPart)).Magnitude > reach then
        return
    end
    local axis, side = Sites.face(size, hitInPart)
    local face = ground.face
    if record.cut then
        -- A blade goes through the ground whichever side its Force stands on: its wound
        -- is on the face that is open, or on the + side of the one it is nearest.
        side = 1
        if face then
            axis, side = face.axis, face.side
        end
    end
    if face and (face.axis ~= axis or face.side ~= side) then
        -- A ground cracks on one face for as long as a wound of it is open.
        return
    end
    if not face then
        ground.face = { axis = axis, side = side }
        ground.uAxis, ground.vAxis = Sites.faceAxes(axis)
        ground.sheet = Ground.new(size[ground.uAxis] / 2, size[ground.vAxis] / 2, self.snap)
    end
    local sheet = ground.sheet
    local seed = Sites.seedAt(hit)
    local footprint
    if record.cut then
        self:_sweep(2 * Footprint.bladePieces(record.cut.mode))
        footprint = Footprint.ofBlade(
            ground,
            Blade.of(record.field, record.cut),
            record.cut.mode,
            self.maxPieces - self:_held()
        )
        if not footprint then
            settle(ground)
            return
        end
    else
        footprint = Footprint.of(ground, record.field, hitInPart, reach, seed)
    end

    -- The wounds this area touches become one group with it. A group already on its way
    -- back is closed at once: its ground is intact again, and this crack takes what it
    -- needs.
    local touched = sheet:touching(footprint.minU, footprint.minV, footprint.maxU, footprint.maxV)
    local group = nil
    for _, wound in ipairs(touched) do
        if not wound.closed then
            if wound.group.sent then
                self:_closeGroup(wound.group)
            else
                group = self:_merge(group, wound.group)
            end
        end
    end
    for _, wound in ipairs(touched) do
        if not wound.closed then
            self:_crackAgain(wound, record)
        end
    end

    -- A Force whose shape touches none of the ground here opens nothing: a Vortex that
    -- stands over the ground reaches up from where it stands, not down into it.
    if
        footprint.probes and not Fields.reachesAny(record.field, ground.frame, footprint.probes, record.strength < 0)
    then
        settle(ground)
        return
    end
    local pieces = record.pieces or self.pieceCount
    local wound = { ground = ground, record = record, cracks = {}, waiting = {}, pieceCount = self.pieceCount }
    local rectangles = sheet:claimArea(wound, footprint.minU, footprint.minV, footprint.maxU, footprint.maxV)
    -- Ground the Force cannot move is not opened: what is intact of its area may lie
    -- wholly beyond its reach, behind a wound it has just cracked again.
    local inReach = false
    for _, rectangle in ipairs(rectangles) do
        if Footprint.reaches(footprint, rectangle) then
            inReach = true
        end
    end
    if not inReach then
        sheet:release(wound)
        settle(ground)
        return
    end
    local middleU = (footprint.minU + footprint.maxU) / 2
    local middleV = (footprint.minV + footprint.maxV) / 2
    wound.centre = ground.frame:PointToWorldSpace(Sites.alongFace(axis, middleU, middleV, side * size[axis] / 2))
    wound.radius = math.sqrt((footprint.maxU - footprint.minU) ^ 2 + (footprint.maxV - footprint.minV) ^ 2)
        / 2
        * WATCH_REACH
    if not group then
        group = { wounds = {}, idle = 0, after = self.after, delay = self.afterDelay, sent = false, leaving = false }
        table.insert(self.groups, group)
    end
    wound.group = group
    table.insert(group.wounds, wound)
    group.idle = 0
    table.insert(self.open, wound)
    local jobs = {}
    for position, rectangle in ipairs(rectangles) do
        jobs[position] =
            Footprint.job(ground, rectangle, footprint, hitInPart, seed + position * 7919, #rectangles == 1, pieces)
    end
    wound.expected = Footprint.pieces(footprint, jobs)
    self:_makeRoom(0, nil)
    self.cut(jobs, function(sets)
        self:_show(wound, jobs, sets)
    end)
end

function Wounds:strike(record)
    if record.actsAs ~= "Impulse" then
        return
    end
    local hit = record.field.origin.Position
    local reach = record.field.range
    -- Reactors are told of a Force again whenever it has moved (Force/Registry.announce).
    local last = self.struck[record]
    if last and (last - hit).Magnitude < reach * STRIKE_AGAIN then
        return
    end
    self.struck[record] = hit
    for _, ground in ipairs(self.grounds) do
        self:_crack(ground, record, hit, reach)
    end
end

function Wounds:watch(record)
    local follows = false
    for _, wound in ipairs(self.open) do
        if wound.play and Index.reaches(record.field, wound.centre, wound.radius) and wound.play:watch(record) then
            follows = true
        end
    end
    return follows
end

function Wounds:step(dt, override, frozen)
    local status = "done"
    for _, group in ipairs(self.groups) do
        group.busy = false
    end
    local position = 1
    while position <= #self.open do
        local wound = self.open[position]
        local state = "active"
        if wound.play then
            local timescale = override or Registry.slowest(wound.play.times)
            if frozen then
                timescale = 0
            end
            state = wound.play:step(dt * math.max(timescale, 0))
        end
        if state == "done" then
            self:_close(wound)
            settle(wound.ground)
        else
            position += 1
            -- A wound being cut, and one in which something moves (Play.busy), holds its
            -- group's wait; one that only follows a Force that is still alive does not.
            if not wound.play or wound.play.busy then
                wound.group.busy = true
            end
            if state == "active" then
                status = "active"
            elseif status == "done" then
                status = "dormant"
            end
        end
    end
    -- A group at rest waits its Delay, and then all of it goes back together.
    for _, group in ipairs(self.groups) do
        if group.busy then
            group.idle = 0
        elseif not group.sent and group.after ~= "Stay" then
            status = "active"
            if not frozen then
                group.idle += dt
                if group.idle >= group.delay then
                    self:_send(group, group.after, nil)
                end
            end
        end
    end
    return status
end

function Wounds:restore()
    for _, wound in ipairs(table.clone(self.open)) do
        self:_close(wound, true)
    end
    self.groups = {}
    for _, ground in ipairs(self.grounds) do
        self.draw(ground, nil, nil)
        ground.sheet = nil
        ground.face = nil
    end
end

-- Whether a wound is being cut: the Reactor must stay at work until its pieces are there.
function Wounds:busy()
    for _, wound in ipairs(self.open) do
        if not wound.play then
            return true
        end
    end
    return false
end

function Wounds:count()
    local pieces = 0
    for _, wound in ipairs(self.open) do
        if wound.play then
            pieces += livePieces(wound)
        end
    end
    return #self.open, pieces
end

return Wounds
