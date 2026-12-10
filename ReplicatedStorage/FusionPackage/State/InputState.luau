local BindInput = require(script.Parent.BindInput)
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, inputName: string)
    local output = scope:Value(false)

    BindInput(scope, inputName, function(isPressed: boolean)
        output:set(isPressed)
    end)

    return output
end
