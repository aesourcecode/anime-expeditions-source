local Fusion = require("@packages/Fusion")

local deriveScope = Fusion.deriveScope
local innerScope = Fusion.innerScope
local peek = Fusion.peek

type Scope = Fusion.Scope<typeof(Fusion)>

local DEFAULT_MAX_STATE_DEPTH = 1

local tableCreate = table.create
local tableFreeze = table.freeze
local typeOf = type
local getMetatable = getmetatable

local function isState(value: any): boolean
    return typeOf(value) == "table" and typeOf(value.set) == "function"
end

local function isPlainTable(value: any): boolean
    return typeOf(value) == "table" and getMetatable(value) == nil
end

local cleanupStateMap

local function cleanupState(value: any)
    if isState(value) and value.scope then
        -- Nested child states live in their own derived scopes, which are not tied to
        -- this state's scope — destroy them explicitly or they leak.
        cleanupStateMap(peek(value))
        value.scope:doCleanup()
    end
end

function cleanupStateMap(value: any)
    if not isPlainTable(value) then
        return
    end

    for _, child in value do
        cleanupState(child)
    end
end

local function shallowCopy(value: { [any]: any }): { [any]: any }
    local copy = {}

    for key, child in value do
        copy[key] = child
    end

    return copy
end

local function deepCopy(value: any): any
    if not isPlainTable(value) then
        return value
    end

    local copy = {}

    for key, child in value do
        copy[key] = deepCopy(child)
    end

    return table.freeze(copy)
end

local function deepEqual(left: any, right: any): boolean
    if left == right then
        return true
    end

    if not isPlainTable(left) or not isPlainTable(right) then
        return false
    end

    for key, leftValue in left do
        if not deepEqual(leftValue, right[key]) then
            return false
        end
    end

    for key in right do
        if left[key] == nil then
            return false
        end
    end

    return true
end

local function setLeafIfChanged(state: Fusion.Value<any>, data: any)
    local rawState = peek(state)

    if isPlainTable(data) then
        if deepEqual(rawState, data) then
            return
        end

        state:set(deepCopy(data))
        return
    end

    if rawState ~= data then
        state:set(data)
    end
end

local function setLeafFromPathUpdate(state: Fusion.Value<any>, data: any)
    if isPlainTable(data) then
        state:set(deepCopy(data))
        return
    end

    if peek(state) ~= data then
        state:set(data)
    end
end

local function updateState(
    state: Fusion.Value<any>,
    data: any,
    depth: number?,
    maxStateDepth: number?
): Fusion.Value<any>
    depth = depth or 0
    maxStateDepth = maxStateDepth or DEFAULT_MAX_STATE_DEPTH

    if not isPlainTable(data) then
        local previousValue = peek(state)
        setLeafIfChanged(state, data)

        -- Above leaf depth the previous value may have been a state map; overwriting it
        -- abandons its children, so destroy them (after the new value is published, so
        -- dependents can no longer reach them).
        if depth < maxStateDepth and previousValue ~= peek(state) then
            cleanupStateMap(previousValue)
        end

        return state
    end

    if depth >= maxStateDepth then
        setLeafIfChanged(state, data)
        return state
    end

    local rawState = peek(state)
    local stateMap = rawState
    local hasChanged = false

    if not isPlainTable(stateMap) then
        cleanupStateMap(stateMap)

        stateMap = {}
        hasChanged = true
    end

    local nextStateMap = stateMap

    local function markChanged()
        if hasChanged then
            return
        end

        nextStateMap = shallowCopy(stateMap)
        hasChanged = true
    end

    -- Removed child states must stay alive until the parent map is published: child
    -- :set() calls below synchronously re-evaluate eager dependents, which still read the
    -- OLD map — destroying first causes useAfterDestroy.
    local removedStates: { any }? = nil

    for key, valueState in stateMap do
        if data[key] == nil then
            markChanged()

            nextStateMap[key] = nil

            if removedStates == nil then
                removedStates = {}
            end
            table.insert(removedStates, valueState)
        end
    end

    for key, newValue in data do
        local valueState = nextStateMap[key]

        if not isState(valueState) then
            markChanged()
            cleanupState(valueState)

            local childScope: Scope = deriveScope(state.scope)
            valueState = childScope:Value()
            nextStateMap[key] = valueState
        end

        updateState(valueState, newValue, depth + 1, maxStateDepth)
    end

    if hasChanged then
        state:set(nextStateMap)
    end

    if removedStates ~= nil then
        for _, valueState in removedStates do
            cleanupState(valueState)
        end
    end

    return state
end

local function removePathState(parentState: Fusion.Value<any>, key: any)
    local rawState = peek(parentState)

    if not isPlainTable(rawState) then
        return
    end

    local childState = rawState[key]

    if childState == nil then
        return
    end

    local nextStateMap = shallowCopy(rawState)
    nextStateMap[key] = nil

    -- Publish removal before destroying so no dependent re-evaluating during :set() can
    -- still reach the destroyed state through the map.
    parentState:set(nextStateMap)
    cleanupState(childState)
end

local function getChildState(parentState: Fusion.Value<any>, key: any): Fusion.Value<any>
    local rawState = peek(parentState)

    if not isPlainTable(rawState) then
        cleanupStateMap(rawState)

        rawState = {}
        parentState:set(rawState)
    end

    local childState = rawState[key]

    if isState(childState) then
        return childState
    end

    cleanupState(childState)

    local childScope: Scope = deriveScope(parentState.scope)
    childState = childScope:Value()

    local nextStateMap = shallowCopy(rawState)
    nextStateMap[key] = childState
    parentState:set(nextStateMap)

    return childState
end

local function updatePathState(rootState: Fusion.Value<any>, rootData: any, path: { any }, maxStateDepth: number)
    if #path == 0 then
        updateState(rootState, rootData, 0, maxStateDepth)
        return
    end

    if maxStateDepth <= 0 then
        setLeafFromPathUpdate(rootState, rootData)
        return
    end

    local targetDepth = math.min(#path, maxStateDepth)

    local currentState = rootState
    local currentData = rootData
    local currentDepth = 0

    for index = 1, targetDepth do
        local key = path[index]

        if typeOf(currentData) ~= "table" then
            removePathState(currentState, key)
            return
        end

        local nextData = currentData[key]

        if nextData == nil then
            removePathState(currentState, key)
            return
        end

        local nextDepth = currentDepth + 1
        local isTarget = index == targetDepth

        if isTarget then
            local childState = getChildState(currentState, key)

            if nextDepth >= maxStateDepth then
                setLeafFromPathUpdate(childState, nextData)
            elseif not isPlainTable(nextData) then
                -- A state map being overwritten by a leaf value abandons its children;
                -- destroy them after the new value is published.
                local previousValue = peek(childState)
                setLeafFromPathUpdate(childState, nextData)

                if previousValue ~= peek(childState) then
                    cleanupStateMap(previousValue)
                end
            else
                updateState(childState, nextData, nextDepth, maxStateDepth)
            end

            return
        end

        currentState = getChildState(currentState, key)
        currentData = nextData
        currentDepth = nextDepth
    end
end

return function(scope: Scope, initialData: any, maxStateDepth: number?)
    local scope = innerScope(scope, Fusion)
    local value = scope:Value()

    maxStateDepth = maxStateDepth or DEFAULT_MAX_STATE_DEPTH

    local function onNewData(newData: any)
        updateState(value, newData, 0, maxStateDepth)
    end

    onNewData(initialData)

    local function updatePath(path: { any }, newData: any)
        updatePathState(value, newData, path, maxStateDepth)
    end

    return value, onNewData, updatePath
end
