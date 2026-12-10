local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Signal = require(Package.Utils.Signal)

local states = {} :: {
    [number]: {
        Scope: Fusion.Scope,
        State: Fusion.Value<number>,
        DepedentCount: number
    }
}

local function getSignal(externalScope: Fusion.Scope, name: string)
    local state = states[name]
    if not state then
        local scope = Fusion.scoped(Fusion)
        local signal = Signal.new()
        table.insert(scope, signal)

        state = {
            Scope = scope,
            Signal = signal,
            DepedentCount = 0
        }
        states[name] = state
    end

    state.DepedentCount += 1

    table.insert(externalScope, function()
        state.DepedentCount -= 1

        if state.DepedentCount <= 0 then
            state.Scope:doCleanup()
            states[name] = nil
        end
    end)
    return state.Signal
end

return function(scope: Fusion.Scope, name: string): Signal.Class
    return getSignal(scope, name)
end
