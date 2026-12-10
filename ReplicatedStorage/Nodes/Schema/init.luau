local RunService = game:GetService("RunService")

local Sift = require(script.Sift)

local Effect = require(script:WaitForChild("Effect"))

local Schema = {}
Schema.__index = Schema

local ALWAYS_DEBUG_BOOLEAN_FLAGS = RunService:IsStudio()

export type StateName = string
export type StateValue = any

type DefaultStateType = { [StateName]: StateValue }

type _callbackId = string
type _stateData<StateValue> = {
    Value: StateValue,
    Callbacks: { [_callbackId]: (newValue: StateValue, oldValue: StateValue) -> nil }
}

type _effectIndex = any
type EffectHandlerCallback = (effect: Effect.x, ...any) -> ()
type _effectData = {
    HandlerCallback: EffectHandlerCallback | nil,
    ExistingEffect: Effect.x | nil
}

export type SchemaEffect = typeof(Effect)

type CompositionTransformer<META> = {
    transformer: (value: any) -> any,
    meta: META,
    sortFunction: (a: CompositionTransformer<META>, b: CompositionTransformer<META>) -> boolean
}

type _effectInstanceCacheId = string
export type Schema<T = DefaultStateType> = {
    States: T,
    _stateCallbackInterval: number,
    _states: { [StateName]: _stateData<any> },
    _effects: { [_effectIndex]: _effectData },
    _effectInstanceCache: { [Instance]: _effectInstanceCacheId },
    _effectInstanceCacheInterval: number,
    _booleanFlagUsers: { [string]: { unknown } },
    _booleanFlagStates: { [string]: boolean },
    _booleanFlagListeners: { [string]: { (flagState: boolean) -> nil } },
    _compositionTransformers: { [string]: { (value: any) -> any } },
    _compositionListeners: { [string]: { (compositionValue: any) -> nil } },
    _compositionLatestValues: { [string]: any },
    _compositionRecomposeDeferredThread: { [string]: thread }
} & typeof(Schema)

local function deepCopy(a: any)
    return if typeof(a) == "table" then Sift.Dictionary.copyDeep(a) else a
end

local function sortCompositionTransformers<META>(a: CompositionTransformer<META>, b: CompositionTransformer<META>)
    local ab = a.sortFunction(a, b)
    local ba = b.sortFunction(b, a)
    assert(ab == false or ba == false, `Sort functions must not both return true.`)
    return ab
end

export type ComposeSortingMechanism<META> =
    | number
    | string
    | ((a: CompositionTransformer<META>, b: CompositionTransformer<META>) -> boolean)

local function compositionTransformerLessThan(a: any, b: any): boolean
    return a.meta < b.meta
end

local existingSchemas = {}
function Schema.new(schemaName: string?)
    if schemaName and existingSchemas[schemaName] then
        return existingSchemas[schemaName]
    end
    local self = setmetatable({}, Schema)

    self._effects = {}
    self._states = {}

    self._effectInstanceCache = {}

    self._effectInstanceCacheInterval = 0
    self._stateCallbackInterval = 0

    self._booleanFlagUsers = {}
    self._booleanFlagStates = {}
    self._booleanFlagListeners = {}

    self._compositionTransformers = {}
    self._compositionListeners = {}
    self._compositionLatestValues = {}
    self._compositionRecomposeDeferredThread = {}

    self.States = self:OverrideStates({})
    if schemaName then
        existingSchemas[schemaName] = self
    end
    return self
end

function Schema.ForceCallUpdate<T>(self: Schema, states: T)
    for _, stateName in states do
        self:_stateUpdated(stateName, self.States[stateName], self.States[stateName])
    end
end

-- >> to over ride states (dont mess with override states who ever broke it last time)
function Schema.OverrideStates<T>(self: Schema, states: T): T
    self.States = self.States
        or setmetatable({}, {
            __index = function(_, stateName: StateName)
                return if self._states[stateName] then deepCopy(self._states[stateName].Value) else nil
            end,

            -- to optimize make a updateState function for that state and call it from
            -- here instead of deep copy - jinga
            __newindex = function(_, stateName: StateName, stateValue: StateValue)
                if not self._states[stateName] then
                    self:_indexState(stateName)
                end

                local currentState = self._states[stateName]

                if not Sift.Dictionary.equalsDeep(currentState.Value, stateValue) then
                    -- updated
                    local oldValue = currentState.Value
                    currentState.Value = deepCopy(stateValue)
                    self:_stateUpdated(stateName, stateValue, oldValue)
                end
            end,

            __tostring = function()
                return self:_getStateValuesString()
            end
        }) :: any

    for i, v in states :: any do
        self.States[i] = v
    end

    return self.States :: any
end

function Schema.BulkSetStates(self: Schema, states: {})
    for i, v in states do
        self.States[i] = v
    end
end

function Schema._getStateValuesString(self: Schema)
    local states = self._states :: any
    local statesString = "States = {"

    for stateName, state in states do
        if state.Value ~= nil then
            statesString ..= `\n\t\t{stateName} = {state.Value},`
        end
    end

    if statesString ~= "States = {" then
        statesString ..= "\n"
    end

    statesString ..= "}"

    return statesString
end

function Schema:_stateUpdated(stateName: StateName, newStateValue: StateValue, oldStateValue: StateValue)
    for id, callback in self._states[stateName].Callbacks do
        task.spawn(callback, stateName, newStateValue, oldStateValue)
    end
end

function Schema._newStateCallbackId(self: Schema): string
    self._stateCallbackInterval += 1
    return tostring(self._stateCallbackInterval)
end

function Schema:_indexState(stateName: StateName)
    if self._states[stateName] == nil then
        self._states[stateName] = {
            Value = nil,
            Callbacks = {}
        }
    end
end

function Schema._indexEffectInstance(self: Schema, instance: Instance): ()
    if self._effectInstanceCache[instance] == nil then
        self._effectInstanceCache[instance] = self:_newInstanceCacheId()

        instance.AncestryChanged:Connect(function(child, parent)
            if not parent then
                self._effectInstanceCache[instance] = nil
            end
        end)
    end
end

function Schema.IsInstanceHandled(self: Schema, effectIndex: _effectIndex, instance: Instance): boolean
    local id = self._effectInstanceCache[instance]
    return self:IsHandled(effectIndex .. "_icid_" .. (id or ""))
end

function Schema.RunEffectInstance(self: Schema, effectIndex: _effectIndex, instance: Instance, ...: any): Effect.x
    self:_indexEffectInstance(instance)

    local id = self._effectInstanceCache[instance]
    return self:RunEffect(effectIndex .. "_icid_" .. id, ...)
end

function Schema.RunEffectWithInstance(self: Schema, effectIndex: _effectIndex, instance: Instance, ...: any): Effect.x
    self:_indexEffectInstance(instance)

    local id = self._effectInstanceCache[instance]
    return self:RunEffect(effectIndex .. "_icid_" .. id, instance, ...)
end
-- cancel all existing effects in the schema
function Schema:CancelAllEffects()
    for effectIndex, effectData in self._effects do
        if effectData.ExistingEffect then
            effectData.ExistingEffect:Destroy()
            effectData.ExistingEffect = nil
        end
    end
end

function Schema.CancelEffectInstance(self: Schema, effectIndex: _effectIndex, instance: Instance): ()
    self:_indexEffectInstance(instance)

    local id = self._effectInstanceCache[instance]
    self:CancelEffect(effectIndex .. "_icid_" .. id)
end

function Schema.HandleEffectInstance(
    self: Schema,
    effectIndex: _effectIndex,
    instance: Instance,
    callback: EffectHandlerCallback
): ()
    self:_indexEffectInstance(instance)

    local id = self._effectInstanceCache[instance]
    self:HandleEffect(effectIndex .. "_icid_" .. id, callback)
end

function Schema:IsHandled(effectIndex: _effectIndex, ...: any): boolean
    self:_indexEffect(effectIndex)

    local effectData = self._effects[effectIndex]
    return effectData.HandlerCallback ~= nil
end

function Schema:RunEffect(effectIndex: _effectIndex, ...: any): Effect.x
    self:_indexEffect(effectIndex)

    local effectData = self._effects[effectIndex]
    if effectData.HandlerCallback == nil then
        warn("Effect", effectIndex, "does not exist or isnt being handled", debug.traceback())
        return
    end

    if effectData.ExistingEffect then
        effectData.ExistingEffect:Destroy()
        effectData.ExistingEffect = nil
    end

    local existingEffect = Effect.new()
    effectData.ExistingEffect = existingEffect
    existingEffect:Add(task.spawn(effectData.HandlerCallback, existingEffect, ...))

    return existingEffect
end

function Schema:CancelEffect(effectIndex: _effectIndex)
    self:_indexEffect(effectIndex)

    local effectData = self._effects[effectIndex]

    if effectData.ExistingEffect then
        effectData.ExistingEffect:Destroy()
        effectData.ExistingEffect = nil
    end
end

function Schema:HandleEffect(effectIndex: _effectIndex, callback: EffectHandlerCallback)
    self:_indexEffect(effectIndex)

    if self._effects[effectIndex].HandlerCallback then
        self:CancelEffect(effectIndex)
    end

    self._effects[effectIndex].HandlerCallback = callback
end

function Schema._newInstanceCacheId(self: Schema): string
    self._effectInstanceCacheInterval += 1
    return tostring(self._effectInstanceCacheInterval)
end

function Schema:_indexEffect(effectIndex: _effectIndex)
    if self._effects[effectIndex] == nil then
        self._effects[effectIndex] = {
            ExistingEffect = nil,
            HandlerCallback = nil
        }
    end
end

function Schema:_isDebugBooleanFlag(booleanName: string): boolean
    if not self._debugBooleanFlags then
        return false
    end

    return self._debugBooleanFlags[booleanName]
end

function Schema:_dumpDebugBooleanFlag(booleanName: string)
    print(`🚩 | Debugging boolean flag {booleanName}`)
    if #self._booleanFlagUsers[booleanName] > 0 then
        for index, user in self._booleanFlagUsers[booleanName] do
            local info = self._debugBooleanFlagUsers[user]
            if info then
                print(`\t\tUser {index}: {info.traceback}`)
            else
                print(`\t\tUser {index}: No info`)
            end
        end
    else
        print(`\t\tNo users`)
    end
end

function Schema:DebugBooleanFlag(booleanName: string)
    if not self._debugBooleanFlags then
        self._debugBooleanFlags = {}
    end
    if not self._debugBooleanFlagUsers then
        self._debugBooleanFlagUsers = {}
    end

    self._debugBooleanFlags[booleanName] = true

    self:_dumpDebugBooleanFlag(booleanName)
end

function Schema:FlagBoolean(booleanName: string)
    local handle = {}

    if not self._booleanFlagUsers[booleanName] then
        self._booleanFlagUsers[booleanName] = {}
    end

    table.insert(self._booleanFlagUsers[booleanName], handle)

    if #self._booleanFlagUsers[booleanName] == 1 then
        self._booleanFlagStates[booleanName] = true
        if self._booleanFlagListeners[booleanName] then
            for _, listener in self._booleanFlagListeners[booleanName] do
                task.defer(listener, true)
            end
        end
    end

    if ALWAYS_DEBUG_BOOLEAN_FLAGS then
        if not self._debugBooleanFlagUsers then
            self._debugBooleanFlagUsers = {}
        end
    end
    if ALWAYS_DEBUG_BOOLEAN_FLAGS or self:_isDebugBooleanFlag(booleanName) then
        self._debugBooleanFlagUsers[handle] = {
            traceback = debug.traceback()
        }
    end
    if self:_isDebugBooleanFlag(booleanName) then
        self:_dumpDebugBooleanFlag(booleanName)
    end

    local isDestroyed = false
    return {
        Destroy = function()
            if isDestroyed then
                return
            end
            isDestroyed = true

            if self:_isDebugBooleanFlag(booleanName) then
                self._debugBooleanFlagUsers[handle] = nil
            end

            local index = table.find(self._booleanFlagUsers[booleanName], handle)
            assert(index, "Index not found")
            table.remove(self._booleanFlagUsers[booleanName], index)

            if #self._booleanFlagUsers[booleanName] == 0 then
                self._booleanFlagStates[booleanName] = nil
                self._booleanFlagUsers[booleanName] = nil

                if self._booleanFlagListeners[booleanName] then
                    for _, listener in self._booleanFlagListeners[booleanName] do
                        task.defer(listener, false)
                    end
                end
            end
        end
    }
end

function Schema:ListenToBooleanFlag(booleanName: string, listener: (flagState: boolean) -> nil)
    if not self._booleanFlagListeners[booleanName] then
        self._booleanFlagListeners[booleanName] = {}
    end

    table.insert(self._booleanFlagListeners[booleanName], listener)

    task.defer(listener, self._booleanFlagStates[booleanName] or false)

    local isDestroyed = false
    return {
        Destroy = function()
            if isDestroyed then
                return
            end
            isDestroyed = true

            local index = table.find(self._booleanFlagListeners[booleanName], listener)
            assert(index, "Index not found")
            table.remove(self._booleanFlagListeners[booleanName], index)

            if #self._booleanFlagListeners[booleanName] == 0 then
                self._booleanFlagListeners[booleanName] = nil
            end
        end
    }
end

function Schema:GetBooleanFlag(booleanName: string): boolean
    return self._booleanFlagStates[booleanName] or false
end

function Schema:ListenToComposition(compositionName: string, listener: (compositionValue: any) -> nil)
    if not self._compositionListeners[compositionName] then
        self._compositionListeners[compositionName] = {}
    end

    table.insert(self._compositionListeners[compositionName], listener)
    task.defer(listener, self._compositionLatestValues[compositionName])

    local isDestroyed = false
    return {
        Destroy = function()
            if isDestroyed then
                return
            end
            isDestroyed = true

            local index = table.find(self._compositionListeners[compositionName], listener)
            assert(index, "Index not found")
            table.remove(self._compositionListeners[compositionName], index)

            if #self._compositionListeners[compositionName] == 0 then
                self._compositionListeners[compositionName] = nil
            end
        end
    }
end

-- This function is interchangeable with Schema:GenerateCompositionValueWithDebugPrints
function Schema:GenerateCompositionValue(compositionName: string): any?
    if not self._compositionTransformers[compositionName] then
        return nil
    end

    local value = nil
    for _, compositionTransformer in self._compositionTransformers[compositionName] do
        value = compositionTransformer.transformer(value)
    end

    if value ~= self._compositionLatestValues[compositionName] then
        self._compositionLatestValues[compositionName] = value
        if self._compositionListeners[compositionName] then
            for _, listener in self._compositionListeners[compositionName] do
                task.defer(listener, value)
            end
        end

        if
            self._compositionRecomposeDeferredThread[compositionName]
            and self._compositionRecomposeDeferredThread[compositionName] ~= coroutine.running()
        then
            task.cancel(self._compositionRecomposeDeferredThread[compositionName])
            self._compositionRecomposeDeferredThread[compositionName] = nil
        end
    end

    return value
end

-- This function is interchangeable with Schema:GenerateCompositionValue
function Schema:GenerateCompositionValueWithDebugPrints(compositionName: string): any?
    print("Debugging composition...")

    if not self._compositionTransformers[compositionName] then
        print("\t* No transformers, output nil.")
        return nil
    end

    local value = nil
    print(`\t* Initial value: {value}`)
    for i, compositionTransformer in self._compositionTransformers[compositionName] do
        print(`\t* Transformer {i}: {debug.info(compositionTransformer.transformer, "sln")}`)
        value = compositionTransformer.transformer(value)
        print(`\t\t* Value is "{value}", type is "{typeof(value)}"`)
    end

    print(`\t* Final value: {value} (type: {typeof(value)})`)

    return value
end

function Schema:GenerateCompositionValueDeferred(compositionName: string)
    if
        self._compositionRecomposeDeferredThread[compositionName]
        and self._compositionRecomposeDeferredThread[compositionName] ~= coroutine.running()
    then
        return
    end

    self._compositionRecomposeDeferredThread[compositionName] = task.defer(function()
        self._compositionRecomposeDeferredThread[compositionName] = nil
        self:GenerateCompositionValue(compositionName)
    end)
end

function Schema:Compose<META>(
    compositionName: string,
    transformer: (value: any) -> any,
    customSort: ComposeSortingMechanism<META>?,
    meta: META?
)
    if not self._compositionTransformers[compositionName] then
        self._compositionTransformers[compositionName] = {}
    end

    local resolvedMeta = meta or 0
    local sortFunction = compositionTransformerLessThan
    if typeof(customSort) == "function" then
        sortFunction = customSort
    elseif typeof(customSort) == "number" then
        resolvedMeta = customSort
    elseif typeof(customSort) == "string" then
        resolvedMeta = customSort
    end

    local compositionTransformer: CompositionTransformer<META> = {
        transformer = transformer,
        meta = resolvedMeta,
        sortFunction = sortFunction
    }

    table.insert(self._compositionTransformers[compositionName], compositionTransformer)
    table.sort(self._compositionTransformers[compositionName], sortCompositionTransformers)

    self:GenerateCompositionValueDeferred(compositionName)

    local isDestroyed = false
    return {
        Destroy = function()
            if isDestroyed then
                return
            end
            isDestroyed = true

            local index = table.find(self._compositionTransformers[compositionName], compositionTransformer)
            assert(index, "Index not found")
            table.remove(self._compositionTransformers[compositionName], index)

            self:GenerateCompositionValueDeferred(compositionName)
        end
    }
end

function Schema:ComposeLiteral<META>(
    compositionName: string,
    literalValue: any,
    customSort: ComposeSortingMechanism<META>?,
    meta: META?
)
    return self:Compose(compositionName, function()
        return literalValue
    end, customSort, meta)
end

function Schema:ComposeIncrement<META>(
    compositionName: string,
    increment: number,
    customSort: ComposeSortingMechanism<META>?,
    meta: META?
)
    return self:Compose(compositionName, function(value)
        return value + increment
    end, customSort, meta)
end

function Schema:ComposeMultiply<META>(
    compositionName: string,
    multiplier: number,
    customSort: ComposeSortingMechanism<META>?,
    meta: META?
)
    return self:Compose(compositionName, function(value)
        return value * multiplier
    end, customSort, meta)
end

function Schema:UseState<T>(
    states: { [number]: StateName },
    callback: (changedStateName: StateName?, newValue: StateValue?, oldValue: StateValue?) -> ()
)
    local stateAndIds = {}
    for _, stateName in states do
        self:_indexState(stateName)
        local callbacks = self._states[stateName].Callbacks

        local id = self:_newStateCallbackId()

        stateAndIds[stateName] = id

        callbacks[id] = callback
    end

    task.spawn(callback)

    return {
        Destroy = function()
            for stateName, id in stateAndIds do
                self._states[stateName].Callbacks[id] = nil
            end
        end
    }
end

function Schema:UseStateNested(path: { string }, callback: (newValue: any, oldValue: any) -> ())
    local rootState = path[1]

    return self:UseState({ rootState }, function(stateName, newValue, oldValue)
        if newValue == nil and oldValue == nil then
            newValue = self.States[rootState]
        end

        local newNestedValue = newValue
        local oldNestedValue = oldValue

        for i = 2, #path do
            newNestedValue = newNestedValue and newNestedValue[path[i]]
            oldNestedValue = oldNestedValue and oldNestedValue[path[i]]
        end

        if oldValue == nil or not Sift.Dictionary.equalsDeep(newNestedValue, oldNestedValue) then
            callback(newNestedValue, oldNestedValue)
        end
    end)
end

return (Schema :: any) :: { new: (name: string?) -> Schema }
