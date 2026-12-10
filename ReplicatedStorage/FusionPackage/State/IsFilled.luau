local Fusion = require("@packages/Fusion")

type ValidInput = { [any]: any }

local function IsFilled(scope: Fusion.Scope, inputState: Fusion.UsedAs<ValidInput?>): Fusion.Computed<boolean>
    return scope:Computed(function(use, scope: typeof(scope))
        local inputState = use(inputState)
        local inputType = typeof(inputState)

        if inputType == "table" then
            return next(inputState) ~= nil
        end
        return false
    end)
end

return IsFilled
