--!nonstrict
local Fusion = require("@packages/Fusion")

local AcceptedTypes = {
    number = true,
    string = true
}

return function(scope: Fusion.Scope, inputA: Fusion.UsedAs<any>, inputB: Fusion.UsedAs<any>): Fusion.Computed<boolean>
    return scope:Computed(function(use, scope: typeof(scope))
        local inputA = use(inputA)
        local inputB = use(inputB)

        local typeA = type(inputA)
        local typeB = type(inputB)

        if AcceptedTypes[typeA] and AcceptedTypes[typeB] then
            return inputA > inputB
        end
        return false
    end)
end
