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

local function getState(externalScope: Fusion.Scope, instance: Instance, className: string)
    local instanceStates = activeStates[instance]
    if not instanceStates then
        instanceStates = {}
        activeStates[instance] = instanceStates
    end

    local outputState = instanceStates[className]
    if not outputState then
        local scope = Fusion.scoped(Fusion)
        local output = scope:Value(nil)

        local function updateOutput()
            output:set(instance:FindFirstChildOfClass(className))
        end
        table.insert(scope, instance.ChildAdded:Connect(updateOutput))
        table.insert(scope, instance.ChildRemoved:Connect(updateOutput))
        updateOutput()

        outputState = {
            Scope = scope,
            State = output,
            DependentCount = 0
        }
        instanceStates[className] = outputState
    end

    outputState.DependentCount += 1

    table.insert(externalScope, function()
        outputState.DependentCount -= 1

        if outputState.DependentCount <= 0 then
            outputState.Scope:doCleanup()
            instanceStates[className] = nil

            if not next(instanceStates) then
                activeStates[instance] = nil
            end
        end
    end)
    return outputState.State
end

return function(scope: Fusion.Scope, input: Fusion.UsedAs<Instance?>, className: any)
    local output = scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)
        local className = use(className)

        if typeof(input) == "Instance" and type(className) == "string" then
            return getState(scope, input, className)
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        return use(use(output))
    end)
end
