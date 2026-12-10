local Fusion = require("@packages/Fusion")

local states = {} :: {
    [number]: {
        Scope: Fusion.Scope,
        State: Fusion.Value<number>,
        DepedentCount: number
    }
}

local function getState(externalScope: Fusion.Scope, name: string, defaultValue: any)
    local state = states[name]
    if not state then
        local scope = Fusion.scoped(Fusion)
        local value = scope:Value(defaultValue)

        state = {
            Scope = scope,
            State = value,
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
    return state.State
end

return function(scope: Fusion.Scope, name: string, defaultValue: any): Fusion.Value<number>
    return getState(scope, name, defaultValue)
end
