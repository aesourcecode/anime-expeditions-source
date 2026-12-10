local FlushScheduler = require(script.FlushScheduler)
local IgnoreSubKeysByLabel = require(script.IgnoreSubKeys)

local BatchedImportState = {}
BatchedImportState.__index = BatchedImportState

local TERMINAL = {}
local NO_PREFIX = {}
local EMPTY_PATH = {}

local DEFAULT_INTERVAL = 1 / 15
local DEFAULT_MAX_STATE_DEPTH = 1

-- Deterministic per-instance offset added to the flush interval so batchers created
-- together (enemies + units + game state...) don't tick in lockstep. The FlushScheduler
-- budget is the hard guarantee; this just decorrelates the ready times so batchers rarely
-- contend for the same frame at all.
local PHASE_OFFSET_STEP = 0.007
local PHASE_OFFSET_SLOTS = 5

local tableClear = table.clear
local taskDelay = task.delay
local typeOf = type
local mathMin = math.min
local osClock = os.clock

local batcherCount = 0

export type Config = {
    Interval: number?,
    MaxStateDepth: number?,

    RootData: any?,
    GetRootData: (() -> any)?,

    Set: ((any) -> ())?,
    SetPath: (({ any }, any) -> ())?,
    ImportNow: boolean?,

    -- Microprofiler label for this batcher's flush slices ("ImportBatcher.<Label>").
    Label: string?,

    -- Sub-keys of tracked replica data that must never reach the Fusion state (fields no
    -- UI dependent reads, e.g. per-tick movement values). Changes to these keys don't
    -- queue a flush, and TrackReplica mirrors a projection of the replica data with these
    -- keys stripped, so full reconciles stay stable for enemies whose UI-relevant fields
    -- didn't change. Only honored by TrackReplica (GetRootData-based batchers mirror live
    -- data and can't project it).
    IgnoreSubKeys: { [any]: boolean }?,

    -- TrackRootReplica only: fields consumed directly through ReplicaFusion. Excluded
    -- fields never queue a legacy import or appear in full imports.
    IgnoreRootKeys: { [any]: boolean }?
}

local function runCleanup(cleanup: any)
    if typeOf(cleanup) == "function" then
        cleanup()
    elseif typeOf(cleanup) == "table" then
        if typeOf(cleanup.Disconnect) == "function" then
            cleanup:Disconnect()
        elseif typeOf(cleanup.Destroy) == "function" then
            cleanup:Destroy()
        end
    end
end

local function getRootData(self)
    local getRootDataFn = self._getRootData
    if getRootDataFn then
        return getRootDataFn()
    end

    return self._rootData
end

local function applyFull(self, rootData: any?)
    rootData = rootData or getRootData(self)

    local set = self._set
    if set then
        set(rootData)
        return
    end

    local setPath = self._setPath
    if setPath then
        setPath(EMPTY_PATH, rootData)
    end
end

local function applyPath(self, path: { any }, rootData: any?)
    local setPath = self._setPath
    if setPath then
        setPath(path, rootData or getRootData(self))
        return
    end

    applyFull(self, rootData)
end

local function flushTree(self, node, path: { any }, depth: number, rootData: any)
    if node[TERMINAL] then
        self._setPath(path, rootData)
        return
    end

    for key, childNode in node do
        if key == TERMINAL then
            continue
        end

        local nextDepth = depth + 1
        path[nextDepth] = key

        flushTree(self, childNode, path, nextDepth, rootData)

        path[nextDepth] = nil
    end
end

-- Above this many structural changes (key adds/removals) in one drain, one full reconcile
-- (single map rebuild + single root notification) is much cheaper than per-key updates:
-- each per-key add/removal shallow-copies the whole state map and re-notifies every root
-- dependent (StableKeys, counts, boss scans), which made mass enemy deaths O(deaths x
-- enemies) inside one flush frame. Plain value updates never escalate — they only touch
-- the changed key's own state and are drained per-key within the frame budget.
local STRUCTURAL_FULL_THRESHOLD = 8

local function rebuildPublishedKeys(self, rootData: any)
    local publishedKeys = self._publishedKeys
    if publishedKeys == nil then
        return
    end

    tableClear(publishedKeys)

    if typeOf(rootData) == "table" then
        for key in rootData do
            publishedKeys[key] = true
        end
    end
end

local function applyFullFromDrain(self)
    local rootData = getRootData(self)

    local drainKeys = self._drainKeys
    if drainKeys ~= nil then
        tableClear(drainKeys)
    end

    applyFull(self, rootData)
    rebuildPublishedKeys(self, rootData)
end

-- Drains queued top-level keys via SetPath, checking the deadline between keys. Returns
-- true when the drain snapshot is empty.
local function drainKeysSlice(self, deadline: number): boolean
    local drainKeys = self._drainKeys
    local rootData = getRootData(self)
    local setPath = self._setPath
    local publishedKeys = self._publishedKeys
    local path = self._slicePath

    if setPath == nil then
        applyFullFromDrain(self)
        return true
    end

    local dataIsTable = typeOf(rootData) == "table"

    -- One structural pass per drain: many adds/removals escalate to a single full
    -- reconcile (see STRUCTURAL_FULL_THRESHOLD).
    if not self._drainChecked then
        self._drainChecked = true

        local structuralCount = 0

        for key in drainKeys do
            local exists = dataIsTable and rootData[key] ~= nil
            if exists ~= (publishedKeys[key] == true) then
                structuralCount += 1
                if structuralCount > STRUCTURAL_FULL_THRESHOLD then
                    applyFullFromDrain(self)
                    return true
                end
            end
        end
    end

    for key in drainKeys do
        path[1] = key
        setPath(path, rootData)
        drainKeys[key] = nil

        if dataIsTable and rootData[key] ~= nil then
            publishedKeys[key] = true
        else
            publishedKeys[key] = nil
        end

        if osClock() >= deadline and next(drainKeys) ~= nil then
            path[1] = nil
            return false
        end
    end

    path[1] = nil
    return true
end

-- Moves currently queued work into the drain snapshot, leaving the queue buffers free to
-- accumulate the next interval's changes while the snapshot is drained across frames.
-- Returns true if there is drain work.
local function claimDrain(self): boolean
    if self._draining then
        return true
    end

    if not self._pending then
        return false
    end

    self._pending = false
    self._draining = true
    self._drainChecked = false

    self._drainFull = self._full
    self._full = false

    self._drainTree = self._tree
    self._tree = {}

    local pendingKeys = self._pendingKeys
    if pendingKeys ~= nil then
        -- Swap buffers; _drainKeys is always empty between drains.
        self._pendingKeys = self._drainKeys
        self._drainKeys = pendingKeys
    end

    return true
end

-- Called by FlushScheduler (and Flush) to perform up to one frame's worth of flush work.
-- Returns false while drain work remains.
function BatchedImportState:_flushSlice(deadline: number): boolean
    if self._destroyed then
        return true
    end

    if not claimDrain(self) then
        return true
    end

    debug.profilebegin(self._label)

    local done

    if self._drainFull then
        self._drainFull = false
        self._drainTree = nil
        applyFullFromDrain(self)
        done = true
    elseif self._drainKeys ~= nil then
        done = drainKeysSlice(self, deadline)
    else
        -- Tree mode (MaxStateDepth > 1). Low-churn consumers only; applied atomically
        -- within the slice.
        local rootData = getRootData(self)

        if self._setPath then
            local path = self._pathBuffer
            tableClear(path)
            flushTree(self, self._drainTree, path, 0, rootData)
        else
            applyFull(self, rootData)
        end

        self._drainTree = nil
        done = true
    end

    if done then
        self._draining = false

        -- If our interval timer fired and re-enqueued us while this drain was in flight,
        -- the newly queued work has no other trigger left — keep draining instead of
        -- reporting done. (A still-pending timer will enqueue us again on its own.)
        if self._pending and not self._scheduled then
            done = false
        end
    end

    debug.profileend()

    return done
end

local function scheduleFlush(self)
    if self._scheduled or self._destroyed then
        return
    end

    self._scheduled = true
    self._flushGeneration += 1

    local generation = self._flushGeneration

    taskDelay(self._interval + self._phaseOffset, function()
        if self._destroyed or self._flushGeneration ~= generation then
            return
        end

        self._scheduled = false
        FlushScheduler.Enqueue(self)
    end)
end

local function markPending(self)
    if self._destroyed then
        return
    end

    self._pending = true
    scheduleFlush(self)
end

local function queueChild(node, key)
    local childNode = node[key]

    if childNode == nil then
        childNode = {}
        node[key] = childNode
    end

    return childNode
end

local function queueFlatKey(self, key: any)
    local pendingKeys = self._pendingKeys

    if pendingKeys[key] then
        return
    end

    -- Still awaiting flush in the in-flight drain snapshot: that flush reads live root
    -- data when it runs, so queueing a duplicate only doubles work.
    local drainKeys = self._drainKeys
    if self._draining and drainKeys[key] then
        return
    end

    pendingKeys[key] = true
    markPending(self)
end

local function queueSegmentsFlat(self, prefixKey: any, path: { any }?, stripCount: number)
    local key: any

    if prefixKey ~= NO_PREFIX then
        key = prefixKey
    else
        local currentPath = path
        key = if currentPath then currentPath[stripCount + 1] else nil

        if key == nil then
            self:QueueFull()
            return
        end
    end

    queueFlatKey(self, key)
end

local function queueSegmentsTree(self, prefixKey: any, path: { any }?, stripCount: number, targetDepth: number)
    local node = self._tree

    if node[TERMINAL] then
        return
    end

    local queuedDepth = 0

    if prefixKey ~= NO_PREFIX then
        node = queueChild(node, prefixKey)
        queuedDepth = 1

        if node[TERMINAL] then
            return
        end
    end

    if path then
        local pathLength = #path

        for index = stripCount + 1, pathLength do
            if queuedDepth >= targetDepth then
                break
            end

            node = queueChild(node, path[index])
            queuedDepth += 1

            if node[TERMINAL] then
                return
            end
        end
    end

    tableClear(node)
    node[TERMINAL] = true

    markPending(self)
end

local function queueSegments(self, prefixKey: any, path: { any }?, stripPathCount: number?)
    if self._destroyed or self._full then
        return
    end

    local maxStateDepth = self._maxStateDepth

    if maxStateDepth <= 0 then
        self:QueueFull()
        return
    end

    local stripCount = stripPathCount or 0
    local pathLength = if path then #path else 0

    if stripCount > pathLength then
        stripCount = pathLength
    end

    local hasPrefixKey = prefixKey ~= NO_PREFIX
    local availableDepth = pathLength - stripCount

    if hasPrefixKey then
        availableDepth += 1
    end

    if availableDepth <= 0 then
        self:QueueFull()
        return
    end

    if maxStateDepth == 1 then
        queueSegmentsFlat(self, prefixKey, path, stripCount)
        return
    end

    queueSegmentsTree(self, prefixKey, path, stripCount, mathMin(availableDepth, maxStateDepth))
end

function BatchedImportState.new(config: Config)
    local rootData = config.RootData

    if rootData == nil and config.GetRootData == nil then
        rootData = {}
    end

    local maxStateDepth = config.MaxStateDepth or DEFAULT_MAX_STATE_DEPTH

    local self = setmetatable({}, BatchedImportState)

    batcherCount += 1

    self._interval = config.Interval or DEFAULT_INTERVAL
    self._phaseOffset = (batcherCount % PHASE_OFFSET_SLOTS) * PHASE_OFFSET_STEP
    self._maxStateDepth = maxStateDepth

    self._label = `ImportBatcher.{config.Label or "Unnamed"}`
    self._ignoreSubKeys = config.IgnoreSubKeys or IgnoreSubKeysByLabel[config.Label]

    self._rootData = rootData
    self._getRootData = config.GetRootData

    self._set = config.Set
    self._setPath = config.SetPath

    self._tree = {}
    self._pathBuffer = {}
    self._singlePath = {}
    self._slicePath = {}
    self._full = false
    self._pending = false
    self._scheduled = false
    self._destroyed = false
    self._flushGeneration = 0

    self._draining = false
    self._drainFull = false
    self._drainChecked = false
    self._drainTree = nil

    self._tokens = {}

    if maxStateDepth == 1 then
        self._pendingKeys = {}
        self._drainKeys = {}
        self._publishedKeys = {}
    end

    if config.ImportNow ~= false then
        self:ImportNow()
    end

    return self
end

function BatchedImportState:GetRootData()
    return getRootData(self)
end

function BatchedImportState:ImportNow()
    if self._destroyed then
        return
    end

    self._flushGeneration += 1
    self._tree = {}
    self._full = false
    self._pending = false
    self._scheduled = false

    self._draining = false
    self._drainFull = false
    self._drainChecked = false
    self._drainTree = nil

    local pendingKeys = self._pendingKeys
    if pendingKeys then
        tableClear(pendingKeys)
    end

    local drainKeys = self._drainKeys
    if drainKeys then
        tableClear(drainKeys)
    end

    local rootData = getRootData(self)
    applyFull(self, rootData)
    rebuildPublishedKeys(self, rootData)
end

function BatchedImportState:QueueFull()
    if self._destroyed or self._full then
        return
    end

    self._tree = {}

    local pendingKeys = self._pendingKeys
    if pendingKeys then
        tableClear(pendingKeys)
    end

    self._full = true

    markPending(self)
end

function BatchedImportState:QueuePath(path: { any })
    queueSegments(self, NO_PREFIX, path, 0)
end

function BatchedImportState:QueueReplicaPath(path: { any }, stripPathCount: number?)
    queueSegments(self, NO_PREFIX, path, stripPathCount or 0)
end

function BatchedImportState:QueueKey(key: any)
    queueSegments(self, key, nil, 0)
end

function BatchedImportState:QueueKeyPath(key: any, path: { any }?)
    queueSegments(self, key, path, 0)
end

function BatchedImportState:SetKey(key: any, value: any)
    if self._destroyed then
        return
    end

    self._rootData[key] = value
    self:QueueKey(key)
end

function BatchedImportState:RemoveKey(key: any)
    if self._destroyed then
        return
    end

    if self._rootData[key] == nil then
        return
    end

    self._rootData[key] = nil
    self._tokens[key] = nil

    self:QueueKey(key)
end

function BatchedImportState:TrackReplica(key: any, replica: any, instantInitialUpdate: boolean?)
    if self._destroyed then
        return function() end
    end

    local token = {}
    local ignoreSubKeys = self._ignoreSubKeys
    local projection = nil

    self._tokens[key] = token

    if ignoreSubKeys ~= nil then
        -- Mirror a projection of the replica data with the ignored keys stripped, instead
        -- of a live reference. If ignored keys were merely filtered from queueing but
        -- still present in the mirrored data, every full reconcile would see them as
        -- changes and republish enemies whose UI-relevant fields never changed.
        projection = {}

        for subKey, value in replica.Data do
            if not ignoreSubKeys[subKey] then
                projection[subKey] = value
            end
        end

        self._rootData[key] = projection
    else
        self._rootData[key] = replica.Data
    end

    if instantInitialUpdate then
        local path = self._singlePath
        path[1] = key
        applyPath(self, path)
        path[1] = nil

        local publishedKeys = self._publishedKeys
        if publishedKeys ~= nil then
            publishedKeys[key] = true
        end
    else
        self:QueueKey(key)
    end

    local connection = replica:OnChange(function(_action, path: { any }, _param1, _param2: any?)
        if self._destroyed or self._tokens[key] ~= token then
            return
        end

        if ignoreSubKeys ~= nil then
            local subKey = path[1]

            if subKey == nil then
                -- Change targets the whole data table (e.g. root SetValues): rebuild the
                -- projection.
                tableClear(projection)

                for dataKey, value in replica.Data do
                    if not ignoreSubKeys[dataKey] then
                        projection[dataKey] = value
                    end
                end
            elseif ignoreSubKeys[subKey] then
                return
            else
                projection[subKey] = replica.Data[subKey]
            end
        end

        self:QueueKeyPath(key, path)
    end)

    local cleaned = false

    local function cleanup()
        if cleaned then
            return
        end

        cleaned = true
        runCleanup(connection)

        if self._tokens[key] ~= token then
            return
        end

        self._tokens[key] = nil
        self._rootData[key] = nil

        self:QueueKey(key)
    end

    if replica.Maid then
        replica.Maid:Add(cleanup)
    end

    return cleanup
end

-- Synchronously drains everything that is queued or mid-drain. The scheduled path goes
-- through FlushScheduler:_flushSlice with a frame deadline instead; this remains for
-- ImportNow-style forced flushes and Destroy(flush).
function BatchedImportState:Flush()
    if self._destroyed then
        return
    end

    while self:_flushSlice(math.huge) ~= true do
    end
end

function BatchedImportState:Destroy(flush: boolean?)
    if self._destroyed then
        return
    end

    if flush then
        self:Flush()
    end

    self._flushGeneration += 1
    self._destroyed = true
    self._tree = {}
    self._tokens = {}
    self._rootData = {}
    self._full = false
    self._pending = false
    self._scheduled = false

    self._draining = false
    self._drainFull = false
    self._drainTree = nil

    local pendingKeys = self._pendingKeys
    if pendingKeys then
        tableClear(pendingKeys)
    end

    local drainKeys = self._drainKeys
    if drainKeys then
        tableClear(drainKeys)
    end

    local publishedKeys = self._publishedKeys
    if publishedKeys then
        tableClear(publishedKeys)
    end
end

function BatchedImportState.TrackRootReplica(replica: any, config: Config)
    local ignoredKeys = config.IgnoreRootKeys
    local projection = if ignoredKeys then {} else nil

    local function projectRoot()
        tableClear(projection)
        for key, value in replica.Data do
            if not ignoredKeys[key] then
                projection[key] = value
            end
        end
    end
    if projection then
        projectRoot()
    end

    local batcher = BatchedImportState.new({
        Interval = config.Interval,
        MaxStateDepth = config.MaxStateDepth,
        Label = config.Label,

        GetRootData = function()
            return projection or replica.Data
        end,

        Set = config.Set,
        SetPath = config.SetPath,
        ImportNow = config.ImportNow
    })

    local connection = replica:OnChange(function(action, path: { any }, values, _previous: any?)
        if projection then
            local key = path[1]
            if key ~= nil then
                if ignoredKeys[key] then
                    return
                end
                projection[key] = replica.Data[key]
            elseif action == "SetValues" then
                local hasChanges = false
                for changedKey in values do
                    if not ignoredKeys[changedKey] then
                        projection[changedKey] = replica.Data[changedKey]
                        hasChanges = true
                    end
                end
                if not hasChanges then
                    return
                end
            else
                projectRoot()
            end
        end
        batcher:QueueReplicaPath(path)
    end)

    local cleaned = false

    local function cleanup()
        if cleaned then
            return
        end

        cleaned = true
        runCleanup(connection)
        batcher:Destroy()

        if config.Set then
            config.Set(nil)
        elseif config.SetPath then
            config.SetPath(EMPTY_PATH, nil)
        end
    end

    if replica.Maid then
        replica.Maid:Add(cleanup)
    end

    return batcher, cleanup
end

return BatchedImportState
