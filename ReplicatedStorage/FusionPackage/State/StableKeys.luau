local Fusion = require("@packages/Fusion")

local function StableKeys(scope: Fusion.Scope, ...: Fusion.UsedAs<{ [any]: any }?>): Fusion.Computed<{ [any]: true }>
    local inputs = { ... }

    if #inputs <= 1 then
        local inputState = inputs[1]

        return scope:Computed(function(use, scope: typeof(scope))
            local inputState = use(inputState)
            local inputType = typeof(inputState)
            local output = {}

            if inputType == "table" then
                for key in inputState do
                    output[key] = true
                end
            end
            return output
        end)
    end
    return scope:Computed(function(use, scope: typeof(scope))
        local output = {}

        for _, inputState in inputs do
            local inputState = use(inputState)
            local inputType = typeof(inputState)

            if inputType == "table" then
                for key in inputState do
                    output[key] = true
                end
            end
        end
        return output
    end)
end

return StableKeys
