local Fusion = require("@packages/Fusion")

local function Output<T>(
    scope: Fusion.Scope,
    processor: Fusion.UsedAs<(...any) -> T>,
    ...: Fusion.UsedAs<any>
): Fusion.Computed<T>
    local args = { ... }

    return scope:Computed(function(use, scope: typeof(scope))
        local processor = use(processor)
        local usedArgs = {}

        for index, arg in args do
            usedArgs[index] = use(arg)
        end

        local success, result = pcall(processor, table.unpack(usedArgs))
        if success then
            return result
        end
    end)
end

return Output
