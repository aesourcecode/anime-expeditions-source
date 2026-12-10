--!nonstrict
-- ReplicaStore: lifecycle/lookup companion for ReplicaFusion. Put this beside
-- ReplicaFusion. See ReplicaFusion-API.md, ReplicaStore section. Controllers register
-- Replicas; components own managed views and their outputs. Uses public ReplicaFusion
-- methods only. Does not request data or mutate Replicas.

local ReplicaFusion = require(script.Parent.ReplicaFusion)

local ReplicaStore = {}
local Store = {}
Store.__index = Store
local Collection = {}
Collection.__index = Collection
local Singleton = {}
Singleton.__index = Singleton
local ManagedView = {}
ManagedView.__index = ManagedView

local EMPTY = table.freeze({})
local SINGLE_KEY = "current"

local function isState(value)
    return type(value) == "table" and value.type == "State"
end

local function checkKey(key, optional)
    if optional and key == nil then
        return
    end
    local kind = typeof(key)
    assert(
        kind == "string" or kind == "Instance" or (kind == "number" and key == key),
        "Replica keys must be strings, non-NaN numbers, or Instances"
    )
end

local function pathCopy(path: (string | { string | number })?)
    if path == nil or path == "" then
        return {}
    end
    if type(path) == "string" then
        local parts = string.split(path, ".")
        for _, part in ipairs(parts) do
            assert(part ~= "", "Empty path segment")
        end
        return parts
    end
    assert(type(path) == "table", "Expected a string or dense path array")
    local count = 0
    for index, key in pairs(path) do
        assert(type(index) == "number" and index >= 1 and index % 1 == 0, "Invalid path index")
        assert(type(key) == "string" or (type(key) == "number" and key == key), "Invalid path key")
        count += 1
    end
    for i = 1, count do
        assert(path[i] ~= nil, "Paths cannot contain holes")
    end
    return table.clone(path)
end

local function safe(callback)
    local ok, message = pcall(callback)
    if not ok then
        warn("ReplicaStore: " .. tostring(message))
    end
end

local function disposePool(pool)
    if not pool.alive then
        return
    end
    pool.alive = false
    local store, replica = pool.store, pool.replica
    if store._pools[replica] == pool then
        store._pools[replica] = nil
    end
    if pool.token then
        pool.token:Destroy()
        pool.token = nil
    end
    if pool.source then
        pool.source:Destroy()
        pool.source = nil
    end
    table.clear(pool.sourceScope)
    table.clear(pool.bindings)
    pool.replica = nil
end

local function releaseBinding(entry)
    if not entry.alive then
        return
    end
    entry.alive = false
    local pool = entry.pool
    pool.bindings[entry] = nil
    if next(pool.bindings) == nil then
        disposePool(pool)
    end
end

function Store:_pool(replica)
    local existing = self._pools[replica]
    if existing then
        return existing
    end
    local pool = {
        alive = true,
        store = self,
        replica = replica,
        bindings = {},
        sourceScope = {},
        source = nil
    }
    self._pools[replica] = pool
    pool.token = replica.Maid:Add(function()
        if not pool.alive then
            return
        end
        local entries = {}
        for entry in pairs(pool.bindings) do
            table.insert(entries, entry)
        end
        for _, entry in ipairs(entries) do
            entry.collection:_remove(entry)
        end
        disposePool(pool)
    end)
    return pool
end

function Collection:_emit(key)
    local group = self._listeners[key]
    if group == nil then
        return
    end
    local listeners = {}
    for listener in pairs(group) do
        table.insert(listeners, listener)
    end
    -- Callbacks resolve the current binding themselves; they do not capture an obsolete
    -- source from the change that originally started notification.
    for _, listener in ipairs(listeners) do
        if listener.alive then
            safe(listener.callback)
        end
    end
end

function Collection:_listen(key, callback)
    local group = self._listeners[key]
    if group == nil then
        group = {}
        self._listeners[key] = group
    end
    local listener = { alive = true, callback = callback }
    group[listener] = true
    return function()
        if not listener.alive then
            return
        end
        listener.alive = false
        group[listener] = nil
        if next(group) == nil and self._listeners[key] == group then
            self._listeners[key] = nil
        end
    end
end

function Collection:_snapshot()
    if not self._keysDirty then
        return self._keySnapshot
    end
    self._keysDirty = false
    local previous = self._keySnapshot
    local unchanged = true
    for key in pairs(self._entries) do
        if previous[key] == nil then
            unchanged = false
            break
        end
    end
    if unchanged then
        for key in pairs(previous) do
            if self._entries[key] == nil then
                unchanged = false
                break
            end
        end
    end
    if unchanged then
        return previous
    end
    local result = {}
    for key in pairs(self._entries) do
        result[key] = key
    end
    self._keySnapshot = if next(result) == nil then EMPTY else table.freeze(result)
    return self._keySnapshot
end

function Collection:_flushKeys()
    self._keysPending = false
    if next(self._keyOutputs) == nil then
        return
    end
    self._keyFlushEpoch += 1
    local epoch = self._keyFlushEpoch
    local snapshot = self:_snapshot()
    local outputs = {}
    for output in pairs(self._keyOutputs) do
        table.insert(outputs, output)
    end
    for _, output in ipairs(outputs) do
        -- An observer may synchronously destroy the store and publish a newer snapshot.
        -- Do not overwrite that nested publication on other outputs.
        if self._keyFlushEpoch ~= epoch then
            break
        end
        if output.alive and output.last ~= snapshot then
            output.last = snapshot
            output.state:set(snapshot)
        end
    end
end

function Collection:_membershipChanged()
    self._keysDirty = true
    if self._keysPending or next(self._keyOutputs) == nil then
        return
    end
    self._keysPending = true
    task.defer(function()
        if self._store._alive then
            self:_flushKeys()
        end
    end)
end

function Collection:_remove(entry)
    if self._entries[entry.key] ~= entry then
        return false
    end
    self._entries[entry.key] = nil
    self:_membershipChanged()
    self:_emit(entry.key)
    releaseBinding(entry)
    return true
end

function Collection:Set(key, replica)
    assert(self._store._alive, "ReplicaStore has been destroyed")
    checkKey(key, false)
    assert(replica ~= nil and replica:IsActive(), "Register an active Replica")
    local previous = self._entries[key]
    if previous and previous.pool.replica == replica then
        return previous.remove
    end

    local pool = self._store:_pool(replica)
    local entry = { alive = true, pool = pool, collection = self, key = key }
    entry.remove = function()
        return self:_remove(entry)
    end
    pool.bindings[entry] = true
    self._entries[key] = entry
    if previous == nil then
        self:_membershipChanged()
    end
    -- Move followers before releasing the old source. Replacement does not deliberately
    -- publish an intermediate nil between two available Replicas.
    self:_emit(key)
    if previous then
        releaseBinding(previous)
    end
    return entry.remove
end

function Collection:Remove(key, expectedReplica)
    checkKey(key, false)
    local entry = self._entries[key]
    if entry == nil then
        return false
    end
    if expectedReplica ~= nil and entry.pool.replica ~= expectedReplica then
        return false
    end
    return self:_remove(entry)
end

function Collection:GetReplica(key)
    checkKey(key, true)
    if not self._store._alive or key == nil then
        return nil
    end
    local entry = self._entries[key]
    local replica = entry and entry.pool.replica
    return if replica and replica:IsActive() then replica else nil
end

function Collection:GetSource(key)
    local replica = self:GetReplica(key)
    if replica == nil then
        return nil
    end
    local pool = self._entries[key].pool
    if pool.source == nil then
        pool.source = ReplicaFusion.source(pool.sourceScope, replica)
    end
    return pool.source
end

function Collection:Keys(scope)
    assert(self._store._alive, "ReplicaStore has been destroyed")
    local existing = self._keysByScope[scope]
    if existing then
        return existing.state
    end
    local initial = self:_snapshot()
    local output = { alive = true, last = initial, state = scope:Value(initial) }
    self._keyOutputs[output] = true
    self._keysByScope[scope] = output
    table.insert(scope, function()
        output.alive = false
        self._keyOutputs[output] = nil
        if self._keysByScope[scope] == output then
            self._keysByScope[scope] = nil
        end
        if next(self._keyOutputs) == nil then
            -- Do not retain removed model keys in an unused cached snapshot.
            self._keySnapshot = EMPTY
            self._keysDirty = true
        end
    end)
    return output.state
end

function ManagedView:Value(path)
    return self._view:Value(path)
end

function ManagedView:Map(path, project, equals)
    return self._view:Map(path, project, equals)
end

function ManagedView:Select(paths, project, equals)
    return self._view:Select(paths, project, equals)
end

function ManagedView:Keys(path)
    return self._view:Keys(path)
end

function ManagedView:Exists(path)
    return self._view:Exists(path)
end

function ManagedView:Destroy()
    if not self._alive then
        return
    end
    self._alive = false
    self._stop()
    self._view:Destroy()
end

local function managedView(collection, scope, keySource, parentPath, recordKeySource, hasRecordKey)
    assert(collection._store._alive, "ReplicaStore has been destroyed")
    local parent = pathCopy(parentPath)
    local reactiveKey = isState(keySource)
    local reactiveRecord = hasRecordKey and isState(recordKeySource)
    if reactiveKey or reactiveRecord then
        assert(
            type(scope.peek) == "function"
                and type(scope.Observer) == "function"
                and type(scope.deriveScope) == "function"
                and type(scope.doCleanup) == "function",
            "Reactive lookup requires a scope created with Fusion.scoped(Fusion)"
        )
    end
    local rawView = ReplicaFusion.view(scope)
    local self = setmetatable({ _alive = true, _view = rawView }, ManagedView)
    local watchedKey, disconnect, followScope
    self._stop = function()
        if disconnect then
            disconnect()
            disconnect = nil
        end
        if followScope then
            local old = followScope
            followScope = nil
            scope.doCleanup(old)
        end
    end
    table.insert(scope, function()
        self:Destroy()
    end)

    local function refresh()
        if not self._alive then
            return
        end
        local key = if reactiveKey then scope.peek(keySource) else keySource
        checkKey(key, true)
        local path = parent
        local bound = key ~= nil
        if hasRecordKey then
            local recordKey = if reactiveRecord then scope.peek(recordKeySource) else recordKeySource
            if recordKey == nil then
                bound = false
            else
                assert(
                    type(recordKey) == "string" or (type(recordKey) == "number" and recordKey == recordKey),
                    "Nested record keys must be strings, non-NaN numbers, or nil"
                )
                path = table.clone(parent)
                table.insert(path, recordKey)
            end
        end
        if watchedKey ~= key then
            if disconnect then
                disconnect()
                disconnect = nil
            end
            watchedKey = key
            if key ~= nil then
                disconnect = collection:_listen(key, refresh)
            end
        end
        local source = if bound then collection:GetSource(key) else nil
        rawView:Bind(source, path)
    end

    local ok, message = pcall(function()
        refresh()
        if reactiveKey or reactiveRecord then
            followScope = scope:deriveScope()
            if reactiveKey then
                followScope:Observer(keySource):onChange(refresh)
            end
            if reactiveRecord and (not reactiveKey or recordKeySource ~= keySource) then
                followScope:Observer(recordKeySource):onChange(refresh)
            end
        end
    end)
    if not ok then
        self:Destroy()
        error(message, 2)
    end
    return self
end

function Collection:View(scope, keyOrState, basePath)
    return managedView(self, scope, keyOrState, basePath, nil, false)
end

function Collection:At(scope, keyOrState, parentPath, recordKeyOrState)
    return managedView(self, scope, keyOrState, parentPath, recordKeyOrState, true)
end

function Singleton:Set(replica)
    return self._collection:Set(SINGLE_KEY, replica)
end

function Singleton:Clear(expectedReplica)
    return self._collection:Remove(SINGLE_KEY, expectedReplica)
end

function Singleton:GetReplica()
    return self._collection:GetReplica(SINGLE_KEY)
end

function Singleton:GetSource()
    return self._collection:GetSource(SINGLE_KEY)
end

function Singleton:View(scope, basePath)
    return self._collection:View(scope, SINGLE_KEY, basePath)
end

function Singleton:At(scope, parentPath, keyOrState)
    return self._collection:At(scope, SINGLE_KEY, parentPath, keyOrState)
end

local function endpoint(store, name, kind)
    assert(store._alive, "ReplicaStore has been destroyed")
    assert(type(name) == "string" and name ~= "", "Endpoint name must be a nonempty string")
    local existing = store._endpoints[name]
    if existing then
        assert(existing.kind == kind, "Endpoint already declared with another kind: " .. name)
        return existing.value
    end
    local collection = setmetatable({
        _store = store,
        _entries = {},
        _listeners = {},
        _keyOutputs = {},
        _keysByScope = {},
        _keySnapshot = EMPTY,
        _keysDirty = false,
        _keysPending = false,
        _keyFlushEpoch = 0
    }, Collection)
    local value = if kind == "singleton" then setmetatable({ _collection = collection }, Singleton) else collection
    store._endpoints[name] = { kind = kind, value = value, collection = collection }
    return value
end

function Store:Singleton(name)
    return endpoint(self, name, "singleton")
end

function Store:Collection(name)
    return endpoint(self, name, "collection")
end

function Store:Destroy()
    if not self._alive then
        return
    end
    self._alive = false
    for _, item in pairs(self._endpoints) do
        local collection = item.collection
        local entries = {}
        for _, entry in pairs(collection._entries) do
            table.insert(entries, entry)
        end
        for _, entry in ipairs(entries) do
            collection:_remove(entry)
        end
        collection:_flushKeys()
    end
    table.clear(self._pools)
end

function ReplicaStore.new(ownerScope)
    assert(type(ownerScope) == "table", "Pass a cleanup array or Fusion owner scope")
    local store = setmetatable({ _alive = true, _pools = {}, _endpoints = {} }, Store)
    table.insert(ownerScope, function()
        store:Destroy()
    end)
    return store
end

return table.freeze(ReplicaStore)
