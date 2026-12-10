--[[
    CutPlan  -  what the engine is asked to cut of a Reactor at rest, and what is kept of it
    already. Part of the Reactor mixin's entry-making (Reactor/Entries), split out for size.

    A Reactor's parts are cut by the engine with Break = "Shards" or "Blocks" (a plain box is
    left to Reactor/Dice with Blocks), and whatever its Break by the blade of a Force that has a
    Cut (Reactor/Blade, Reactor/Carve): a part the blade touches is carved, every other part
    keeps the cut of its Break.

    CutPlan.byEngine(data) -> whether the Reactor's Break is cut by the engine at all
    CutPlan.waitsForHit(data) -> whether its Shard Pattern is cut around a Force, and so only
        once one has arrived
    CutPlan.strike(data, record) -> strike or nil
        What an arriving Force means for the cut: nil when it means nothing.
        strike = { hit, reach, field, blade, mode }
          hit           where the Force is, for the patterns cut around it
          reach, field  with Shard Pattern "Cracks": the Force's Range, and its field, since a
                        Linear one splits the ground along its line (Reactor/Fissure)
          blade, mode   for a Force with a Cut: its blade and what becomes of the part. Such a
                        Force cracks no ground: a part its blade misses is cut around the hit
    CutPlan.grounds(reactor) -> grounds, isGround
        The Reactor's grounds (Reactor/Layers) and the set of the parts that are of them: its
        plain blocks, and each mesh part or union that lies on one as its skin.
    CutPlan.of(reactor, data, grounds, strike) -> sets, jobs
        sets: part -> its kept shards, for the parts that have them (a part without moves
        whole). jobs: the parts still to be cut (Reactor/Shards.prepare). A part the rings of
        cracked ground do not reach moves whole. grounds = true: the Reactor's plain boxes are
        grounds, left to Reactor/Wounds.
        A part whose mesh the engine has refused gets no job and moves whole at once; the
        Output says why, once a mesh a session (Shards.explain).
]]

local Shards = require(script.Parent.Shards)
local Sites = require(script.Parent.Sites)
local Fissure = require(script.Parent.Fissure)
local Pieces = require(script.Parent.Pieces)
local Blade = require(script.Parent.Blade)
local Carve = require(script.Parent.Carve)
local Layers = require(script.Parent.Layers)

local CutPlan = {}

function CutPlan.byEngine(data)
    return data.Break == "Shards" or data.Break == "Blocks"
end

function CutPlan.waitsForHit(data)
    return data.Break == "Shards" and (data.ShardPattern == "Around hit" or data.ShardPattern == "Cracks")
end

function CutPlan.strike(data, record)
    if not record then
        return nil
    end
    local strike = {}
    if CutPlan.waitsForHit(data) then
        strike.hit = record.field.origin.Position
    end
    if record.cut then
        strike.blade = Blade.of(record.field, record.cut)
        strike.mode = record.cut.mode
    elseif strike.hit and data.ShardPattern == "Cracks" then
        strike.reach = record.field.range
        strike.field = record.field
    end
    if not strike.hit and not strike.blade then
        return nil
    end
    return strike
end

-- The split a Linear Force makes of a part that is cut whole: its line in the part's
-- space with the face it lies on, or nil for any other Force (Reactor/Fissure.of). The
-- path is drawn from the Force's place alone, as Reactor/Footprint and Reactor/Recut draw
-- it.
local function splitOf(part, hit, hitInPart, field)
    local axis, side = Sites.face(part.Size, hitInPart)
    local normal = Sites.alongFace(axis, 0, 0, side)
    local seed = Sites.seedAt(hit)
    local line = Fissure.of(field, part.CFrame, normal * (part.Size[axis] / 2), normal, Sites.sequence(seed))
    if line then
        line.seed = seed
        line.face = { axis = axis, side = side }
    end
    return line
end

-- The cut of one part by a Force's blade, or nil for a part the blade does not touch, one
-- the engine cannot cut, and a ground.
local function carveJob(part, data, seed, strike, grounds)
    local blade = strike.blade
    if not Shards.cuttable(part) or (grounds and grounds[part]) then
        if Shards.refused(part) and Blade.touches(blade, part.ExtentsCFrame, part.ExtentsSize) then
            Shards.explain(part)
        end
        return nil
    end
    local frame = part.CFrame
    -- Where the part's shape is, which need not be around its CFrame (Reactor/Pieces).
    if not Blade.touches(blade, part.ExtentsCFrame, part.ExtentsSize) then
        return nil
    end
    -- Pieces breaks the sides into the part's own pieces: a part with no Break has none.
    local count = 0
    if strike.mode == "Pieces" and CutPlan.byEngine(data) then
        count = Sites.count(part.Size, data.Pieces)
    end
    local grid = data.Break == "Blocks"
    local bladeFrame = Blade.inPart(blade, frame)
    local ribbon, ribbonFrame = Blade.ribbonFor(blade, frame, part.Size, frame:Inverse())
    return {
        part = part,
        key = Carve.key(part, bladeFrame, blade.size, strike.mode, count, seed, grid, blade.grain),
        bladeFrame = bladeFrame,
        bladeSize = blade.size,
        ribbon = ribbon,
        ribbonFrame = ribbonFrame,
        slash = {
            origin = frame:PointToObjectSpace(blade.origin),
            normal = frame:VectorToObjectSpace(blade.normal),
            heading = frame:VectorToObjectSpace(blade.heading),
            kerf = blade.kerf
        },
        mode = strike.mode,
        count = count,
        seed = seed,
        grid = grid
    }
end

-- The cut of one part by its Reactor's Break, or nil for a part that moves whole.
local function breakJob(part, data, seed, strike, grounds)
    local blocks = data.Break == "Blocks"
    local count = Sites.count(part.Size, data.Pieces)
    -- A plain box is cut by arithmetic with Blocks, and as a ground is not cut whole at
    -- all.
    if (blocks and Pieces.isPlainBlock(part)) or (grounds and grounds[part]) then
        count = 0
    end
    local hit = strike and strike.hit
    local reach = strike and strike.reach
    local hitInPart = nil
    if hit then
        hitInPart = part.CFrame:PointToObjectSpace(hit)
        local nearest = Sites.hitIn(part.Size, hitInPart)
        if not reach then
            hitInPart = nearest
        elseif (hitInPart - nearest).Magnitude > reach * Sites.RUN_ON then
            count = 0
        end
    end
    if count < 2 or not Shards.cuttable(part) then
        if count >= 2 then
            Shards.explain(part)
        end
        return nil
    end
    local line = nil
    if reach and strike.field then
        line = splitOf(part, hit, hitInPart, strike.field)
    end
    return {
        part = part,
        key = Shards.key(part, count, seed, hitInPart, reach, blocks, line),
        count = count,
        seed = seed,
        hit = hitInPart,
        reach = reach,
        grid = blocks,
        line = line,
        face = line and line.face
    }
end

-- A Reactor's grounds (Reactor/Layers) and the set of the parts that are of them: its
-- plain blocks, and the mesh parts and unions that lie on one as its skin.
function CutPlan.grounds(reactor)
    local blocks = {}
    local others = {}
    local isGround = {}
    for _, part in ipairs(Pieces.parts(reactor)) do
        if Pieces.isPlainBlock(part) then
            isGround[part] = true
            table.insert(blocks, part)
        elseif (part:IsA("MeshPart") or part:IsA("PartOperation")) and Shards.cuttable(part) then
            table.insert(others, part)
        end
    end
    local grounds, skins = Layers.grounds(blocks, others)
    for part in pairs(skins) do
        isGround[part] = true
    end
    return grounds, isGround
end

function CutPlan.of(reactor, data, grounds, strike)
    local sets = {}
    local jobs = {}
    -- The parts Reactor/Wounds cracks where they are struck, which are never cut whole.
    if grounds then
        local _
        _, grounds = CutPlan.grounds(reactor)
    end
    local engine = CutPlan.byEngine(data)
    for order, part in ipairs(Pieces.parts(reactor)) do
        local seed = order * 7919 + 13
        local job = nil
        if strike and strike.blade then
            job = carveJob(part, data, seed, strike, grounds)
        end
        if not job and engine then
            job = breakJob(part, data, seed, strike, grounds)
        end
        if job then
            local shards = Shards.get(part, job.key)
            if shards == nil then
                table.insert(jobs, job)
            elseif shards then
                sets[part] = shards
            end
        end
    end
    return sets, jobs
end

return CutPlan
