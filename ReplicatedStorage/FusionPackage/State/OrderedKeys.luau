local Fusion = require("@packages/Fusion")

type Sorter = (a: any, b: any) -> boolean

local function OrderedKeys(
    scope: Fusion.Scope,
    inputState: Fusion.UsedAs<{ [any]: any }?>,
    sorter: Sorter?
): Fusion.Computed<{ [any]: true }>
    return scope:Computed(function(use, scope: typeof(scope))
        local inputState = use(inputState)
        local inputType = typeof(inputState)
        local output = {}

        if inputType == "table" then
            for key in inputState do
                table.insert(output, key)
            end
            table.sort(output, sorter)
        end
        return output
    end)
end

return OrderedKeys
