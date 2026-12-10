--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    RollLock  -  a native ParticleEmitter's Lock Roll (attribute LockRoll, with Orientation
    VelocityPerpendicular). Roblox turns such a particle so its image's top is world up flattened onto
    its plane (world -Z facing straight up, +Z straight down), never reading the parent's turn. With
    Lock Roll the image turns with the parent: a burst is emitted by helper copies of the emitter, one
    per spread direction, each with its Rotation corrected. Copies, since an emitter spawns all of a
    frame's particles with the direction it has when the engine steps.
      RollLock.applies(emitter), RollLock.emit(emitter, count)
      RollLock.engineTop(normal), RollLock.correction(frame, localDirection) -> degrees
      RollLock.tilt(localDirection, spreadDegrees, random) -> CFrame (no twist)
      RollLock.trackSpin(pData), RollLock.spinOf(pData) -> degrees a second (Follow Spin)
      RollLock.step(dt), RollLock.reset(), RollLock.pools() (offline test)
    Helpers live in the runtime folder; an attachment's hang on a holder part shared by its Lock Roll
    emitters, a part's are parts of its size. A change to a COPIED property reaches every helper at
    once. Only what Particles.fireEmitter fires is reached, not an Enabled emitter. Helpers and holders
    are given back and reused; what stays unused IDLE_SECONDS goes.
    Follow Spin (FollowSpin): each burst gets RotSpeed plus the spin of the nearest spinning copy above
    the emitter about the burst's direction, at the burst.
]]

local RunService = game:GetService("RunService")
local VisualHost = require(script.Parent.VisualHost)
local InstanceMap = require(script.Parent.InstanceMap)
local PartConstants = require(script.Parent.PartConstants)
local GraphMod = require(script.Parent.Graph)

local RollLock = {}

-- Directions in one burst at most; a bigger burst shares them.
local MOST_DIRECTIONS = 12
-- Helpers an emitter may hold: two bursts in one frame still find helpers not yet aimed.
local MOST_HELPERS = MOST_DIRECTIONS * 2
-- A pool is given back this long after its last particle died; a kept holder or helper
-- goes after as long unused.
local IDLE_SECONDS = 5
-- A holder's side in studs (a number, so loading touches no Vector3).
local HOLDER_SIDE = 0.05
-- Below this, world up has no direction left in the plane.
local FLAT = 1e-4
-- RotSpeed turns the image the same way round its normal as the parent, against
-- Rotation's sense.
local SPIN_SIGN = 1
-- The share of a life an angle graph's slope is read over, either side of now.
local SLOPE_SPAN = 0.01
-- Copied from the emitter. Rotation, SpreadAngle, Rate and Enabled are the helper's own.
local COPIED = {
    "Acceleration",
    "Brightness",
    "Color",
    "Drag",
    "EmissionDirection",
    "FlipbookFramerate",
    "FlipbookLayout",
    "FlipbookMode",
    "FlipbookStartRandom",
    "FlipbookSizeX",
    "FlipbookSizeY",
    "Lifetime",
    "LightEmission",
    "LightInfluence",
    "LockedToPart",
    "Orientation",
    "RotSpeed",
    "Shape",
    "ShapeInOut",
    "ShapePartial",
    "ShapeStyle",
    "Size",
    "Speed",
    "Squash",
    "Texture",
    "TimeScale",
    "Transparency",
    "VelocityInheritance",
    "WindAffectsDrag",
    "ZOffset"
}
local IS_COPIED = {}
for _, property in ipairs(COPIED) do
    IS_COPIED[property] = true
end

local pools = {}
-- holders[attachment] = { part, parent, users, spare, followed }, shared by its emitters.
local holders = {}
-- Holders no emitter stands on and part helpers none uses, kept for the next copies.
local keptHolders = {}
local keptParts = {}
-- Seconds of Heartbeat so far, to age kept holders and helpers.
local clock = 0
-- Copies that turn by a play's RotSpeed -> that play; an ended play (_reclaimed) lends
-- none.
local spinning = InstanceMap.new()
local frameNumber = 0
local heartbeat = nil
-- Made on the first spread.
local random = nil

function RollLock.engineTop(normal)
    local top = Vector3.yAxis - normal * normal.Y
    if top.Magnitude < FLAT then
        -- Facing straight up: world -Z; straight down: world +Z.
        if normal.Y > 0 then
            return -Vector3.zAxis
        end
        return Vector3.zAxis
    end
    return top.Unit
end

function RollLock.correction(frame, localDirection)
    local normal = frame:VectorToWorldSpace(localDirection)
    local shown = RollLock.engineTop(normal)
    -- On an unturned parent the top is Roblox's own; the parent's frame carries it.
    local wanted = frame:VectorToWorldSpace(RollLock.engineTop(localDirection))
    -- Rotation turns the image the other way round the normal.
    return -math.deg(math.atan2(normal:Dot(shown:Cross(wanted)), shown:Dot(wanted)))
end

-- The two axes SpreadAngle's X and Y turn `localDirection` about.
local function spreadAxes(localDirection)
    if math.abs(localDirection.Y) > 0.5 then
        return Vector3.xAxis, Vector3.zAxis
    elseif math.abs(localDirection.Z) > 0.5 then
        return Vector3.xAxis, Vector3.yAxis
    end
    return Vector3.zAxis, Vector3.yAxis
end

function RollLock.tilt(localDirection, spreadDegrees, rng)
    local first, second = spreadAxes(localDirection)
    local turned = CFrame.fromAxisAngle(first, math.rad(rng:NextNumber(-spreadDegrees.X, spreadDegrees.X)))
        * CFrame.fromAxisAngle(second, math.rad(rng:NextNumber(-spreadDegrees.Y, spreadDegrees.Y)))
    local direction = turned:VectorToWorldSpace(localDirection)
    -- The shortest turn onto that direction: no twist about it, so the image keeps its
    -- roll.
    local axis = localDirection:Cross(direction)
    if axis.Magnitude < FLAT then
        return CFrame.identity
    end
    return CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(localDirection:Dot(direction), -1, 1)))
end

-- The parent's frame as every link is read (a Bone's animated pose).
local function parentFrame(emitter)
    return PartConstants.resolveLinkCFrame(emitter.Parent)
end

-- A graph that never changes is kept as a value (StaticPass).
local STATIC_KEYS = { RotSpeedX = "_staticRotSpeedX", RotSpeedY = "_staticRotSpeedY", RotSpeedZ = "_staticRotSpeedZ" }

function RollLock.trackSpin(pData)
    local graphs = pData.Graphs
    if not pData.VisualPart or not graphs then
        return
    end
    for key, staticKey in pairs(STATIC_KEYS) do
        -- A speed kept as a value turns only when it is not 0.
        if graphs[key] or (pData[staticKey] or 0) ~= 0 then
            spinning:set(pData.VisualPart, pData)
            return
        end
    end
end

function RollLock.spinOf(pData)
    local graphs, seeds = pData.Graphs, pData.Seeds
    local life = math.max(pData.LifeTime or 1, 1e-3)
    local at = math.clamp((pData._effectiveElapsed or 0) / life, 0, 1)
    local timescale = 1
    if pData._tsOverride ~= nil then
        timescale = pData._tsOverride
    elseif graphs.Timescale then
        timescale = GraphMod.QueryPointsWithTime(at, graphs.Timescale, seeds.Timescale)
    end
    local function rate(key)
        local graph = graphs[key]
        if not graph then
            -- An unchanging value: a speed in Speed mode, a still angle otherwise.
            if pData.RotMode == "Speed" then
                return pData[STATIC_KEYS[key]] or 0
            end
            return 0
        end
        if pData.RotMode == "Speed" then
            return GraphMod.QueryPointsWithTime(at, graph, seeds[key])
        end
        local before = math.max(at - SLOPE_SPAN, 0)
        local after = math.min(at + SLOPE_SPAN, 1)
        local turned = GraphMod.QueryPointsWithTime(after, graph, seeds[key])
            - GraphMod.QueryPointsWithTime(before, graph, seeds[key])
        return turned / ((after - before) * life)
    end
    return Vector3.new(rate("RotSpeedX"), rate("RotSpeedY"), rate("RotSpeedZ")) * timescale
end

-- Degrees a second the nearest spinning copy above the emitter turns about `normal` now.
local function spinAbout(emitter, normal)
    local node = emitter.Parent
    while node do
        local play = spinning:get(node)
        if play and not play._reclaimed and play.VisualPart == node then
            local frame = PartConstants.resolveLinkCFrame(node)
            return frame:VectorToWorldSpace(RollLock.spinOf(play)):Dot(normal)
        end
        node = node.Parent
    end
    return 0
end

function RollLock.applies(emitter)
    if emitter:GetAttribute("LockRoll") ~= true then
        return false
    end
    if emitter.Orientation ~= Enum.ParticleOrientation.VelocityPerpendicular then
        return false
    end
    local parent = emitter.Parent
    return parent ~= nil and (parent:IsA("Attachment") or parent:IsA("BasePart"))
end

local function copyInto(source, helperEmitter)
    for _, property in ipairs(COPIED) do
        helperEmitter[property] = source[property]
    end
end

-- The first kept entry whose part is still in the runtime folder, the latest kept first.
local function takeKept(list, partKey)
    while #list > 0 do
        local entry = table.remove(list)
        if entry[partKey].Parent ~= nil then
            return entry
        end
    end
    return nil
end

-- The attachment's holder: the one its other emitters stand on, a kept one, or a new one.
local function claimHolder(parent)
    local holder = holders[parent]
    if holder and holder.part.Parent == nil then
        holders[parent] = nil
        holder = nil
    end
    if not holder then
        local frame = PartConstants.resolveLinkCFrame(parent)
        holder = takeKept(keptHolders, "part")
        if holder then
            holder.part.CFrame = frame
        else
            local size = Vector3.new(HOLDER_SIDE, HOLDER_SIDE, HOLDER_SIDE)
            holder = {
                part = VisualHost.newCarrier("RollLock", size, frame, VisualHost.getFolder()),
                users = 0,
                spare = {},
                followed = -1
            }
        end
        holder.parent = parent
        holders[parent] = holder
    end
    holder.users += 1
    return holder
end

local function releaseHolder(holder)
    holder.users -= 1
    if holder.users > 0 then
        return
    end
    if holders[holder.parent] == holder then
        holders[holder.parent] = nil
    end
    holder.parent = nil
    if holder.part.Parent ~= nil then
        holder.keptAt = clock
        table.insert(keptHolders, holder)
    end
end

-- A helper given back with its particles cleared, as the emitter's own go when it leaves.
local function giveBack(helper, list)
    helper.emitter:Clear()
    helper.lifeLeft = 0
    helper.usedFrame = -1
    helper.spun = false
    helper.keptAt = clock
    if helper.host.Parent ~= nil then
        table.insert(list, helper)
    end
end

local function releasePool(emitter, pool)
    for _, connection in ipairs(pool.connections) do
        connection:Disconnect()
    end
    -- An attachment's helpers stay on its holder for the next emitter there; a part's are
    -- kept.
    local spare = pool.holder and pool.holder.spare or keptParts
    for _, helper in ipairs(pool.helpers) do
        giveBack(helper, spare)
    end
    if pool.holder then
        releaseHolder(pool.holder)
    end
    pools[emitter] = nil
end

-- An emitter moved to another attachment: its helpers, particles and all, go to that
-- one's holder.
local function moveTo(pool, parent)
    local holder = claimHolder(parent)
    for _, helper in ipairs(pool.helpers) do
        helper.host.Parent = holder.part
    end
    releaseHolder(pool.holder)
    pool.holder = holder
    pool.parent = parent
end

-- Kept entries unused IDLE_SECONDS go (swap-and-pop).
local function retire(list, partKey)
    for index = #list, 1, -1 do
        if clock - list[index].keptAt > IDLE_SECONDS then
            list[index][partKey]:Destroy()
            list[index] = list[#list]
            list[#list] = nil
        end
    end
end

local function stopWhenEmpty()
    if next(pools) == nil and #keptHolders == 0 and #keptParts == 0 and heartbeat then
        heartbeat:Disconnect()
        heartbeat = nil
    end
end

-- LockedToPart particles ride their helper: it stands where the parent is now (a part's
-- takes its size). A shared holder moves once a frame.
local function follow(emitter, pool)
    local frame = parentFrame(emitter)
    local holder = pool.holder
    if holder then
        if pool.parent ~= emitter.Parent then
            moveTo(pool, emitter.Parent)
            holder = pool.holder
        end
        if holder.followed ~= frameNumber then
            holder.followed = frameNumber
            holder.part.CFrame = frame
        end
        return
    end
    local size = emitter.Parent.Size
    for _, helper in ipairs(pool.helpers) do
        if helper.lifeLeft > 0 then
            helper.host.CFrame = frame * helper.tilt
            helper.host.Size = size
        end
    end
end

function RollLock.step(dt)
    frameNumber += 1
    clock += dt
    for emitter, pool in pairs(pools) do
        -- In the emitter's time: a TimeScale of 0 holds them.
        local passed = dt * math.max(emitter.TimeScale, 0)
        local alive = false
        for _, helper in ipairs(pool.helpers) do
            helper.lifeLeft = math.max(0, helper.lifeLeft - passed)
            if helper.lifeLeft > 0 then
                alive = true
            end
        end
        if alive then
            pool.idle = 0
            if emitter.LockedToPart and RollLock.applies(emitter) and pool.onPart == emitter.Parent:IsA("BasePart") then
                follow(emitter, pool)
            end
        else
            pool.idle += dt
            if pool.idle > IDLE_SECONDS then
                releasePool(emitter, pool)
            end
        end
    end
    retire(keptHolders, "part")
    retire(keptParts, "host")
    stopWhenEmpty()
end

function RollLock.reset()
    for emitter, pool in pairs(pools) do
        releasePool(emitter, pool)
    end
    for _, holder in ipairs(keptHolders) do
        holder.part:Destroy()
    end
    for _, helper in ipairs(keptParts) do
        helper.host:Destroy()
    end
    table.clear(keptHolders)
    table.clear(keptParts)
    spinning:clear()
    stopWhenEmpty()
end

local function newPool(emitter)
    local parent = emitter.Parent
    local onPart = parent:IsA("BasePart")
    local pool =
        { emitter = emitter, onPart = onPart, parent = parent, helpers = {}, idle = 0, turn = 0, connections = {} }
    if not onPart then
        pool.holder = claimHolder(parent)
    end
    -- Looks and motion reach the helpers at once; Rate is never copied, so a Container
    -- writing it copies nothing.
    table.insert(
        pool.connections,
        emitter.Changed:Connect(function(property)
            if not IS_COPIED[property] then
                return
            end
            -- Follow Spin writes each burst's RotSpeed itself.
            if property == "RotSpeed" and emitter:GetAttribute("FollowSpin") == true then
                return
            end
            local value = emitter[property]
            for _, helper in ipairs(pool.helpers) do
                helper.emitter[property] = value
            end
        end)
    )
    table.insert(
        pool.connections,
        emitter.AncestryChanged:Connect(function()
            if pools[emitter] == pool and not emitter:IsDescendantOf(game) then
                releasePool(emitter, pool)
                stopWhenEmpty()
            end
        end)
    )
    pools[emitter] = pool
    if not heartbeat then
        heartbeat = RunService.Heartbeat:Connect(RollLock.step)
    end
    return pool
end

-- The emitter's pool: moved with it to another attachment, made again when its parent
-- changed kind or its holder went.
local function poolOf(emitter)
    local pool = pools[emitter]
    local parent = emitter.Parent
    if pool and pool.onPart == parent:IsA("BasePart") and (not pool.holder or pool.holder.part.Parent ~= nil) then
        if pool.holder and pool.parent ~= parent then
            moveTo(pool, parent)
        end
        pool.parent = parent
        return pool
    end
    if pool then
        releasePool(emitter, pool)
    end
    return newPool(emitter)
end

-- A helper for the pool, given back or new, with everything COPIED.
local function newHelper(pool)
    local emitter = pool.emitter
    local helper
    if pool.onPart then
        local source = emitter.Parent
        helper = takeKept(keptParts, "host")
        if helper then
            helper.host.Size = source.Size
            helper.host.CFrame = source.CFrame
        else
            local host = VisualHost.newCarrier("RollLock", source.Size, source.CFrame, VisualHost.getFolder())
            helper = { host = host }
        end
        helper.host.Shape = if source:IsA("Part") then source.Shape else Enum.PartType.Block
    else
        helper = takeKept(pool.holder.spare, "host")
        if not helper then
            local host = Instance.new("Attachment")
            host.Name = "RollLock"
            host.Parent = pool.holder.part
            helper = { host = host }
        end
    end
    if not helper.emitter then
        local helperEmitter = Instance.new("ParticleEmitter")
        helperEmitter.Enabled = false
        helperEmitter.Rate = 0
        helperEmitter.SpreadAngle = Vector2.zero
        helperEmitter.Parent = helper.host
        helper.emitter = helperEmitter
        helper.usedFrame = -1
        helper.lifeLeft = 0
    end
    helper.tilt = CFrame.identity
    copyInto(emitter, helper.emitter)
    table.insert(pool.helpers, helper)
    return helper
end

-- A helper free to aim: not aimed this frame, and without live LockedToPart particles.
-- Past the cap, taken in turn.
local function takeHelper(pool)
    local helpers = pool.helpers
    for index = #helpers, 1, -1 do
        -- Gone with the runtime folder.
        if helpers[index].host.Parent == nil then
            table.remove(helpers, index)
        end
    end
    local follows = pool.emitter.LockedToPart
    for _, helper in ipairs(helpers) do
        if helper.usedFrame ~= frameNumber and (not follows or helper.lifeLeft <= 0) then
            return helper, true
        end
    end
    if #helpers < MOST_HELPERS then
        return newHelper(pool), true
    end
    pool.turn = pool.turn % #helpers + 1
    return helpers[pool.turn], false
end

function RollLock.emit(emitter, count)
    if count <= 0 then
        return
    end
    if not RollLock.applies(emitter) or not emitter:IsDescendantOf(workspace) then
        emitter:Emit(count)
        return
    end
    local pool = poolOf(emitter)
    local frame = parentFrame(emitter)
    if pool.holder then
        pool.holder.part.CFrame = frame
    end
    local localDirection = Vector3.FromNormalId(emitter.EmissionDirection)
    local spread = emitter.SpreadAngle
    local spreads = spread.X ~= 0 or spread.Y ~= 0
    local directions = spreads and math.min(count, MOST_DIRECTIONS) or 1
    local rotation = emitter.Rotation
    local rotSpeed = emitter.RotSpeed
    local spin = 0
    local follows = emitter:GetAttribute("FollowSpin") == true
    if follows then
        spin = SPIN_SIGN * spinAbout(emitter, frame:VectorToWorldSpace(localDirection))
    end
    local lifetime = emitter.Lifetime.Max
    if spreads and not random then
        random = Random.new()
    end
    for index = 1, directions do
        local helper, aim = takeHelper(pool)
        if aim then
            helper.tilt = spreads and RollLock.tilt(localDirection, spread, random) or CFrame.identity
            if pool.onPart then
                helper.host.CFrame = frame * helper.tilt
                helper.host.Size = emitter.Parent.Size
            else
                helper.host.CFrame = helper.tilt
            end
            local turn = RollLock.correction(frame * helper.tilt, localDirection)
            helper.emitter.Rotation = NumberRange.new(rotation.Min + turn, rotation.Max + turn)
        end
        -- RotSpeed is read at birth: a burst's own, or the emitter's again once Follow
        -- Spin is off.
        if follows or helper.spun then
            helper.spun = follows
            helper.emitter.RotSpeed = NumberRange.new(rotSpeed.Min + spin, rotSpeed.Max + spin)
        end
        helper.usedFrame = frameNumber
        helper.lifeLeft = math.max(helper.lifeLeft, lifetime)
        local share = count // directions
        if index <= count % directions then
            share += 1
        end
        helper.emitter:Emit(share)
    end
    pool.idle = 0
end

function RollLock.pools()
    return pools, keptHolders, keptParts
end

return RollLock
