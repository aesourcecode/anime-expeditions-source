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

local function getState(externalScope: Fusion.Scope, instance: Instance, childName: string, checkDescendants: boolean?)
    local instanceStates = activeStates[instance]
    if not instanceStates then
        instanceStates = {}
        activeStates[instance] = instanceStates
    end

    local checkDescendants = checkDescendants or false
    local stateKey = `{childName}{checkDescendants}`
    local outputState = instanceStates[stateKey]
    if not outputState then
        local scope = Fusion.scoped(Fusion)
        local output = scope:Value(nil)

        local function updateOutput()
            output:set(instance:FindFirstChild(childName, checkDescendants))
        end
        table.insert(scope, instance.ChildAdded:Connect(updateOutput))
        table.insert(scope, instance.ChildRemoved:Connect(updateOutput))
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

return function(scope: Fusion.Scope, input: Fusion.UsedAs<Instance?>, childName: any, checkDescendants: boolean?)
    local output = scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)
        local childName = use(childName)

        if typeof(input) == "Instance" and type(childName) == "string" then
            return getState(scope, input, childName, checkDescendants)
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        return use(use(output))
    end)
end
