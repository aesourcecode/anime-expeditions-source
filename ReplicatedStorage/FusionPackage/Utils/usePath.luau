local Fusion = require("@packages/Fusion")

local function usePath(use, state: Fusion.Value<any>, path: { any })
    local value = use(state)
    local pathLength = #path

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

return usePath
