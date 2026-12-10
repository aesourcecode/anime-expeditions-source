--[[

Bootstrap

Composes Network without importing its public module or Registry. Only a completed
aggregate is shared. Independent callers wait for the same success or original failure.
The provider must return the canonical Registry singleton for this module's lifetime.

--]]

export type Aggregate<T> = {
    BufferEncoder: typeof(require("./BufferEncoder")),
    Comm: typeof(require("./Comm")),
    Registry: T
}

const Bootstrap = {}
const waiters: { thread } = {}
local completed: unknown = nil
local failure: unknown = nil
local initializer: thread? = nil
local state: "idle" | "pending" | "ready" | "failed" = "idle"

const function wakeWaiters()
    const pending = table.clone(waiters)
    table.clear(waiters)
    for _, waiter in pending do
        task.spawn(waiter)
    end
end

function Bootstrap.load<T>(registryProvider: () -> T): Aggregate<T>
    assert(type(registryProvider) == "function", "Network requires a Registry provider.")

    if state == "pending" then
        -- This detects direct recursion only. Native ModuleScript dependencies can run in
        -- separate coroutines, so this is not general dependency-cycle detection.
        assert(initializer ~= coroutine.running(), "Network bootstrap cannot load itself while initializing.")
        table.insert(waiters, coroutine.running())
        coroutine.yield()
    elseif state == "idle" then
        state = "pending"
        initializer = coroutine.running()
        const ok, result = pcall(function()
            script.Parent:WaitForChild("Comm")
            const Comm = require("./Comm")
            const Registry = registryProvider()
            script.Parent:WaitForChild("BufferEncoder")
            const BufferEncoder = require("./BufferEncoder")
            return {
                BufferEncoder = BufferEncoder,
                Comm = Comm,
                Registry = Registry
            }
        end)
        initializer = nil
        if ok then
            completed = result
            state = "ready"
        else
            failure = result
            state = "failed"
        end
        wakeWaiters()
    end

    if state == "failed" then
        error(failure, 0)
    end

    -- The cache erases only the provider's generic Registry type. Comm and BufferEncoder
    -- retain their implementation-derived types, and no partial aggregate is stored.
    return completed :: Aggregate<T>
end

return Bootstrap
