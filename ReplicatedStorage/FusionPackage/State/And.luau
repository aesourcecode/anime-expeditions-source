local Fusion = require("@packages/Fusion")

local function And(scope: Fusion.Scope, ...: Fusion.UsedAs<boolean>): Fusion.Computed<boolean>
    local args = { ... }
    local count = #args

    if count <= 1 then
        return scope:Computed(function(use, scope: typeof(scope))
            for _, state in args do
                if not use(state) then
                    return false
                end
            end
            return true
        end)
    end
    return scope:Computed(function(use, scope: typeof(scope))
        for _, state in args do
            if not use(state) then
                return false
            end
        end
        return true
    end)
end

return And
