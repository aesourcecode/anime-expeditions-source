--[[

Resolver

Shares the completed Information aggregate with independent child implementations. Public
facades install a lazy loader; aggregate construction binds only after initialization.

--]]

export type Asset = {
    read DisplayName: string?,
    read Element: string?,
    read Rarity: string?
}
export type Requirement = {
    Asset: string,
    Amount: number?
}
export type Information = {
    read Elements: {
        read GetRandomElement: (unknown, {}?, {}?, number?, Random?) -> string
    },
    read Evolutions: {
        read AreRelatedUnits: (unknown, string, string) -> boolean?,
        read GetEvolutionTree: (unknown, string) -> { string },
        read GetRecipe: (unknown, string) -> { read Requirements: { Requirement }? }?
    },
    read GameModifiers: {
        read FilterExclusive: (unknown, { string }, { string }) -> { string },
        read List: { [string]: { read DefaultValue: unknown } }
    },
    read GetAsset: (unknown, string) -> Asset?,
    read Maps: {
        read GetOrderedMaps: (unknown, string) -> { string }
    },
    read MergeAssetRequirements: <T>(unknown, { T }) -> { T },
    read Units: { [string]: unknown }
}

type Initialization = {
    Failed: boolean,
    Failure: unknown,
    Initializers: { [thread]: true }
}

type Load = {
    Complete: boolean,
    Failure: unknown,
    Owner: thread,
    Result: Information?,
    Success: boolean
}

local information: Information? = nil
local fallback: (() -> Information)? = nil
local initialization: Initialization? = nil
local pending: Load? = nil
const Resolver = {}

const function checkInitialization()
    const state = initialization
    if state then
        if state.Failed then
            error(state.Failure, 0)
        end
        assert(
            information ~= nil or not state.Initializers[coroutine.running()],
            "Information cannot be read while its aggregate is initializing."
        )
    end
end

function Resolver.awaitInitialization(): Information
    if information ~= nil then
        return information
    end
    assert(initialization ~= nil, "Information initialization has not started.")
    while information == nil do
        checkInitialization()
        task.wait()
    end
    return information
end

function Resolver.beginInitialization()
    assert(initialization == nil and information == nil, "Information initialization has already started.")
    initialization = {
        Failed = false,
        Failure = nil,
        Initializers = { [coroutine.running()] = true }
    }
end

function Resolver.registerInitializer()
    const state = assert(initialization, "Information initialization has not started.")
    if state.Failed then
        error(state.Failure, 0)
    end
    state.Initializers[coroutine.running()] = true
end

function Resolver.installFallback(load: () -> Information)
    assert(type(load) == "function", "The Information fallback must be a function.")
    if information == nil and fallback == nil then
        fallback = load
    end
end

function Resolver.bind(value: Information)
    assert(type(value) == "table", "The completed Information aggregate must be a table.")
    assert(information == nil or information == value, "Information is already bound to a different aggregate.")
    information = value
    fallback = nil
    initialization = nil
end

function Resolver.failInitialization(problem: unknown)
    const state = assert(initialization, "Information initialization has not started.")
    assert(information == nil, "Completed Information initialization cannot fail.")
    state.Failed = true
    state.Failure = problem
    table.clear(state.Initializers)
    fallback = nil
end

function Resolver.get(): Information
    checkInitialization()
    const previous = pending
    if previous ~= nil then
        assert(previous.Owner ~= coroutine.running(), "Information cannot be read while its aggregate is initializing.")
        while not previous.Complete do
            checkInitialization()
            task.wait()
        end
        if not previous.Success then
            error(previous.Failure, 0)
        end
        return assert(previous.Result)
    end
    if information ~= nil then
        return information
    end
    const load = fallback
    assert(load ~= nil, "Information has not finished initializing.")

    const attempt: Load = {
        Complete = false,
        Failure = nil,
        Owner = coroutine.running(),
        Result = nil,
        Success = false
    }
    pending = attempt
    const success, result = pcall(function()
        const loaded = load()
        assert(
            information ~= nil and information == loaded,
            "The Information loader returned before initialization finished."
        )
        return information
    end)
    attempt.Success = success
    if success then
        attempt.Result = result
    else
        attempt.Failure = result
    end
    pending = nil
    attempt.Complete = true
    if not success then
        error(result, 0)
    end
    return assert(attempt.Result)
end

return Resolver
