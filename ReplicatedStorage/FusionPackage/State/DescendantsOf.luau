local Fusion = require("@packages/Fusion")

const DEFAULT_QUERY = false

local activeStates = {} :: {
    [Instance]: {
        [string]: {
            Scope: Fusion.Scope,
            State: Fusion.Computed<ColorSequence>,
            DependentCount: number
        }
    }
}

local function getState(externalScope: Fusion.Scope, instance: Instance, query: string?)
    local query = query or DEFAULT_QUERY
    local instanceStates = activeStates[instance]
    if not instanceStates then
        instanceStates = {}
        activeStates[instance] = instanceStates
    end

    local stateKey = query
    local outputState = instanceStates[stateKey]
    if not outputState then
        local scope = Fusion.scoped(Fusion)
        local output = scope:Value(nil)

        local function updateOutput()
            local result = if query then instance:QueryDescendants(query) else instance:GetDescendants()
            table.sort(result, function(a, b)
                return a:GetFullName() > b:GetFullName()
            end)
            output:set(result)
        end
        table.insert(scope, instance.DescendantAdded:Connect(updateOutput))
        table.insert(scope, instance.DescendantRemoving:Connect(updateOutput))
        updateOutput()

        outputState = {
            Scope = scope,
            State = output,
            DependentCount = 0
        }
        instanceStates[stateKey] = outputState
    end

    outputState.DependentCount += 1

    table.insert(externalScope, function()
        outputState.DependentCount -= 1

        if outputState.DependentCount <= 0 then
            outputState.Scope:doCleanup()
            instanceStates[stateKey] = nil

            if not next(instanceStates) then
                activeStates[instance] = nil
            end
        end
    end)
    return outputState.State
end

return function(
    scope: Fusion.Scope,
    input: Fusion.UsedAs<Instance?>,
    query: Fusion.UsedAs<string>?,
    returnFirst: boolean?
)
    local output = scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)
        local query = use(query)

        if typeof(input) == "Instance" then
            return getState(scope, input, query)
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local output = use(use(output))

        if returnFirst then
            return output and output[1]
        end
        return output
    end)
end
