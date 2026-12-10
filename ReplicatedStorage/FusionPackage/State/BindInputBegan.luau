local BindInput = require(script.Parent.BindInput)
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, inputName: string, callback: () -> ())
    BindInput(scope, inputName, function(isPressed: boolean)
        if not isPressed then
            return
        end
        callback()
    end)
end
