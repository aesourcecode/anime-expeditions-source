--!nonstrict
local Fusion = require("@packages/Fusion")
local xtypeof = require("@packages/Fusion").xtypeof

return function(scope: Fusion.Scope, input: Fusion.UsedAs<any>): Fusion.Computed<any>
    return scope:Computed(function(use, scope: typeof(scope))
        local output = input

        if xtypeof(output) == "State" then
            repeat
                output = use(output)
            until xtypeof(output) ~= "State"
        end
        return output
    end)
end
