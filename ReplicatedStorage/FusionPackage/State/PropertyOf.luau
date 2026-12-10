local RunService = game:GetService("RunService")

local Fusion = require("@packages/Fusion")
local xtypeof = require("@packages/Fusion").xtypeof

local isRunning = RunService:IsRunning()

local function getProperty_unsafe(input: Instance, key: any)
    return input[key]
end

local activeStates = {} :: {
    [Instance]: {
        [string]: {
            Scope: Fusion.Scope,
            State: Fusion.Computed<ColorSequence>,
            DependentCount: number
        }
    }
}

local function getState(externalScope: Fusion.Scope, instance: Instance, propertyName: string)
    local instanceStates = activeStates[instance]
    if not instanceStates then
        instanceStates = {}
        activeStates[instance] = instanceStates
    end

    local outputState = instanceStates[propertyName]
    if not outputState then
        local scope = Fusion.scoped(Fusion)
        local output = scope:Value(nil)

        local isValidProperty, value = pcall(getProperty_unsafe, instance, propertyName)
        output:set(value)

        table.insert(
            scope,
            instance:GetPropertyChangedSignal(propertyName):Connect(function()
                local success, result = pcall(getProperty_unsafe, instance, propertyName)
                if success then
                    output:set(result)
                else
                    output:set(nil)
                end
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
        instanceStates[propertyName] = outputState
    end

    outputState.DependentCount += 1

    table.insert(externalScope, function()
        outputState.DependentCount -= 1

        if outputState.DependentCount <= 0 then
            outputState.Scope:doCleanup()
            instanceStates[propertyName] = nil

            if not next(instanceStates) then
                activeStates[instance] = nil
            end
        end
    end)
    return outputState.State
end

return function(scope: Fusion.Scope, input: Fusion.UsedAs<Instance?>, propertyName: string)
    local output = scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)
        local propertyName = use(propertyName)

        if
            (not isRunning and typeof(input) == "table" and xtypeof(input) ~= "State")
            or (typeof(input) == "Instance" and type(propertyName) == "string")
        then
            return getState(scope, input, propertyName)
        end
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        return use(use(output))
    end)
end
