local CollectionService = game:GetService("CollectionService")

local Fusion = require("@packages/Fusion")
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek

return function(scope: Fusion.Scope, input: Fusion.UsedAs<Instance?>, tagName: Fusion.UsedAs<string?>)
    local output = scope:Value(nil)
    local connections = {}
    table.insert(scope, connections)

    local function onInputChanged()
        for _, connection in connections do
            connection:Disconnect()
        end
        table.clear(connections)

        local input = peek(input)
        local tagName = peek(tagName)

        if typeof(input) == "Instance" and type(tagName) == "string" then
            output:set(input:HasTag(tagName))

            table.insert(
                connections,
                CollectionService:GetInstanceAddedSignal(tagName):Connect(function(tagged: Instance)
                    output:set(input:HasTag(tagName))
                end)
            )
            table.insert(
                connections,
                CollectionService:GetInstanceRemovedSignal(tagName):Connect(function(tagged: Instance)
                    output:set(input:HasTag(tagName))
                end)
            )
            table.insert(
                connections,
                input.Destroying:Connect(function()
                    output:set(nil)
                end)
            )
        else
            output:set(nil)
        end
    end

    if xtypeof(input) == "State" then
        table.insert(scope, scope:Observer(input):onBind(onInputChanged))
    else
        onInputChanged()
    end
    if xtypeof(tagName) == "State" then
        table.insert(scope, scope:Observer(tagName):onChange(onInputChanged))
    end

    return output
end
