--!nonstrict
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, input: Fusion.UsedAs<any>, ...: Fusion.UsedAs<any>?): Fusion.Computed<any>
    local values = { ... }
    local count = math.max(#values, 1)

    if count == 1 then
        local toCompare = values[1]

        return scope:Computed(function(use, scope: typeof(scope))
            return use(input) == use(toCompare)
        end)
    end
    return scope:Computed(function(use, scope: typeof(scope))
        local input = use(input)

        for index = 1, count do
            local value = values[index]

            if input ~= use(value) then
                return false
            end
        end
        return true
    end)
end
