local Fusion = require("@packages/Fusion")
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local scalarFields = table.freeze({
    "Name",
    "ModelName",
    "Health",
    "MaxHealth",
    "Shield",
    "Overhealth",
    "MaxOverhealth",
    "DecayedHealth",
    "BattlepassEXP"
})
local collectionFields = table.freeze({
    "StatusEffects",
    "StatusEffectStacks",
    "Modifiers",
    "Resistances",
    "Thresholds",
    "DisplayedAssets"
})

local function isState(value: any): boolean
    return type(value) == "table" and value.type == "State"
end

local function equal(left: any, right: any): boolean
    return left == right or left ~= left and right ~= right
end

-- Copy data out of its reactive leaves. Reuse unchanged frozen tables so that Fusion can
-- suppress unrelated collection updates when only health changes.
local function snapshotOf(source: any, previous: any): any
    local value = peek(source)
    if type(value) ~= "table" then
        return value
    end

    local previousTable = if type(previous) == "table" then previous else nil
    local result = {}
    local changed = previousTable == nil
    for key, child in value do
        local oldValue = if previousTable then previousTable[key] else nil
        local newValue = snapshotOf(child, oldValue)
        result[key] = newValue
        if not equal(newValue, oldValue) then
            changed = true
        end
    end
    if previousTable and not changed then
        for key in previousTable do
            if result[key] == nil then
                changed = true
                break
            end
        end
    end
    return if changed then table.freeze(result) else previousTable
end

local function watch(source: any, callback: () -> ())
    if not isState(source) then
        return nil
    end
    -- These small scopes are owned by the subscription record, not appended to the
    -- lifetime scope. Rebinding membership therefore retains no old scopes.
    local watchScope = Fusion.scoped(Fusion)
    table.insert(watchScope, watchScope:Observer(source):onChange(callback))
    return watchScope
end

local function stopWatch(watchScope)
    if watchScope then
        Fusion.doCleanup(watchScope)
    end
end

-- Source bindings are stable for this processor's lifetime. Collection membership may
-- change through its source state; collection leaves may be either state objects or plain
-- values, as in preview and benchmark fixtures.
return function(scope: Fusion.Scope, sourceStates: { [string]: any })
    local scope = innerScope(scope, Fusion)
    local fields, knownFields, collections = {}, {}, {}
    for _, field in scalarFields do
        fields[#fields + 1] = field
        knownFields[field] = true
    end
    for _, field in collectionFields do
        fields[#fields + 1] = field
        knownFields[field] = true
        collections[field] = true
    end
    for field in sourceStates do
        if not knownFields[field] then
            fields[#fields + 1] = field
        end
    end

    local rawValues, initial = {}, {}
    for _, field in fields do
        local value = snapshotOf(sourceStates[field], nil)
        rawValues[field], initial[field] = value, value
    end
    initial.Name = if initial.Name == nil then initial.ModelName else initial.Name
    initial.MaxOverhealth = if initial.MaxOverhealth == nil then initial.Overhealth else initial.MaxOverhealth

    -- Health-only commits can notify just Health. All other commits retain shared
    -- invalidation so every dependent observes one coherent snapshot.
    local currentSnapshot = table.freeze(initial)
    local snapshot = scope:Value(currentSnapshot)
    local healthVersion = scope:Value(0)
    local states = {}
    for _, field in fields do
        if field == "Health" then
            states[field] = scope:Computed(function(use)
                use(snapshot)
                use(healthVersion)
                return currentSnapshot.Health
            end)
        else
            states[field] = scope:Computed(function(use)
                return use(snapshot)[field]
            end)
        end
    end

    local active, destroyed, dirty, flushing = true, false, false, false
    local dirtyFields, subscriptions = {}, {}

    local function markDirty(field: string)
        if active and not destroyed then
            dirtyFields[field] = true
            dirty = true
        end
    end

    local function syncLeaves(record)
        local membership = peek(record.Source)
        local values = if type(membership) == "table" then membership else nil
        for key, leaf in record.Leaves do
            if not values or values[key] ~= leaf.Source then
                stopWatch(leaf.Scope)
                record.Leaves[key] = nil
            end
        end
        if not values then
            return
        end
        for key, source in values do
            if not record.Leaves[key] and isState(source) then
                record.Leaves[key] = {
                    Source = source,
                    Scope = watch(source, function()
                        markDirty(record.Field)
                    end)
                }
            end
        end
    end

    local function startSubscriptions()
        for _, field in fields do
            local record = { Field = field, Source = sourceStates[field], Leaves = {} }
            subscriptions[field] = record
            record.Scope = watch(record.Source, function()
                if not active or destroyed then
                    return
                end
                markDirty(field)
                if collections[field] then
                    syncLeaves(record)
                end
            end)
            if collections[field] then
                syncLeaves(record)
            end
        end
    end

    local function stopSubscriptions()
        for _, record in subscriptions do
            stopWatch(record.Scope)
            for _, leaf in record.Leaves do
                stopWatch(leaf.Scope)
            end
        end
        table.clear(subscriptions)
    end

    local function flush()
        if destroyed or not active or not dirty or flushing then
            return
        end
        flushing = true
        dirty = false
        for _, field in fields do
            if dirtyFields[field] then
                dirtyFields[field] = nil
                rawValues[field] = snapshotOf(sourceStates[field], rawValues[field])
            end
        end

        local previous = currentSnapshot
        local nextSnapshot
        local healthOnly = true
        for _, field in fields do
            local value = rawValues[field]
            if value == nil then
                if field == "Name" then
                    value = rawValues.ModelName
                elseif field == "MaxOverhealth" then
                    value = rawValues.Overhealth
                end
            end
            if not equal(previous[field], value) then
                healthOnly = healthOnly and field == "Health"
                nextSnapshot = nextSnapshot or table.clone(previous)
                nextSnapshot[field] = value
            end
        end
        if nextSnapshot then
            currentSnapshot = table.freeze(nextSnapshot)
            if healthOnly then
                healthVersion:set(peek(healthVersion) + 1)
            else
                snapshot:set(currentSnapshot)
            end
        end
        flushing = false
    end

    local function setActive(value: boolean)
        if destroyed or active == value then
            return
        end
        active = value
        if active then
            startSubscriptions()
            for _, field in fields do
                markDirty(field)
            end
        else
            stopSubscriptions()
        end
    end

    startSubscriptions()
    table.insert(scope, function()
        destroyed = true
        active = false
        stopSubscriptions()
        table.clear(dirtyFields)
        table.clear(rawValues)
    end)

    return {
        States = table.freeze(states),
        Flush = flush,
        SetActive = setActive
    }
end
