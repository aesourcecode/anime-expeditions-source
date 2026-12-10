--[[
    Shards  -  what a part breaks into with Break = "Shards": real fragments, cut by the engine
    (GeometryService:FragmentAsync) around points of ours (Reactor/Sites) and kept OUT of the
    world as templates. Reactor/Display copies its stand-ins from them; the part itself is read
    and never changed. Break = "Blocks" comes here as well for a part that is not a plain box:
    cut around an even grid of points (Reactor/Dice.centres), its fragments are cubes.

    The cut yields (about 30 ms for 50 shards of a plain part, measured in Studio), and a play
    needs its pieces up front. So shards are cut ahead and kept per part under a key that names
    everything the cut depends on; Reactor/init asks for them and, when they are not there yet,
    has them cut and lets the Reactor answer its Force a few frames late.

    Shards.cuttable(part) -> boolean      a Part, wedge, MeshPart or union that draws its own
                                          shape; a Part carrying a mesh, a truss and Terrain are
                                          not, nor a mesh the engine has refused (below)
    Shards.refused(part), Shards.explain(part), Shards.judge(part, done)
        Reactor/Refusals' own, with this module's cut as the probe: whether a mesh part's mesh
        was refused as not a closed solid, the line that says so, and the question asked ahead
        (done() is called once the engine's word on the part's mesh is in).
    Shards.key(part, count, seed, hit, reach, grid) -> string
    Shards.get(part, key) -> shards | false | nil
        shards: { { template, box, size, standOffset, fixed, siteIndex, baked }, ... }
            template     the fragment, a MeshPart with no parent
            box          the shard's own box as a frame in the PART's space; size its extents
            standOffset  where the template sits in that box's frame: a stand-in at frame F of
                         the piece has CFrame F * standOffset
            fixed        true for the base under cracked ground: it never moves
            siteIndex    the place, among the points of its cut, of the point it was cut around
            baked        true when its colours are in its geometry: Reactor/Display then leaves
                         its Color as it came (bakesColours, below)
        shards.sites     the points of the cut, in the part's space
        shards.strike    for cracked ground, Sites.cracks' strike, in the part's space
        Cracked ground is cut twice: the part into its crust and its base (two points, a flat
        face between), then the crust alone into its pieces. The base is one shard.
        false: the engine refused the part, or gave fewer than two shards; it moves whole.
        A refusal is told once a session for each mesh or part, with the engine's own reason,
        and one of a mesh that is not a closed solid is kept for the session
        (Reactor/Refusals): no part of that mesh is cuttable from then on.
        nil: not cut under that key yet.
        A part carved by a blade (a job with bladeFrame) is Reactor/Carve's to cut: its set has
        a slash, its shards a side or a bit mark, and it may be ONE shard, the part with a slot.
    Shards.prepare(jobs, done)
        jobs: { { part, key, count, seed, hit, reach, grid, face, line, loose }, ... }. Cuts them, a few at a time,
        and calls done() once all are kept. Returns at once. No hit: Sites.even. A hit (a point of
        the part's box): Sites.aroundHit. A hit and a reach: Sites.cracks, the hit as it is.
        grid = true: Dice.centres, for blocks. face: the face Sites.cracks is to crack.
        line: the split of a Linear Force (Reactor/Fissure.of, in the part's space, with its
        seed), which Sites.cracks then lays its places along.
        loose = true: the part is a template kept out of the world (Reactor/Patches), which
        whoever asked must hold on to until done() has read its set.
    Shards.recut(jobs, done)
        jobs: { { template, points }, ... } (Reactor/Recut's): cuts each template, a fragment of an
        earlier cut, around its points, which are in the space of the part it came from. Calls
        done(results) with the shards of each job, or false, in the jobs' order. Returns at once.
        These are a play's own and are not kept. A job with a bladeFrame (Reactor/Recarve's) is
        a piece cut again by a blade: Reactor/Carve's to cut.

    Kept sets are held by the part alone (weak keys): they go when the part does, and a part
    cut again under another key drops its old set. Nothing here is saved with the place: the
    engine does not keep fragments across sessions, so they are cut again in each.
]]

local GeometryService = game:GetService("GeometryService")
local Refusals = require(script.Parent.Refusals)
local Sites = require(script.Parent.Sites)
local Dice = require(script.Parent.Dice)
local Carve = require(script.Parent.Carve)
local LayerCuts = require(script.Parent.LayerCuts)

-- Cuts running at once.
local WORKERS = 4
-- A hit is the same hit within this many studs: the key rounds to it.
local HIT_STEP = 0.5

local Shards = {}

-- part -> { key = string, shards = table or false }
local kept = setmetatable({}, { __mode = "k" })

-- Whether the engine's fragments of a part come back with its colours in their geometry.
-- Those of a union that shows its own parts' colours do (UsePartColor off, as Studio's
-- Union leaves it): white MeshParts whose outer faces carry each part's colour and whose
-- cut faces the union's own. Given the union's Color as well they show it twice, too dark
-- (measured in Studio, 2026-10-13). Fragments of a mesh part, a plain part and a union
-- that uses its part colour come back in that one Color.
local function bakesColours(part)
    return part:IsA("PartOperation") and not part.UsePartColor
end

Shards.refused = Refusals.refused
Shards.explain = Refusals.explain

function Shards.cuttable(part)
    if part:IsA("MeshPart") then
        return not Refusals.refused(part)
    end
    if part:IsA("PartOperation") then
        return true
    end
    if part:IsA("Part") or part:IsA("WedgePart") or part:IsA("CornerWedgePart") then
        -- A Part that carries a mesh draws the mesh, which is not what the engine would
        -- cut.
        return part:FindFirstChildWhichIsA("DataModelMesh") == nil
    end
    return false
end

function Shards.key(part, count, seed, hit, reach, grid, line)
    local size = part.Size
    local shape = part.ClassName
    if part:IsA("MeshPart") then
        shape ..= part.MeshId
    elseif part:IsA("Part") then
        shape ..= part.Shape.Name
    elseif bakesColours(part) then
        -- A union cut while it showed its parts' colours is no cut for one that uses its
        -- own.
        shape ..= ":baked"
    end
    local where = "even"
    if hit then
        where = string.format(
            "%d,%d,%d",
            math.round(hit.X / HIT_STEP),
            math.round(hit.Y / HIT_STEP),
            math.round(hit.Z / HIT_STEP)
        )
    end
    if reach then
        where = string.format("cracks:%s:%d", where, math.round(reach / HIT_STEP))
    end
    if line then
        -- A split is its path's two ends, its reach and the numbers it wanders by.
        local points = line.path.points
        local first, last = points[1], points[#points]
        where = string.format(
            "%s:split:%d,%d,%d:%d,%d,%d:%.2f:%d",
            where,
            math.round(first.X / HIT_STEP),
            math.round(first.Y / HIT_STEP),
            math.round(first.Z / HIT_STEP),
            math.round(last.X / HIT_STEP),
            math.round(last.Y / HIT_STEP),
            math.round(last.Z / HIT_STEP),
            line.reach,
            line.seed or 0
        )
    end
    if grid then
        where = "blocks"
    end
    return string.format("%s|%.3f,%.3f,%.3f|%d|%d|%s", shape, size.X, size.Y, size.Z, count, seed, where)
end

function Shards.get(part, key)
    local set = kept[part]
    if set and set.key == key then
        return set.shards
    end
    return nil
end

-- The engine's fragments of `part` around world points, or nil and the engine's reason.
-- Yields. A wedge is refused as it is and accepted as a union of itself alone.
local function fragment(part, points)
    local ok, result = pcall(function()
        return GeometryService:FragmentAsync(part, points)
    end)
    if ok and type(result) == "table" then
        return result
    end
    local reason = nil
    if not ok then
        reason = tostring(result)
    end
    local united, union = pcall(function()
        return GeometryService:UnionAsync(part, {})
    end)
    local solid = united and type(union) == "table" and union[1] or nil
    if not solid then
        return nil, reason
    end
    ok, result = pcall(function()
        return GeometryService:FragmentAsync(solid, points)
    end)
    solid:Destroy()
    if ok and type(result) == "table" then
        return result
    end
    return nil, reason
end

-- A fragment as a shard of the part whose frame is `frame`.
local function shardOf(template, frame, fixed, siteIndex)
    local extents = template.ExtentsCFrame
    return {
        template = template,
        box = frame:ToObjectSpace(extents),
        size = template.ExtentsSize,
        standOffset = extents:ToObjectSpace(template.CFrame),
        fixed = fixed,
        siteIndex = siteIndex
    }
end

-- A copy of a part the engine takes as it is: Archivable, and out of the world.
local function solidCopy(part)
    local copy = Instance.fromExisting(part)
    copy.Archivable = true
    copy.Anchored = true
    return copy
end

-- What of the box of `template` lies inside `part`: the engine's intersection of a plain
-- white box of that frame and size with the part, which keeps the box's frame. into: what
-- takes the part's place to the template's space, when the template does not stand where
-- it is cut from (a patch's stands at the world's origin); nil for one that does. nil
-- when they share nothing or the engine refuses. Yields.
local function clip(template, part, into)
    local other = solidCopy(part)
    if into then
        other.CFrame = into * part.CFrame
    end
    -- White, as every source of a cut is: the faces the part gives carry its colour in
    -- their geometry, and a stand-in is given its part's colour on top.
    other.Color = Color3.new(1, 1, 1)
    if other:IsA("PartOperation") then
        other.UsePartColor = true
    end
    local box = Instance.new("Part")
    box.Anchored = true
    box.Size = template.Size
    box.CFrame = template.CFrame
    box.Color = Color3.new(1, 1, 1)
    local ok, result = pcall(function()
        return GeometryService:IntersectAsync(box, { other })
    end)
    box:Destroy()
    other:Destroy()
    if not ok or type(result) ~= "table" or not result[1] then
        return nil
    end
    for position = 2, #result do
        result[position]:Destroy()
    end
    return result[1]
end

LayerCuts.use(fragment, shardOf, clip)

-- The engine's first intersection with a part's shape takes most of a second, every later
-- one a frame (measured in Studio, 2026-10-13: 667 ms, then 17). A skin is asked about
-- once, ahead of its first crack (Reactor/Entries.prepare). Returns at once.
local warmed = setmetatable({}, { __mode = "k" })
function Shards.warm(part)
    if warmed[part] then
        return
    end
    warmed[part] = true
    task.spawn(function()
        local probe = Instance.new("Part")
        probe.Size = Vector3.new(1, 1, 1)
        probe.CFrame = part.CFrame
        local made = clip(probe, part, nil)
        probe:Destroy()
        if made then
            made:Destroy()
        end
    end)
end

-- `part` with boxes taken out of it ({ { frame, size }, ... }): one new part that keeps
-- the part's frame and look, out of the world, or nil when nothing is left or the engine
-- refuses. Yields. Reactor/SkinDisplay draws what is intact of a skin with it.
function Shards.without(part, boxes)
    local source = solidCopy(part)
    local cutters = table.create(#boxes)
    for position, box in ipairs(boxes) do
        local cutter = Instance.new("Part")
        cutter.Anchored = true
        cutter.Size = box.size
        cutter.CFrame = box.frame
        cutters[position] = cutter
    end
    local ok, result = pcall(function()
        return GeometryService:SubtractAsync(source, cutters, { SplitApart = false })
    end)
    source:Destroy()
    for _, cutter in ipairs(cutters) do
        cutter:Destroy()
    end
    if not ok or type(result) ~= "table" or not result[1] then
        return nil
    end
    for position = 2, #result do
        result[position]:Destroy()
    end
    return result[1]
end

-- What the engine is given to cut of a part. It refuses one that is not Archivable
-- (measured in Studio, 2026-10-13: at once, "CSG: Part is not archivable"), and every
-- copy the runtime emits is not; Reactor/HandOver makes Reactors of those. Such a part is
-- cut as a copy of itself that is Archivable and kept out of the world. The second value
-- is true for a copy made here, which whoever asked destroys.
local function archivable(part)
    if part.Archivable then
        return part, false
    end
    local copy = Instance.fromExisting(part)
    copy.Archivable = true
    return copy, true
end

-- Cuts one job and returns its shards, or false. Yields.
local function cut(job)
    local part = job.part
    if not part.Parent and not job.loose then
        return false
    end
    -- A patch of a stacked ground (Reactor/Layers): one that lies in a single layer is
    -- cut as any patch and its shards marked with that layer.
    local shares = job.layers
    local stacked = shares ~= nil and #shares > 1
    if job.bladeFrame then
        if stacked then
            return LayerCuts.carve(job, part.CFrame, Carve.cut)
        end
        -- Only a mesh's own refusal is kept and told; any other failed carve moves whole
        -- in silence.
        local carved, refusal = Carve.cut(job, fragment, shardOf)
        if refusal and Refusals.notSolid(refusal) and not job.loose then
            Refusals.refuse(part, refusal)
        end
        if carved and shares then
            LayerCuts.stamp(carved, shares[1])
        end
        return carved
    end
    local frame = part.CFrame
    local whole, madeHere = archivable(part)
    local random = Sites.sequence(job.seed)
    local offsets
    local strike, split = nil, nil
    if job.grid then
        offsets = Dice.centres(part.Size, job.count)
    elseif job.reach then
        -- A ground's patch (loose) is always cut: one left whole could never crack again.
        offsets, strike, split = Sites.cracks(part.Size, job.count, job.hit, job.reach, random, {
            face = job.face,
            fill = job.loose == true,
            line = job.line
        })
    elseif job.hit then
        offsets = Sites.aroundHit(part.Size, job.count, job.hit, random)
    else
        offsets = Sites.even(part.Size, job.count, random)
    end
    local points = table.create(#offsets)
    for index, offset in ipairs(offsets) do
        points[index] = frame:PointToWorldSpace(offset)
    end

    if stacked then
        local layered = LayerCuts.cut(job, whole, frame, points, split)
        if madeHere then
            whole:Destroy()
        end
        if layered then
            layered.sites = offsets
            layered.strike = strike
        end
        return layered
    end

    -- Cracked ground: the crust is cut off its base first, and only the crust into
    -- pieces. A fragment's Index is the place of its point among those the cut was given.
    local source = whole
    local crust, base = nil, nil
    if split then
        local halves =
            fragment(whole, { frame:PointToWorldSpace(split.inCrust), frame:PointToWorldSpace(split.inBase) })
        if halves and #halves == 2 then
            for _, entry in ipairs(halves) do
                if entry.Index == 1 then
                    crust = entry.Instance
                else
                    base = entry.Instance
                end
            end
        end
        if crust and base then
            source = crust
        else
            base = nil
        end
    end

    local fragments, reason = fragment(source, points)
    if crust then
        crust:Destroy()
    end
    if madeHere then
        whole:Destroy()
    end
    if not fragments or #fragments < 2 then
        if base then
            base:Destroy()
        end
        if reason and not job.loose then
            Refusals.refuse(part, reason)
        end
        return false
    end
    Refusals.cut(part)
    local shards = table.create(#fragments + 1)
    for _, entry in ipairs(fragments) do
        table.insert(shards, shardOf(entry.Instance, frame, false, entry.Index))
    end
    if base then
        table.insert(shards, shardOf(base, frame, true, nil))
    end
    if bakesColours(part) then
        for _, shard in ipairs(shards) do
            shard.baked = true
        end
    end
    if shares then
        LayerCuts.stamp(shards, shares[1])
    end
    shards.sites = offsets
    shards.strike = strike
    return shards
end

-- Cuts one fragment of an earlier cut again and returns its shards, or false. Yields. A
-- fragment keeps the frame of the part it was cut from, which is the frame its points are
-- in.
local function cutAgain(job)
    if job.bladeFrame then
        local carved, refusal = Carve.cut(job, fragment, shardOf)
        -- A whole part cut again is cut as itself: its mesh may be what the engine
        -- refuses.
        if refusal and Refusals.notSolid(refusal) and job.part and not job.template and not job.blockSize then
            Refusals.refuse(job.part, refusal)
        end
        return carved
    end
    if job.layered then
        return LayerCuts.cutAgain(job)
    end
    local template = job.template
    local frame = template.CFrame
    local points = table.create(#job.points)
    for index, offset in ipairs(job.points) do
        points[index] = frame:PointToWorldSpace(offset)
    end
    local fragments = fragment(template, points)
    if not fragments or #fragments < 2 then
        return false
    end
    local shards = table.create(#fragments)
    for _, entry in ipairs(fragments) do
        table.insert(shards, shardOf(entry.Instance, frame, false, entry.Index))
    end
    return shards
end

function Shards.judge(part, done)
    Refusals.judge(part, fragment, done)
end

function Shards.prepare(jobs, done)
    local total = #jobs
    if total == 0 then
        done()
        return
    end
    local taken = 0
    local finished = 0
    local function work()
        while taken < total do
            taken += 1
            local job = jobs[taken]
            local ok, shards = pcall(cut, job)
            kept[job.part] = { key = job.key, shards = ok and shards or false }
            finished += 1
        end
        if finished == total and done then
            local callback = done
            done = nil
            callback()
        end
    end
    for _ = 1, math.min(WORKERS, total) do
        task.spawn(work)
    end
end

function Shards.recut(jobs, done)
    local total = #jobs
    local results = table.create(total, false)
    if total == 0 then
        done(results)
        return
    end
    local taken = 0
    local finished = 0
    local function work()
        while taken < total do
            taken += 1
            local position = taken
            local ok, shards = pcall(cutAgain, jobs[position])
            results[position] = ok and shards or false
            finished += 1
        end
        if finished == total and done then
            local callback = done
            done = nil
            callback(results)
        end
    end
    for _ = 1, math.min(WORKERS, total) do
        task.spawn(work)
    end
end

return Shards
