--!nonstrict
-- ReplicaFusion: client-side Replica -> Fusion 0.3 projection layer. Maintained API
-- reference: ReplicaFusion-API.md. When public API or behavior changes, update that
-- document's reference, examples, and changelog together. Built from the public Replica
-- OnChange/Maid/IsActive and Fusion Value APIs. Replica source inspected:
-- MadStudioRoblox/Replica commit 9cae236aee84.
--
-- local source = ReplicaFusion.source(ownerScope, replica) local player =
-- source:View(uiScope) local unit = source:At(uiScope, "Units", selectedUnitId) --
-- constant or Fusion state unit:Value("Level") -> read-only Fusion Value of a scalar (or
-- nil). unit:Map("Level", function(level) return tostring(level or 0) end)
-- unit:Select({"Stats.Damage", "Stats.SPA"}, function(damage, spa) ... end, equals?)
-- unit:Keys("Traits") -> read-only Value of frozen {[key] = key} membership.
-- unit:Exists() -> read-only Value<boolean> for the bound record's existence.
-- unit:Bind(otherSourceOrNil, otherBasePath) retargets the existing outputs. Original
-- ReplicaFusion.view(scope, source, basePath) and array paths still work. Strings split
-- at dots; segments stay strings. Use arrays for numeric indices or literal dotted keys:
-- {"Slots", 1}, {"Stats.Damage"}. "" means the root. Source:At(scope, parentPath, key)
-- treats key as ONE literal key. A nil key unbinds the view; changing a reactive key
-- preserves its states and instances. Reactive At requires Observer, peek, deriveScope,
-- and doCleanup in the scope constructor table, as supplied by Fusion.scoped(Fusion). It
-- owns one Observer, no extra Values or Computeds. Static keys allocate no Observer.
-- Calling Bind manually disables At's automatic following. Cleanup stops it too.
--
-- CONTRACT:
-- * Create one source per live Replica; share it across UI views.
-- * Source caches and routing nodes are plain tables, NOT Fusion states.
-- * Only requested view outputs allocate Fusion Values. Select inputs do not.
-- * Value/Keys/Exists deduplicate within a view. Share their returned states across child
--   components whose lifetimes fit inside that view's scope.
-- * Construct views/outputs once in component setup, outside reactive processors that
--   rerun for ordinary field or selection changes.
-- * Projectors/comparators must be pure, non-yielding, and tolerate nil inputs. Select
--   inputs are scalars. Outputs must be scalars or independently owned, deeply immutable
--   snapshots; table outputs must be frozen. Supply an equality function for snapshots if
--   equivalent new tables should suppress updates.
-- * Never write :set() on returned states, or mutate/freeze Replica.Data.
-- * WriteLib functions must use Replica setters, which emit OnChange events.
-- * Data notifications are coalesced with task.defer, NOT once per frame. UI outputs show
--   the latest state, not every intermediate transition.
-- * All affected source inputs are refreshed before selectors publish. Separate Fusion
--   outputs are still NOT an atomic transaction. Use one snapshot output when multiple
--   fields must be consumed as one coherent value.
-- * Clean up UI scopes when no longer needed. Visible=false retains subscriptions.
-- * A destroyed source disconnects and resets surviving view outputs to nil, empty
--   membership, or false. Views can subsequently bind a new source.
-- * Missing records are allowed. A scalar path changing into a table is a schema error;
--   it is reported and its previous UI value is retained until corrected.

export type Key = string | number
export type Path = { Key }
export type PathLike = string | Path
type Kind = "value" | "keys" | "exists"

local ReplicaFusion = {}
local Source = {}
Source.__index = Source
local View = {}
View.__index = View

local EMPTY_KEYS = table.freeze({})

local function same(a, b)
    return a == b or (type(a) == "number" and type(b) == "number" and a ~= a and b ~= b)
end

local function pathCopy(path: PathLike?): Path
    if path == nil then
        return {}
    end
    if type(path) == "string" then
        if path == "" then
            return {}
        end
        local parts = string.split(path, ".")
        for _, part in ipairs(parts) do
            assert(part ~= "", "String paths cannot contain empty segments")
        end
        return parts
    end
    assert(type(path) == "table", "Expected a dense path array")
    local count = 0
    for index, key in pairs(path) do
        assert(type(index) == "number" and index >= 1 and index % 1 == 0, "Path indices must be positive integers")
        assert(
            type(key) == "string" or (type(key) == "number" and key == key),
            "Path keys must be strings or non-NaN numbers"
        )
        count += 1
    end
    for i = 1, count do
        assert(path[i] ~= nil, "Paths cannot contain holes")
    end
    return table.clone(path)
end

local function pathsEqual(a, b)
    if #a ~= #b then
        return false
    end
    for i, key in ipairs(a) do
        if key ~= b[i] then
            return false
        end
    end
    return true
end

local function combine(base, relative)
    local path = table.clone(base)
    for _, key in ipairs(relative) do
        table.insert(path, key)
    end
    return path
end

local function read(data, path)
    local value = data
    for _, key in ipairs(path) do
        if type(value) ~= "table" then
            return nil
        end
        value = value[key]
    end
    return value
end

local function membership(data, previous)
    assert(data == nil or type(data) == "table", "Keys expects a collection or nil")
    if data == nil or next(data) == nil then
        return EMPTY_KEYS
    end
    if previous then
        local unchanged = true
        for key in pairs(data) do
            if previous[key] == nil then
                unchanged = false
                break
            end
        end
        if unchanged then
            for key in pairs(previous) do
                if data[key] == nil then
                    unchanged = false
                    break
                end
            end
        end
        if unchanged then
            return previous
        end
    end
    local result = {}
    for key in pairs(data) do
        result[key] = key
    end
    return table.freeze(result)
end

local function convert(value, kind: Kind, previous)
    if kind == "keys" then
        return membership(value, previous)
    end
    if kind == "exists" then
        return value ~= nil
    end
    assert(type(value) ~= "table", "Value/Select paths must identify scalar leaves")
    return value
end

local function output(value)
    assert(
        type(value) ~= "table" or table.isfrozen(value),
        "Selector table outputs must be independent immutable snapshots"
    )
    return value
end

local function evaluate(field, inputs)
    if field.project then
        return output(field.project(table.unpack(inputs, 1, #field.dependencies)))
    end
    return inputs[1]
end

local function publish(field, value)
    if not field.alive then
        return
    end
    local equal = field.equals or same
    if not equal(field.last, value) then
        field.last = value
        field.state:set(value)
    end
end

local function refreshAttachment(attachment)
    local field = attachment.field
    local inputs = field.inputs
    for i, slot in ipairs(attachment.slots) do
        inputs[i] = slot.current
    end
    local value = evaluate(field, inputs)
    if attachment.alive and field.attachment == attachment then
        publish(field, value)
    end
end

local function clearOutput(field)
    local inputs = field.inputs
    for i, dependency in ipairs(field.dependencies) do
        inputs[i] = convert(nil, dependency.kind)
    end
    publish(field, evaluate(field, inputs))
end

local function node(parent, key)
    return { parent = parent, key = key, children = {}, slots = {} }
end

function Source:_node(path, create)
    local cursor = self._root
    for _, key in ipairs(path) do
        local child = cursor.children[key]
        if child == nil then
            if not create then
                return nil
            end
            child = node(cursor, key)
            cursor.children[key] = child
        end
        cursor = child
    end
    return cursor
end

-- Sources marked in the same resumption share one deferred flush instead of one
-- task.defer each. Each entry keeps the epoch it was scheduled under.
local pendingSources = {}
local flushPending = false

local function flushPendingSources()
    flushPending = false
    local sources = pendingSources
    pendingSources = {}
    for source, epoch in pairs(sources) do
        if source._alive and source._epoch == epoch then
            local ok, message = pcall(source._flush, source)
            if not ok then
                warn("ReplicaFusion flush: " .. tostring(message))
            end
        end
    end
end

function Source:_mark(slot)
    if slot == nil or next(slot.watchers) == nil then
        return
    end
    self._dirty[slot] = true
    if self._scheduled then
        return
    end
    self._scheduled = true
    pendingSources[self] = self._epoch
    if not flushPending then
        flushPending = true
        task.defer(flushPendingSources)
    end
end

function Source:_subtree(cursor)
    if cursor == nil then
        return
    end
    for _, slot in pairs(cursor.slots) do
        self:_mark(slot)
    end
    for _, child in pairs(cursor.children) do
        self:_subtree(child)
    end
end

function Source:_change(action, path, first, second)
    if not self._alive then
        return
    end
    local cursor = self:_node(path, false)
    if action == "Set" then
        if (first == nil) ~= (second == nil) then
            local parent = self._root
            for i = 1, #path - 1 do
                parent = parent.children[path[i]]
                if parent == nil then
                    break
                end
            end
            if #path > 0 and parent then
                self:_mark(parent.slots.keys)
            end
        end
        -- Replacing an ancestor invalidates only subscribed descendants.
        self:_subtree(cursor)
    elseif action == "SetValues" then
        if cursor == nil then
            return
        end
        local keys = cursor.slots.keys
        for key in pairs(first) do
            -- SetValues cannot represent nil deletions.
            if keys and keys.current[key] == nil then
                self:_mark(keys)
            end
            self:_subtree(cursor.children[key])
        end
    elseif action == "TableInsert" or action == "TableRemove" then
        if cursor == nil then
            return
        end
        self:_mark(cursor.slots.keys)
        for key, child in pairs(cursor.children) do
            if type(key) == "number" and key >= second then
                self:_subtree(child)
            end
        end
    else
        error("Unrecognized Replica action: " .. tostring(action))
    end
end

function Source:_flush()
    self._scheduled = false
    if not self._replica:IsActive() then
        self:Destroy()
        return
    end
    local dirty = self._dirty
    self._dirty = {}
    local changed = {}

    -- Phase one has no Fusion writes: refresh the source cache first.
    for slot in pairs(dirty) do
        if next(slot.watchers) == nil then
            continue
        end
        local ok, value = pcall(convert, read(self._replica.Data, slot.path), slot.kind, slot.current)
        if not ok then
            warn("ReplicaFusion source: " .. tostring(value))
        elseif not same(slot.current, value) then
            slot.current = value
            for attachment in pairs(slot.watchers) do
                changed[attachment] = true
            end
        end
    end

    -- Phase two evaluates each affected output once, even for multi-path inputs.
    for attachment in pairs(changed) do
        if not self._alive then
            break
        end
        local field = attachment.field
        if not attachment.alive or not field.alive or field.attachment ~= attachment then
            continue
        end
        local ok, message = pcall(refreshAttachment, attachment)
        if not ok then
            warn("ReplicaFusion selector: " .. tostring(message))
        end
    end
end

function Source:_attach(field, paths, initialInputs)
    local attachment = { source = self, field = field, slots = {}, alive = true }
    for i, dependency in ipairs(field.dependencies) do
        local path = paths[i]
        local cursor = self:_node(path, true)
        local slot = cursor.slots[dependency.kind]
        if slot == nil then
            slot = {
                node = cursor,
                path = path,
                kind = dependency.kind,
                watchers = {},
                current = initialInputs[i]
            }
            cursor.slots[dependency.kind] = slot
        end
        slot.watchers[attachment] = true
        attachment.slots[i] = slot
        -- Refresh an existing cache only when this consumer sees newer data.
        if not same(slot.current, initialInputs[i]) then
            self:_mark(slot)
        end
    end
    self._attachments[attachment] = true
    self._count += 1
    if self._connection == nil then
        self._connection = self._replica:OnChange(function(action, path, first, second)
            self:_change(action, path, first, second)
        end)
    end
    return attachment
end

function Source:_detach(attachment)
    if not attachment.alive then
        return
    end
    attachment.alive = false
    self._attachments[attachment] = nil
    self._count -= 1
    for _, slot in ipairs(attachment.slots) do
        slot.watchers[attachment] = nil
        if next(slot.watchers) ~= nil then
            continue
        end
        self._dirty[slot] = nil
        local cursor = slot.node
        if cursor.slots[slot.kind] == slot then
            cursor.slots[slot.kind] = nil
        end
        while cursor.parent and next(cursor.slots) == nil and next(cursor.children) == nil do
            if cursor.parent.children[cursor.key] == cursor then
                cursor.parent.children[cursor.key] = nil
            end
            cursor = cursor.parent
        end
    end
    if self._count == 0 then
        self._connection:Disconnect()
        self._connection = nil
        self._dirty = {}
        self._scheduled = false
        self._epoch += 1
    end
end

function Source:Destroy()
    if not self._alive then
        return
    end
    self._alive = false
    self._epoch += 1
    if self._connection then
        self._connection:Disconnect()
        self._connection = nil
    end
    if self._maidToken then
        self._maidToken:Destroy()
        self._maidToken = nil
    end
    local old = self._attachments
    self._attachments = {}
    self._count = 0
    self._dirty = {}
    self._root = node(nil, nil)
    self._replica = nil
    -- Invalidate every attachment before calling any selector or UI observer.
    for attachment in pairs(old) do
        attachment.alive = false
        if attachment.field.attachment == attachment then
            attachment.field.attachment = nil
        end
    end
    for attachment in pairs(old) do
        local field = attachment.field
        if not field.alive or field.attachment ~= nil then
            continue
        end
        local ok, message = pcall(clearOutput, field)
        if not ok then
            warn("ReplicaFusion source removal: " .. tostring(message))
        end
    end
end

function ReplicaFusion.source(ownerScope, replica)
    assert(replica:IsActive(), "Cannot observe an inactive Replica")
    local self = setmetatable({
        _replica = replica,
        _root = node(nil, nil),
        _dirty = {},
        _attachments = {},
        _count = 0,
        _epoch = 0,
        _scheduled = false,
        _alive = true
    }, Source)
    self._maidToken = replica.Maid:Add(function()
        self:Destroy()
    end)
    table.insert(ownerScope, function()
        self:Destroy()
    end)
    return self
end

local function prepare(field, source, base)
    local inputs = table.create(#field.dependencies)
    local paths = table.create(#field.dependencies)
    for i, dependency in ipairs(field.dependencies) do
        local path = combine(base, dependency.path)
        paths[i] = path
        local raw = if source then read(source._replica.Data, path) else nil
        -- Reuse an identical key snapshot when this output changes source/root.
        local previous = if dependency.kind == "keys" then field.last else nil
        if dependency.kind == "keys" and previous == nil and source then
            local cursor = source:_node(path, false)
            local slot = cursor and cursor.slots.keys
            if slot then
                previous = slot.current
            end
        end
        inputs[i] = convert(raw, dependency.kind, previous)
    end
    return { paths = paths, inputs = inputs, value = evaluate(field, inputs) }
end

function View:_add(dependencies, project, equals)
    assert(self._alive, "View has been destroyed")
    local source = self._source
    if source and not source._alive then
        source = nil
    end
    local field = {
        dependencies = dependencies,
        project = project,
        equals = equals,
        alive = true
    }
    local initial = prepare(field, source, self._base)
    field.inputs = initial.inputs
    field.last = initial.value
    field.state = self._scope:Value(initial.value)
    table.insert(self._fields, field)
    if source then
        field.attachment = source:_attach(field, initial.paths, initial.inputs)
    end
    -- Installed after Value construction, so scope cleanup detaches first.
    table.insert(self._scope, function()
        field.alive = false
        if field.attachment then
            field.attachment.source:_detach(field.attachment)
            field.attachment = nil
        end
    end)
    return field.state
end

function View:_cached(path, kind)
    assert(self._alive, "View has been destroyed")
    path = pathCopy(path)
    local cursor = self._cache
    for _, key in ipairs(path) do
        local child = cursor.children[key]
        if child == nil then
            child = { children = {}, outputs = {} }
            cursor.children[key] = child
        end
        cursor = child
    end
    if cursor.outputs[kind] == nil then
        cursor.outputs[kind] = self:_add({ { path = path, kind = kind } })
    end
    return cursor.outputs[kind]
end

function View:Value(path: PathLike)
    return self:_cached(path, "value")
end

function View:Keys(path: PathLike?)
    return self:_cached(path, "keys")
end

function View:Exists(path: PathLike?)
    return self:_cached(path, "exists")
end

function View:Map(path: PathLike, project, equals)
    assert(type(project) == "function", "Expected a mapping function")
    assert(equals == nil or type(equals) == "function", "Expected an equality function")
    return self:_add({ { path = pathCopy(path), kind = "value" } }, project, equals)
end

function View:Select(paths: { PathLike }, project, equals)
    assert(type(project) == "function", "Expected a selector function")
    assert(equals == nil or type(equals) == "function", "Expected an equality function")
    assert(type(paths) == "table", "Select requires a dense array of scalar dependency paths")
    local count = 0
    for i, path in pairs(paths) do
        assert(
            type(i) == "number" and i >= 1 and i % 1 == 0 and (type(path) == "table" or type(path) == "string"),
            "Select requires a dense array of scalar dependency paths"
        )
        count += 1
    end
    assert(count > 0, "Select requires at least one dependency")
    local dependencies = {}
    for i = 1, count do
        assert(paths[i] ~= nil, "Select dependency arrays cannot contain holes")
        dependencies[i] = { path = pathCopy(paths[i]), kind = "value" }
    end
    return self:_add(dependencies, project, equals)
end

local function stopFollowing(view)
    local cleanup = view._followCleanup
    view._followCleanup = nil
    if cleanup then
        cleanup()
    end
end

function View:_bind(source, basePath: PathLike?, keepFollowing)
    assert(self._alive, "View has been destroyed")
    assert(source == nil or source._alive, "Cannot bind a destroyed source")
    local base = pathCopy(basePath)
    if self._source == source and pathsEqual(self._base, base) then
        if not keepFollowing then
            stopFollowing(self)
        end
        return
    end
    local prepared = {}
    -- Validate the entire destination before altering existing subscriptions.
    for i, field in ipairs(self._fields) do
        prepared[i] = prepare(field, source, base)
    end
    if not keepFollowing then
        stopFollowing(self)
    end
    local attached = {}
    if source then
        for i, field in ipairs(self._fields) do
            attached[i] = source:_attach(field, prepared[i].paths, prepared[i].inputs)
        end
    end
    self._source = source
    self._base = base
    self._epoch += 1
    local epoch = self._epoch
    for i, field in ipairs(self._fields) do
        local old = field.attachment
        field.attachment = attached[i]
        field.inputs = prepared[i].inputs
        if old then
            old.source:_detach(old)
        end
    end
    for i, field in ipairs(self._fields) do
        if not self._alive or self._epoch ~= epoch then
            break
        end
        publish(field, prepared[i].value)
    end
end

function View:Bind(source, basePath: PathLike?)
    self:_bind(source, basePath, false)
end

function View:Destroy()
    if not self._alive then
        return
    end
    self._alive = false
    self._epoch += 1
    stopFollowing(self)
    for _, field in ipairs(self._fields) do
        field.alive = false
        if field.attachment then
            field.attachment.source:_detach(field.attachment)
            field.attachment = nil
        end
    end
    self._fields = {}
    self._cache = {}
    self._scope = nil
    self._source = nil
end

function ReplicaFusion.view(scope, source, basePath: PathLike?)
    assert(source == nil or source._alive, "Cannot bind a destroyed source")
    local self = setmetatable({
        _scope = scope,
        _source = source,
        _base = pathCopy(basePath),
        _fields = {},
        _cache = { children = {}, outputs = {} },
        _epoch = 0,
        _alive = true
    }, View)
    table.insert(scope, function()
        self:Destroy()
    end)
    return self
end

function Source:View(scope, basePath: PathLike?)
    return ReplicaFusion.view(scope, self, basePath)
end

function Source:At(scope, parentPath: PathLike, key)
    assert(self._alive, "Cannot bind a destroyed source")
    local parent = pathCopy(parentPath)
    local reactive = type(key) == "table"
    if reactive then
        assert(
            type(scope.peek) == "function"
                and type(scope.Observer) == "function"
                and type(scope.deriveScope) == "function"
                and type(scope.doCleanup) == "function",
            "Reactive At requires a scope created with Fusion.scoped(Fusion)"
        )
    end

    local function destination()
        if not self._alive then
            return nil, parent
        end
        local id = if reactive then scope.peek(key) else key
        if id == nil then
            return nil, parent
        end
        assert(
            type(id) == "string" or (type(id) == "number" and id == id),
            "At expects a string/number key, nil, or a Fusion state containing one"
        )
        local path = table.clone(parent)
        table.insert(path, id)
        return self, path
    end
    local initialSource, initialPath = destination()
    local view = ReplicaFusion.view(scope, initialSource, initialPath)
    if reactive then
        -- Own the observer separately so an explicit Bind/Destroy can detach it
        -- immediately, without waiting for the component's entire scope to close.
        local followScope = scope:deriveScope()
        local function cleanup()
            local active = followScope
            followScope = nil
            if active then
                scope.doCleanup(active)
            end
        end
        view._followCleanup = cleanup
        table.insert(scope, cleanup)
        followScope:Observer(key):onChange(function()
            if not view._alive then
                return
            end
            local nextSource, nextPath = destination()
            view:_bind(nextSource, nextPath, true)
        end)
    end
    return view
end

return table.freeze(ReplicaFusion)
