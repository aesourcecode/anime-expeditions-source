local Fusion = require("@packages/Fusion")

local function usePath(use, state: Fusion.Value<any>, path: { any })
    local value = use(state)
    local pathLength = #path

    if pathLength > 0 then
        for index, key in path do
            local nextValue = value[key]
            if index >= pathLength then
                return nextValue
            end

            local rawNextValue = use(nextValue)
            if type(rawNextValue) == "table" then
                value = rawNextValue
            else
                return
            end
        end
    end
    return value
end

local function deepUse(use, state: Fusion.Value<any>, ...)
    local usedState = usePath(use, state, { ... })

    if type(usedState) == "table" and usedState ~= state then
        local output = {}

        for key, value in usedState do
            output[key] = deepUse(use, value)
        end
        return output
    end
    return usedState
end

return deepUse
