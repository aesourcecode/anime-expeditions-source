--!nonstrict
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, input: Fusion.UsedAs<any>, checkType: string?): Fusion.Computed<any>
    return scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)
        if checkType then
            return typeof(input) == checkType
        end
        return input ~= nil
    end)
end
