--[[
    Refusals  -  what the engine has said, this session, of the meshes it was asked to cut.

    A mesh that is not a closed solid is refused by every call of the engine's solid modelling
    (Fragment, Subtract, Intersect, Union: "Non-manifold mesh part"), whatever the part's size
    and the points. That refusal takes about half a second whenever the engine was not asked
    about the mesh in the two seconds before, and a millisecond otherwise (measured in Studio,
    2026-10-13). So a refusal is kept by mesh for the session, and a mesh is asked about ahead
    of the Force that would cut it (Refusals.judge): a part of a refused mesh moves whole at
    once, with no wait for the engine.
    A mesh is named by its MeshId or, for a mesh part made of an EditableMesh, by that mesh,
    which its copies share (measured). A plugin cannot read a mesh it does not own, so a mesh
    cannot be closed here either.

    Refusals.refused(part) -> boolean   a mesh part whose mesh the engine refused as not solid
    Refusals.notSolid(reason) -> boolean   whether an engine's reason is that refusal
    Refusals.cut(part)                  the engine cut a part: its mesh is one it cuts
    Refusals.refuse(part, reason)       a cut the engine refused, with its reason: kept when
                                        the mesh itself is the reason, and told (below)
    Refusals.explain(part)              tells why a part that was to be cut moves whole, when
                                        its mesh was refused
    Refusals.judge(part, fragment, done)
        Asks the engine, once a mesh a session, whether it cuts a mesh part at all: a cut in
        two of a copy kept out of the world, by fragment(part, points) -> fragments | nil,
        reason (Reactor/Shards'). Calls done() when the engine's word is in: at once for a
        mesh already asked about and for a part that is no mesh part. Returns at once.

    Told: one line in the Output (Log.warn) for each mesh, or part without one, a session.
]]

local Log = require(script.Parent.Parent.Log)

-- Probes of a mesh running at once.
local JUDGES = 2
-- The engine's word for a mesh that is not a closed solid.
local NOT_SOLID = "manifold"

local Refusals = {}

-- mesh -> the engine's reason once it refused the mesh as not solid, true once it cut it,
-- the list of who waits while it is being asked. Weak keys: an EditableMesh goes with its
-- last part; a MeshId, a string, stays.
local verdicts = setmetatable({}, { __mode = "k" })
-- The meshes, and the parts that have no mesh, whose refusal has been told.
local told = setmetatable({}, { __mode = "k" })
-- The parts whose meshes wait to be asked about, and how many probes run.
local waiting = {}
local judges = 0

local function contentObject(part)
    return part.MeshContent.Object
end

-- What names a mesh part's mesh, or nil for any other part.
local function meshOf(part)
    if not part:IsA("MeshPart") then
        return nil
    end
    local id = part.MeshId
    if id ~= nil and id ~= "" then
        return id
    end
    local ok, object = pcall(contentObject, part)
    if ok then
        return object
    end
    return nil
end

local function notSolid(reason)
    return string.find(reason, NOT_SOLID, 1, true) ~= nil
end
Refusals.notSolid = notSolid

local function tell(part, reason)
    local key = meshOf(part) or part
    if told[key] then
        return
    end
    told[key] = true
    local hint = ""
    if notSolid(reason) then
        hint = " A mesh must be a closed solid to be cut."
    end
    Log.warn(
        string.format(
            "[Part-Icles] Reactor: the engine will not cut %s (%s), so it moves whole.%s",
            part:GetFullName(),
            reason,
            hint
        )
    )
end

-- Keeps the engine's word on a mesh and answers who waited for it. A refusal stays.
local function settle(mesh, verdict)
    local before = verdicts[mesh]
    if type(before) == "string" then
        return
    end
    verdicts[mesh] = verdict
    if type(before) == "table" then
        for _, done in ipairs(before) do
            done()
        end
    end
end

function Refusals.refused(part)
    local mesh = meshOf(part)
    return mesh ~= nil and type(verdicts[mesh]) == "string"
end

function Refusals.cut(part)
    local mesh = meshOf(part)
    if mesh then
        settle(mesh, true)
    end
end

function Refusals.refuse(part, reason)
    local mesh = meshOf(part)
    if mesh and notSolid(reason) then
        settle(mesh, reason)
    end
    tell(part, reason)
end

function Refusals.explain(part)
    local mesh = meshOf(part)
    local reason = mesh and verdicts[mesh]
    if type(reason) == "string" then
        tell(part, reason)
    end
end

-- Asks the engine about the meshes that wait, one after another. Yields.
local function judgeWaiting(fragment)
    while #waiting > 0 do
        local part = table.remove(waiting, 1)
        local mesh = meshOf(part)
        local copy = Instance.fromExisting(part)
        copy.Archivable = true
        copy.Anchored = true
        local frame = copy.CFrame
        local reach = copy.Size / 4
        local fragments, reason = fragment(copy, { frame:PointToWorldSpace(reach), frame:PointToWorldSpace(-reach) })
        copy:Destroy()
        for _, entry in ipairs(fragments or {}) do
            entry.Instance:Destroy()
        end
        if mesh then
            if reason and notSolid(reason) then
                settle(mesh, reason)
            else
                settle(mesh, true)
            end
        end
    end
    judges -= 1
end

function Refusals.judge(part, fragment, done)
    local mesh = meshOf(part)
    local verdict = nil
    if mesh then
        verdict = verdicts[mesh]
    end
    if type(verdict) == "table" then
        if done then
            table.insert(verdict, done)
        end
        return
    end
    if not mesh or verdict ~= nil then
        if done then
            done()
        end
        return
    end
    verdicts[mesh] = { done }
    table.insert(waiting, part)
    if judges < JUDGES then
        judges += 1
        task.spawn(judgeWaiting, fragment)
    end
end

return Refusals
