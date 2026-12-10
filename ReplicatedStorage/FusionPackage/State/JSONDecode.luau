local HttpService = game:GetService("HttpService")
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, encoded: Fusion.UsedAs<string>): Fusion.Computed<{}?>
    return scope:Computed(function(use, scope: typeof(scope))
        local encoded = use(encoded)
        if type(encoded) == "string" then
            local success, result = pcall(HttpService.JSONDecode, HttpService, encoded)
            if success then
                return result
            end
        end
    end)
end
