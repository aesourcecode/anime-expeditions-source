--[[
    Recarve  -  a blade through a Reactor that is out of place already. A part is carved for
    the first Force that cuts it (Reactor/CutPlan, Reactor/Carve); every cutting Force after it
    cuts the PIECES its blade touches, as often as Forces come, while the play has room for
    more (its Max Pieces).

    A piece is cut where it is: standing in its part, stood out of place, lying where it fell
    or in the air. The blade is taken into the piece's own space, the engine cuts the piece's
    own shard there (a whole part is cut as a part is, a block of Reactor/Dice as a box of its
    size), and the results stand in for the piece exactly where it is when they come: a
    standing piece's as standing pieces, a lying piece's as lying ones (LANDED, on a path that
    only lies there, so a Fade sinks them and a Return takes them home), a flying piece's in
    flight, at the speed and spin it had. The piece itself leaves the play for good
    (piece.retired), as one cut again by a crack does (Reactor/Recut).

    A ground's gash is cut again the same way (Reactor/Wounds asks for every open wound a
    later blade crosses): what the first blade left of a patch stands, so what the next one
    leaves of it stands too, and still shows the ground's own surface. A PART with a slot in
    it stands only while it is in one piece: a later blade that parts it gives two ordinary
    sides, which Reactor/Slash lets go by its own rules, so a shape cut out of it comes loose.

    What stands is cut before the debris that lies about, and is cut even when the play has
    no room left; a cut whose debris or breaking has no room is made as Halves.

    Not cut again: a piece carried by a Continuous Force, cracked ground and the base under
    its crust (Reactor/Crack: a gash stops at an open crack), the debris of a Band (litter:
    cutting it would cost a cut a bit and show nothing), a piece whose longest edge is under
    LEAST_PIECE, and the pieces of this Force's own cut.

    The cut takes a few frames. Until it is in, its Force leaves the whole play alone
    (play.recracking[record] = "all") and then kicks late (Play:kickAgain), which also lets
    the new sides go (Reactor/Slash). A second request waits for the first.

    Recarve.request(entry, record, kicked, isCurrent, revive)
        entry: Reactor/Entries', with play, pieceCount and breaks (whether the Reactor's Break
        gives a part pieces of its own, which Cut = Pieces breaks the sides into). Keeps
        entry.carves (the requests waiting) and entry.carved (the Forces that have asked: one
        cut a Force). kicked, isCurrent, revive: as Reactor/Recrack.request takes them.
    Recarve.plan(play, blade, record, pieceCount) -> { blade, record, jobs }
        jobs: Reactor/Carve's, each with the index of the piece it cuts; nearest the Force first.
    Recarve.apply(play, plan, results) -> the places of the new pieces in play.pieces
]]

local Trajectory = require(script.Parent.Parent.Rocks.Trajectory)
local Blade = require(script.Parent.Blade)
local Pieces = require(script.Parent.Pieces)
local Shards = require(script.Parent.Shards)
local Sites = require(script.Parent.Sites)
local Carve = require(script.Parent.Carve)

local RESTING = 0
local FLYING = 1
local LANDED = 2
local GONE = 3

local IDENTITY = CFrame.new(0, 0, 0)
local UP = Vector3.new(0, 1, 0)
local TINY = 1e-6
-- A piece whose longest edge is under this many studs is not cut again.
local LEAST_PIECE = 1
-- Pieces cut for one Force.
local MOST_JOBS = 64
-- A point a side breaks around keeps this far inside the piece's box.
local INSET = 0.9
-- Debris of a kerf: about one bit for this many studs square of the piece's face
-- (Reactor/Carve).
local BIT_AREA = 9
local LEAST_BITS = 3

local Recarve = {}

-- Where a piece is now.
local function poseOf(play, index)
    if play.state[index] == RESTING then
        return play.crackFrame[index] or play.pieces[index].rest
    end
    return play.lastFrame[index]
end

local function carvable(play, index, record)
    local piece = play.pieces[index]
    local state = play.state[index]
    if state ~= RESTING and state ~= LANDED and state ~= FLYING then
        return false
    end
    -- A Matte's shape that has reacted is a window, never cut (Reactor/Owned).
    if piece.retired or piece.bit or piece.uncut or play.pendingPush[index] ~= nil or piece.reach < LEAST_PIECE then
        return false
    end
    -- Cracked ground and the base under its crust are Reactor/Crack's.
    if piece.strike or (piece.fixed and not piece.slash) then
        return false
    end
    if piece.slash and piece.slash.by == record then
        return false
    end
    return piece.shard ~= nil or piece.blockSize ~= nil or Shards.cuttable(piece.part)
end

-- How many pieces a job is expected to add to the play.
local function growth(piece, mode, count)
    if mode == "Pieces" then
        return math.max(count, 1)
    elseif mode == "Band" then
        local size = piece.halfExt * 2
        local longest = math.max(size.X, size.Y, size.Z)
        local middling = size.X + size.Y + size.Z - longest - math.min(size.X, size.Y, size.Z)
        return 1 + math.clamp(math.round(longest * middling / BIT_AREA), LEAST_BITS, Carve.MOST_BITS)
    end
    return 1
end

-- The cut of one piece by the blade, in the piece's own space.
local function jobFor(play, index, blade, record, pieceCount)
    local piece = play.pieces[index]
    local box = piece.box or IDENTITY
    -- The space the piece's box is told in, where what the engine cuts lies: a shard's
    -- template where it was cut, a whole part where it is, a block at the origin.
    local space = IDENTITY
    if piece.shard then
        space = piece.shard.ExtentsCFrame * box:Inverse()
    elseif not piece.blockSize then
        space = piece.part.CFrame
    end
    -- The world as it is now, seen from that space: the blade goes where the piece has
    -- gone.
    local inSpace = box * poseOf(play, index):Inverse()
    local mode = record.cut.mode
    local seed = Sites.seedAt(blade.origin) + index
    -- Asked with the whole part: all its pieces are cut by the same ribbon of a jagged
    -- blade.
    local ribbon, ribbonFrame = Blade.ribbonFor(blade, piece.part.CFrame, piece.part.Size, inSpace)
    local count = 0
    local points = nil
    if mode == "Pieces" and pieceCount >= 2 then
        local size = piece.halfExt * 2
        local whole = piece.part.Size
        local share = size.X * size.Y * size.Z / math.max(whole.X * whole.Y * whole.Z, TINY)
        count = math.round(math.min(pieceCount * share, Sites.MAX))
        if count >= 2 then
            local random = Sites.sequence(seed)
            points = table.create(count)
            for position = 1, count do
                local inBox = Vector3.new(
                    (random() - 0.5) * size.X,
                    (random() - 0.5) * size.Y,
                    (random() - 0.5) * size.Z
                ) * INSET
                points[position] = box:PointToWorldSpace(inBox)
            end
        else
            count = 0
        end
    end
    return {
        index = index,
        part = piece.part,
        template = piece.shard,
        blockSize = piece.blockSize,
        baked = piece.baked,
        frame = space,
        bladeFrame = inSpace * blade.frame,
        bladeSize = blade.size,
        ribbon = ribbon,
        ribbonFrame = ribbonFrame,
        slash = {
            origin = inSpace:PointToWorldSpace(blade.origin),
            normal = inSpace:VectorToWorldSpace(blade.normal),
            heading = inSpace:VectorToWorldSpace(blade.heading),
            kerf = blade.kerf
        },
        mode = mode,
        count = count,
        points = points,
        seed = seed,
        -- A ground's patch stands however it is cut; a part does while it is in one
        -- piece.
        stands = piece.fixed == true and piece.cut ~= nil
    }
end

function Recarve.plan(play, blade, record, pieceCount)
    local live = 0
    local touched = {}
    for index, piece in ipairs(play.pieces) do
        if play.state[index] ~= GONE then
            live += 1
        end
        if carvable(play, index, record) then
            local pose = poseOf(play, index)
            if Blade.touches(blade, pose, piece.halfExt * 2) then
                table.insert(touched, {
                    index = index,
                    fixed = piece.fixed == true,
                    away = (pose.Position - blade.origin).Magnitude
                })
            end
        end
    end
    table.sort(touched, function(first, second)
        if first.fixed ~= second.fixed then
            return first.fixed
        end
        return first.away < second.away
    end)
    local settings = play.settings
    local room = (settings.MostPieces or settings.MaxPieces) - live
    -- Debris and breaking are made within Max Pieces itself; the bare cut within the room
    -- a wound's later cracks have (Reactor/WoundBudget).
    local spare = settings.MaxPieces - live
    local jobs = {}
    for _, entry in ipairs(touched) do
        if #jobs >= MOST_JOBS then
            break
        end
        local job = jobFor(play, entry.index, blade, record, pieceCount)
        local grows = growth(play.pieces[entry.index], job.mode, job.count)
        if grows > math.min(room, spare) then
            job.mode = "Halves"
            job.count = 0
            job.points = nil
            grows = 1
        end
        if grows <= room or entry.fixed then
            room -= grows
            table.insert(jobs, job)
        end
    end
    return { blade = blade, record = record, jobs = jobs }
end

local function discard(shards)
    for _, shard in ipairs(shards or {}) do
        shard.template:Destroy()
    end
end

-- Puts the results of one job in the place of the piece it cut.
local function replace(play, plan, job, shards, taken, movedIndices, movedFrames)
    local index = job.index
    local leaf = play.pieces[index]
    local box = leaf.box or IDENTITY
    local stood = play.crackFrame[index]
    local lying = nil
    local lyingOn = UP
    local flying = nil
    local velocity, spin = nil, nil
    if play.state[index] == LANDED then
        lying = play.lastFrame[index]
        lyingOn = play.path[index].restNormal or UP
    elseif play.state[index] == FLYING then
        local elapsed = play.clock - play.pathStart[index]
        flying = Trajectory.evaluate(play.path[index], elapsed, play.gravity[index])
        velocity, spin = Trajectory.velocity(play.path[index], elapsed, play.gravity[index])
    end
    local siblings = leaf.siblings
    if siblings then
        local place = table.find(siblings, index)
        if place then
            table.remove(siblings, place)
        end
    else
        siblings = {}
    end
    -- A ground's patch stands however it is cut; a part with a slot while it is in one
    -- piece.
    local sides = 0
    for _, shard in ipairs(shards) do
        if not shard.bit then
            sides += 1
        end
    end
    local standsOn = leaf.fixed == true and (leaf.cut ~= nil or sides <= 1)
    -- Where the leaf's part, or its ground's patch, stands, and how large that is.
    local space = leaf.rest * box:Inverse()
    local wholeSize = leaf.part.Size
    if leaf.cut then
        wholeSize = leaf.cut.size
    end
    -- One cut, one table: Reactor/Slash lets the sides of each piece go by it.
    local blade = plan.blade
    local slash =
        { origin = blade.origin, normal = blade.normal, heading = blade.heading, kerf = blade.kerf, by = plan.record }
    local shown = nil
    for _, shard in ipairs(shards) do
        local rest = leaf.rest * box:ToObjectSpace(shard.box)
        local piece = Pieces.ofShard(leaf.part, rest, shard)
        piece.siblings = siblings
        piece.slash = slash
        piece.side = shard.side
        piece.bit = shard.bit
        piece.baked = shard.baked
        -- A part that is parted stands no longer: its sides are ordinary pieces, and the
        -- hidden part itself leaves the play's rays when one of them wakes
        -- (Reactor/Entries).
        if standsOn then
            piece.partStands = leaf.partStands
            piece.fixed = not shard.bit or nil
        end
        -- A patch's pieces stay its patch's: Reactor/Display lays the ground's Texture by
        -- it.
        piece.cut = leaf.cut
        if leaf.cut and piece.fixed and Pieces.reachesFace(shard.box, piece.halfExt, leaf.cut) then
            piece.atFace = true
        end
        if standsOn and shard.bit then
            piece.under = Pieces.underTop(space, wholeSize, piece)
        end
        table.insert(play.pieces, piece)
        local child = #play.pieces
        table.insert(siblings, child)
        table.insert(taken, child)
        shown = shown or child
        play.state[child] = RESTING
        local now = nil
        if lying then
            now = lying * leaf.rest:ToObjectSpace(rest)
            play.state[child] = LANDED
            play.path[child] = Trajectory.lying(now, lyingOn)
            play.pathStart[child] = play.clock
            play.pathBuilt[child] = true
            play.lastFrame[child] = now
            play.landedAfter[child] = 0
            play:_rolled(child)
            play.awake += 1
        elseif flying then
            now = flying * leaf.rest:ToObjectSpace(rest)
            play:_launch(child, now, velocity, spin)
            play.awake += 1
        elseif stood and not (standsOn and shard.bit) then
            -- Debris of something fixed keeps no pose of its own: it starts on top
            -- (Play:_surfaced).
            now = stood * leaf.rest:ToObjectSpace(rest)
            play.crackFrame[child] = now
        end
        if now then
            table.insert(movedIndices, child)
            table.insert(movedFrames, now)
        end
    end
    leaf.retired = true
    play.state[index] = GONE
    play.cracked[index] = nil
    play.crackFrame[index] = nil
    play.display.drop(index)
    if lying or flying then
        play.awake -= 1
    elseif not stood then
        -- The part is hidden for as long as its pieces stand in for it: that counts once.
        play.hidden += 1
    end
    -- Waking one piece shows every piece of its part that has no stand-in yet
    -- (Reactor/Display).
    if shown then
        play.display.wake(shown)
    end
end

function Recarve.apply(play, plan, results)
    local taken = {}
    local movedIndices = {}
    local movedFrames = {}
    for position, job in ipairs(plan.jobs) do
        local shards = results[position]
        if shards and #shards >= 1 and carvable(play, job.index, plan.record) then
            replace(play, plan, job, shards, taken, movedIndices, movedFrames)
        else
            discard(shards or nil)
        end
    end
    if #movedIndices > 0 then
        play.display.move(movedIndices, movedFrames, #movedIndices)
    end
    -- Reactor/Support's graph names pieces by their place in the list, which has grown.
    play.support = nil
    return taken
end

local function takeNext(entry, isCurrent, revive)
    local request = entry.carves[1]
    if not request then
        return
    end
    local play = entry.play
    local record = request.record

    -- The Force left the play alone while its cut was made (Play.recracking): it kicks
    -- now, and Reactor/Slash lets go of the sides it finds for this Force.
    local function finish(indices)
        table.remove(entry.carves, 1)
        play.recracking[record] = nil
        if play.slashed then
            play.slashed[record] = nil
        end
        play:kickAgain(record, request.kicked, indices or {})
        revive()
        takeNext(entry, isCurrent, revive)
    end

    local blade = Blade.of(record.field, record.cut)
    if play.phase ~= "live" or not blade then
        finish(nil)
        return
    end
    local pieceCount = 0
    if entry.breaks then
        pieceCount = entry.pieceCount
    end
    local plan = Recarve.plan(play, blade, record, pieceCount)
    if #plan.jobs == 0 then
        finish(nil)
        return
    end
    Shards.recut(plan.jobs, function(results)
        if not isCurrent() or play.phase ~= "live" then
            for _, shards in ipairs(results) do
                discard(shards or nil)
            end
            if isCurrent() then
                finish(nil)
            else
                table.clear(entry.carves)
            end
            return
        end
        finish(Recarve.apply(play, plan, results))
    end)
end

function Recarve.request(entry, record, kicked, isCurrent, revive)
    if not kicked or not record.cut then
        return
    end
    if not entry.carved then
        entry.carved = setmetatable({}, { __mode = "k" })
        entry.carves = {}
    end
    if entry.carved[record] then
        return
    end
    entry.carved[record] = true
    table.insert(entry.carves, { record = record, kicked = kicked })
    entry.play.recracking[record] = "all"
    if #entry.carves == 1 then
        takeNext(entry, isCurrent, revive)
    end
end

return Recarve
