--!nonstrict
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, input: Fusion.UsedAs<any>): Fusion.Computed<string?>
    return scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)
        return tostring(input)
    end)
end
