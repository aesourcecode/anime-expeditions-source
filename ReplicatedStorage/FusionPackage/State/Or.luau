local Fusion = require("@packages/Fusion")

local function Or(scope: Fusion.Scope, ...: Fusion.UsedAs<boolean>): Fusion.Computed<boolean>
    local args = { ... }

    return scope:Computed(function(use, scope: typeof(scope))
        for _, state in args do
            if use(state) then
                return true
            end
        end
        return false
    end)
end

return Or
