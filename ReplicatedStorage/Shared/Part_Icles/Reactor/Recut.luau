--[[
    Recut  -  a later crack in ground that is cracked already (Shard Pattern "Cracks"). Part of
    Reactor/Play, split out for size: the functions that take a play read and write its own
    tables. Maths on Vector3 and CFrame values; the engine's cut itself is Reactor/Shards.recut.

    A part keeps its first cut for as long as its play lasts. A later Impulse on the same face
    gets rings of its own (Reactor/Sites.cracks around its own hit), at the place of an earlier
    hit as anywhere else: that place is then cracked finer and deeper. Every crust piece that
    still stands and that two or more of those points fall in is cut again around them: it
    leaves the play, its pieces take its place and carry a strike of their own, so the crater,
    the rim and the hairlines are measured from the new hit. A standing piece within the new
    reach that is not cut joins the new crack as it is. Pieces already thrown are left alone,
    and so is the base.

    Cracks pile up: a piece keeps what earlier cracks did to it, and the new crack moves it on
    from where it stands (Reactor/Crack.pose), so the new crater, rim and hairlines all show.

    A crack is never refused for want of room in the play's Max Pieces: its pieces are then cut
    around fewer points, the ones nearest the hit first, and a piece with no room at all joins
    the crack whole. A piece wider than the new crack's crater (Reactor/Crack.outsizes) has
    more room: whole it could not sink into that crater, and the crack would not show there,
    so it is still cut until the play holds PLATE_ROOM times its Max Pieces
    (play.settings.MostPieces when whoever owns the play counts over several plays, as
    Reactor/Wounds does). Past that it joins whole too, and is moved by a hair.

    Which piece a point falls in is the engine's own rule: the nearest point of a cut owns the
    space. A piece of a part's first cut carries that cut's points (sites) and its own place
    among them (siteIndex). A piece that was cut again carries the points of that cut
    (cutPoints) and the pieces it gave, by their place among those points (children).

    Recut.plan(play, hit, reach, count, seed, field) -> plan or nil
        hit: where the Force is, in the world. reach: its Range. count: the points a part is
        cut around (the Reactor's Pieces). seed: the rings' numbers; Reactor/Recrack gives
        every crack its own, or a second hit at one place would lay the first one's points
        again and cut nothing. field: the Force's (Force/Fields); a Linear one that lies along
        the struck face splits the ground along its path (Reactor/Fissure), drawn from the
        place alone so it is one path across every ground and wound it crosses
        (Reactor/Footprint draws the same). nil when nothing standing is within the crack.
        plan.jobs: { { index, template, points, strike, within, always }, ... }: each piece to
        cut, the fragment it is drawn from, and the points in the part's own space. within: the
        piece lies inside the new reach, so it joins the new crack whole if the engine refuses
        the cut. always: the piece is wider than the crater, and has the larger room.
    Recut.PLATE_ROOM: how many times Max Pieces a play may hold through the cutting of such
        pieces.
        plan.joins: { { index, strike }, ... }: the pieces that join the new crack uncut. A
        joined piece is marked piece.joined (Reactor/Crack reads it).
        plan.strikes: every strike the plan made, one a ground: the caller marks whose they are.
    Recut.apply(play, plan, results) -> indices
        results[position]: the shards the engine gave for plan.jobs[position] (Reactor/Shards),
        or false. Returns every piece the new crack made or took over: the Force that made it
        has passed them by, and Play:kickAgain gives them its kick.
]]

local Sites = require(script.Parent.Sites)
local Pieces = require(script.Parent.Pieces)
local Fissure = require(script.Parent.Fissure)
local Crack = require(script.Parent.Crack)

local RESTING = 0
local GONE = 3

-- Two unit normals with at least this dot product face the same way.
local SAME_FACE = 0.99
-- A piece whose longest edge is under this many studs is not cut again.
local LEAST_RECUT = 1.5

local Recut = {}

Recut.PLATE_ROOM = 1.5

-- Where a piece's part stands for the play: where it is, or where the Reactor was stood
-- up.
local function partFrame(piece)
    return piece.rest * piece.box:Inverse()
end

local function stands(play, index)
    local piece = play.pieces[index]
    return play.state[index] == RESTING and play.pendingPush[index] == nil and not piece.retired and not piece.fixed
end

-- The place in `points` of the one nearest to `point`.
local function nearest(points, point)
    local best = nil
    local least = math.huge
    for index, candidate in ipairs(points) do
        local distance = (candidate - point).Magnitude
        if distance < least then
            least = distance
            best = index
        end
    end
    return best
end

-- The piece of a part's crust a point of the part's space falls in today, or nil where
-- the first cut gave no piece. Walks from the first cut down through every later one.
local function ownerOf(play, ground, point)
    local index = ground.pieceOf[nearest(ground.sites, point)]
    while index do
        local piece = play.pieces[index]
        if not piece.retired then
            return index
        end
        index = piece.children[nearest(piece.cutPoints, point)]
    end
    return nil
end

-- Every cracked ground of the play: its frame, its size, its first cut and its strikes. A
-- ground is a part, or one patch of a part (piece.cut, Reactor/Pieces.ofSet): the space
-- one first cut was made in.
local function grounds(play)
    local bySpace = {}
    local ordered = {}
    local live = 0
    for index, piece in ipairs(play.pieces) do
        if not piece.retired then
            live += 1
        end
        if piece.box and piece.siteIndex and not piece.fixed then
            local space = piece.cut or piece.part
            local ground = bySpace[space]
            if not ground then
                local size = piece.part.Size
                if piece.cut then
                    size = piece.cut.size
                end
                ground = {
                    size = size,
                    face = piece.cut and piece.cut.face,
                    frame = partFrame(piece),
                    pieceOf = {},
                    strikes = {},
                    pieces = {}
                }
                bySpace[space] = ground
                table.insert(ordered, ground)
            end
            table.insert(ground.pieces, index)
            if piece.sites then
                ground.sites = piece.sites
                ground.pieceOf[piece.siteIndex] = index
            end
            if piece.strike and not table.find(ground.strikes, piece.strike) then
                table.insert(ground.strikes, piece.strike)
            end
        end
    end
    return ordered, live
end

-- Whether a crack comes near enough to a part to cut any of it: a round one by where its
-- Force is, a split by its path.
local function comesNear(size, hitInPart, reach, line)
    if not line then
        return (hitInPart - Sites.hitIn(size, hitInPart)).Magnitude <= reach * Sites.RUN_ON
    end
    for _, point in ipairs(line.path.points) do
        if (point - Sites.hitIn(size, point)).Magnitude <= line.reach * Sites.RUN_ON then
            return true
        end
    end
    return false
end

-- The new crack of one part: its jobs and joins are added to the plan. crack = { hit,
-- reach, count, seed, field } (Recut.plan's own arguments), position: the part's place
-- among the play's grounds.
local function planGround(play, ground, crack, position, plan)
    if not ground.sites or #ground.strikes == 0 then
        return
    end
    local frame = ground.frame
    local size = ground.size
    local hit, reach = crack.hit, crack.reach
    local hitInPart = frame:PointToObjectSpace(hit)
    local points = Sites.count(size, crack.count)
    local first = ground.strikes[1]
    local normal = frame:VectorToObjectSpace(first.normal)
    local line = nil
    if crack.field then
        line = Fissure.of(
            crack.field,
            frame,
            frame:PointToObjectSpace(first.origin),
            normal,
            Sites.sequence(Sites.seedAt(hit))
        )
    end
    if points < 2 or not comesNear(size, hitInPart, reach, line) then
        return
    end
    if line then
        -- One layout for the whole split: every ground of the play keeps its part of it.
        line.seed = crack.seed
    end
    -- The crust keeps the thickness of the part's first cut: the new points are laid in
    -- it.
    local random = Sites.sequence(crack.seed + position * 7919)
    local offsets, cut =
        Sites.cracks(size, points, hitInPart, reach, random, { face = ground.face, crust = first.crust, line = line })
    if cut.normal:Dot(normal) < SAME_FACE then
        return
    end
    local origin = frame:PointToWorldSpace(cut.origin)
    local strike = { origin = origin, normal = first.normal, reach = cut.reach, crust = first.crust }
    if cut.path then
        strike.path = Fissure.moved(cut.path, frame, false)
    end
    table.insert(plan.strikes, strike)

    local byPiece = {}
    for _, point in ipairs(offsets) do
        local owner = ownerOf(play, ground, point)
        if owner and stands(play, owner) then
            local list = byPiece[owner]
            if not list then
                list = {}
                byPiece[owner] = list
            end
            table.insert(list, point)
        end
    end

    for _, index in ipairs(ground.pieces) do
        if stands(play, index) then
            local piece = play.pieces[index]
            local within = Crack.shareAt(strike, piece.rest.Position) <= 1
            local list = byPiece[index]
            if list and #list >= 2 and piece.reach >= LEAST_RECUT then
                table.insert(plan.jobs, {
                    index = index,
                    template = piece.shard,
                    layered = piece.layered,
                    points = list,
                    strike = strike,
                    within = within,
                    always = Crack.outsizes(piece, strike)
                })
            elseif within then
                table.insert(plan.joins, { index = index, strike = strike })
            end
        end
    end
end

-- Holds a plan to the room the budget has left: `room` pieces more for a piece that fits
-- the crater, `plateRoom` for one wider than it. Reactor/Sites.cracks lays its points
-- from the hit outward, so the ones dropped are the farthest.
local function fit(plan, room, plateRoom)
    local jobs = {}
    for _, job in ipairs(plan.jobs) do
        local points = job.points
        local allowed = room
        if job.always then
            allowed = plateRoom
        end
        for position = #points, math.max(allowed + 2, 1), -1 do
            points[position] = nil
        end
        if #points >= 2 then
            room -= #points - 1
            plateRoom -= #points - 1
            table.insert(jobs, job)
        elseif job.within then
            table.insert(plan.joins, { index = job.index, strike = job.strike })
        end
    end
    plan.jobs = jobs
end

function Recut.plan(play, hit, reach, count, seed, field)
    local ordered, live = grounds(play)
    local plan = { jobs = {}, joins = {}, strikes = {} }
    local crack = { hit = hit, reach = reach, count = count, seed = seed, field = field }
    for position, ground in ipairs(ordered) do
        planGround(play, ground, crack, position, plan)
    end
    if #plan.jobs == 0 and #plan.joins == 0 then
        return nil
    end
    local settings = play.settings
    local most = settings.MostPieces or settings.MaxPieces * Recut.PLATE_ROOM
    fit(plan, settings.MaxPieces - live, most - live)
    return plan
end

-- Takes one cut piece out of the play and puts its pieces in. Mutates the play's own
-- tables. A piece that was stood out of place hands that place on: its pieces stand where
-- it stood until the new crack moves them. The new pieces are added to `taken`, and those
-- that stand out of place to the two move lists.
local function replace(play, job, shards, taken, movedIndices, movedFrames)
    local leaf = play.pieces[job.index]
    local siblings = leaf.siblings
    local place = table.find(siblings, job.index)
    if place then
        table.remove(siblings, place)
    end
    local stood = play.crackFrame[job.index]
    local children = {}
    local shown = nil
    for _, shard in ipairs(shards) do
        local rest = leaf.rest * leaf.box:ToObjectSpace(shard.box)
        local piece = Pieces.ofShard(leaf.part, rest, shard, leaf.looks)
        piece.siblings = siblings
        piece.strike = job.strike
        -- A fragment of a fragment whose colours are in its geometry has them there too.
        piece.baked = leaf.baked
        piece.cut = leaf.cut
        if leaf.cut and Pieces.touchesSide(shard.box, piece.halfExt, leaf.cut) then
            piece.atEdge = true
        end
        if leaf.cut and Pieces.reachesFace(shard.box, piece.halfExt, leaf.cut) then
            piece.atFace = true
        end
        table.insert(play.pieces, piece)
        local index = #play.pieces
        play.state[index] = RESTING
        table.insert(siblings, index)
        table.insert(taken, index)
        if shard.siteIndex then
            children[shard.siteIndex] = index
        end
        shown = shown or index
        if stood then
            local frame = stood * leaf.rest:ToObjectSpace(rest)
            play.crackFrame[index] = frame
            table.insert(movedIndices, index)
            table.insert(movedFrames, frame)
        end
    end
    leaf.retired = true
    leaf.children = children
    leaf.cutPoints = job.points
    play.state[job.index] = GONE
    play.cracked[job.index] = nil
    play.crackFrame[job.index] = nil
    play.display.drop(job.index)
    -- The part is hidden for as long as its cut pieces stand in for it: that counts once.
    if not stood then
        play.hidden += 1
    end
    -- Waking one piece shows every piece of its part that has no stand-in yet
    -- (Reactor/Display).
    play.display.wake(shown)
end

function Recut.apply(play, plan, results)
    local taken = {}
    local movedIndices = {}
    local movedFrames = {}
    local function join(index, strike)
        if not stands(play, index) then
            return
        end
        local piece = play.pieces[index]
        piece.strike = strike
        piece.joined = true
        play.cracked[index] = nil
        table.insert(taken, index)
    end
    for position, job in ipairs(plan.jobs) do
        local shards = results[position]
        if shards and #shards >= 2 and stands(play, job.index) then
            replace(play, job, shards, taken, movedIndices, movedFrames)
        elseif job.within then
            join(job.index, job.strike)
        end
    end
    for _, joined in ipairs(plan.joins) do
        join(joined.index, joined.strike)
    end
    if #movedIndices > 0 then
        play.display.move(movedIndices, movedFrames, #movedIndices)
    end
    -- Reactor/Support's graph names pieces by their place in the list, which has grown.
    play.support = nil
    return taken
end

return Recut
