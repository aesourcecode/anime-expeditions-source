local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope, assetName: Fusion.UsedAs<string>, extraData: Fusion.UsedAs<{}>?)
    return scope:ComputedAsync(nil, function(use, scope: typeof(scope), token)
        local assetName = use(assetName)
        if not assetName then
            return
        end

        local extraData = use(extraData) or {}
        local loadedFolder = Actions.GetAsset(assetName, extraData)

        if not token.cancelled then
            return loadedFolder
        end
    end)
end
