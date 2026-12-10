--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    Shards  -  what a part breaks into with Break = "Shards": fragments cut by the engine
    (GeometryService:FragmentAsync) around points of ours (Reactor/Sites), kept out of the world as
    templates that Reactor/Display copies. The part is read, never changed. Break = "Blocks" on a part
    that is not a plain box comes here too, cut around a grid (Reactor/Dice.centres).
    A cut yields, and a play needs its pieces up front, so shards are cut ahead and kept per part under
    a key naming all the cut depends on; a Reactor without them answers its Force a few frames late.
      Shards.cuttable(part), Shards.refused(part), Shards.explain(part), Shards.judge(part, done)
      Shards.key(part, count, seed, hit, reach, grid) -> string
      Shards.get(part, key) -> shards | false (refused, or under two: moves whole) | nil (not cut yet)
          shards: { { template, box, size, standOffset, fixed, siteIndex, baked } }, .sites, .strike.
          A stand-in at frame F stands at F * standOffset. Cracked ground is cut into crust and base
          first, then the crust into pieces. A blade's cut is Reactor/Carve's.
      Shards.prepare(jobs, done): jobs { { part, key, count, seed, hit, reach, grid, face, line, loose } }
      Shards.recut(jobs, done): jobs { { template, points } }, a play's own, not kept
      Shards.without(part, boxes) -> the part with boxes taken out (Reactor/SkinDisplay)
    A kept set goes with its part (InstanceMap). Fragments are never saved: each session cuts again.
]]

local GeometryService = game:GetService("GeometryService")
local Refusals = require(script.Parent.Refusals)
local Sites = require(script.Parent.Sites)
local Dice = require(script.Parent.Dice)
local Carve = require(script.Parent.Carve)
local LayerCuts = require(script.Parent.LayerCuts)
local InstanceMap = require(script.Parent.Parent.InstanceMap)

-- Cuts running at once.
local WORKERS = 4
-- A hit is the same hit within this many studs: the key rounds to it.
local HIT_STEP = 0.5

local Shards = {}

-- part -> { key = string, shards = table or false }
local kept = InstanceMap.new()

-- Whether a part's fragments come with its colours in their geometry: a union showing its
-- parts' colours (UsePartColor off) does, and given its Color too would show it twice,
-- too dark.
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
        -- A cut with the parts' colours is no cut for a union using its own.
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
        -- A split is its path's ends, its reach and its wander.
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
    local set = kept:get(part)
    if set and set.key == key then
        return set.shards
    end
    return nil
end

-- The engine's fragments of `part` around world points, or nil and its reason. Yields. A
-- wedge is cut as a union of itself.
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

-- What of `template`'s box lies inside `part` (the engine's intersection, keeping the
-- box's frame). into: the part's place in the template's space when the template stands
-- elsewhere. nil when nothing is shared or the engine refuses. Yields.
local function clip(template, part, into)
    local other = solidCopy(part)
    if into then
        other.CFrame = into * part.CFrame
    end
    -- White, as every cut's source is; a stand-in is given its part's colour on top.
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

-- The engine's first intersection with a shape is slow, later ones fast: a skin is warmed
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

-- `part` with boxes taken out: one new part, out of the world, or nil. Yields.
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

-- What is given to the engine to cut. It refuses a part that is not Archivable, as every
-- runtime copy is (Reactor/HandOver makes Reactors of those): such a part is cut as an
-- Archivable copy, the second value true for whoever asked to destroy it.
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
    -- A stacked ground's patch within one layer is cut as any patch, its shards marked
    -- with the layer.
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

    -- Cracked ground: crust off its base first, then the crust into pieces. A fragment's
    -- Index is its point's place in the cut.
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

-- Cuts a fragment of an earlier cut again (it keeps its part's frame, the frame of its
-- points).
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
            kept:set(job.part, { key = job.key, shards = ok and shards or false })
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
