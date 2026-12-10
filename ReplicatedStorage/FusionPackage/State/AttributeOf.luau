local Fusion = require("@packages/Fusion")

local activeStates = {} :: {
    [Instance]: {
        [string]: {
            Scope: Fusion.Scope,
            State: Fusion.Computed<ColorSequence>,
            DependentCount: number
        }
    }
}

local function getState(externalScope: Fusion.Scope, instance: Instance, attributeName: string)
    local instanceStates = activeStates[instance]
    if not instanceStates then
        instanceStates = {}
        activeStates[instance] = instanceStates
    end

    local outputState = instanceStates[attributeName]
    if not outputState then
        local scope = Fusion.scoped(Fusion)
        local output = scope:Value(nil)

        output:set(instance:GetAttribute(attributeName))

        table.insert(
            scope,
            instance:GetAttributeChangedSignal(attributeName):Connect(function()
                output:set(instance:GetAttribute(attributeName))
            end)
        )
        table.insert(
            scope,
            instance.Destroying:Connect(function()
                output:set(nil)
            end)
        )

        outputState = {
            Scope = scope,
            State = output,
            DependentCount = 0
        }
        instanceStates[attributeName] = outputState
    end

    outputState.DependentCount += 1

    table.insert(externalScope, function()
        outputState.DependentCount -= 1

        if outputState.DependentCount <= 0 then
            outputState.Scope:doCleanup()
            instanceStates[attributeName] = nil

            if not next(instanceStates) then
                activeStates[instance] = nil
            end
        end
    end)
    return outputState.State
end

return function(scope: Fusion.Scope, input: Fusion.UsedAs<Instance?>, attributeName: Fusion.UsedAs<string?>)
    local output = scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)
        local attributeName = use(attributeName)

        if typeof(input) == "Instance" and type(attributeName) == "string" then
            return getState(scope, input, attributeName)
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        return use(use(output))
    end)
end
