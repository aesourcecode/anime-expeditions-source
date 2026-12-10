local Fusion = require("@packages/Fusion")
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek
local doCleanup = Fusion.doCleanup

return function(scope: Fusion.Scope, input: Fusion.UsedAs<Instance?>)
    local output = scope:Value({})
    local currentScope

    local function updateOutput()
        local input: Instance = peek(input)
        local isValidInput = typeof(input) == "Instance"

        if isValidInput then
            output:set(input:GetChildren())
        else
            output:set({})
        end
    end

    local function onInputChanged()
        if currentScope then
            pcall(doCleanup, currentScope)
        end

        local input: Instance = peek(input)
        local isValidInput = typeof(input) == "Instance"

        if isValidInput then
            currentScope = scope:innerScope()

            updateOutput()
            table.insert(currentScope, input.ChildAdded:Connect(updateOutput))
            table.insert(currentScope, input.ChildRemoved:Connect(updateOutput))
        else
            output:set({})
            currentScope = nil
        end
    end

    if xtypeof(input) == "State" then
        table.insert(scope, scope:Observer(input):onBind(onInputChanged))
    else
        onInputChanged()
    end

    return output
end
