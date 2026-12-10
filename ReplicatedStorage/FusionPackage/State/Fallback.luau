local Fusion = require("@packages/Fusion")

local function Fallback<T>(scope: Fusion.Scope, inputState: Fusion.UsedAs<T?>, ...: Fusion.UsedAs<T>): Fusion.Computed<T>
    local fallbackValues = { ... }

    if #fallbackValues <= 1 then
        local fallbackValue = fallbackValues[1]

        return scope:Computed(function(use, scope: typeof(scope))
            local input = use(inputState)
            if input ~= nil then
                return input
            end
            return use(fallbackValue)
        end)
    end
    return scope:Computed(function(use, scope: typeof(scope))
        local input = use(inputState)
        if input ~= nil then
            return input
        end
        for _, fallback in fallbackValues do
            local value = use(fallback)
            if value ~= nil then
                return value
            end
        end
    end)
end

return Fallback
