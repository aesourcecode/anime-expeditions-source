local Fusion = require("@packages/Fusion")

local function getComponents(source: Instance): { [string]: (scope: Fusion.Scope, ...any) -> Instance }
    local moduleScripts = source:QueryDescendants("ModuleScript")
    local output = {}

    for _, moduleScript in moduleScripts do
        local success, result = pcall(require, moduleScript)
        if success then
            output[moduleScript.Name] = result
        else
            warn(result)
        end
    end
    return output
end

return getComponents
