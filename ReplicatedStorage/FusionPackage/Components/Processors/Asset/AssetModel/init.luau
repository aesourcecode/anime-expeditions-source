local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")

return function(
    scope: Fusion.Scope,
    assetName: Fusion.UsedAs<string>,
    extraData: Fusion.UsedAs<{}>?,
    representation: Fusion.UsedAs<string>?
)
    local request = scope:Computed(function(use)
        return {
            Asset = use(assetName),
            Data = use(extraData),
            Representation = use(representation)
        }
    end)
    local result = scope:ComputedAsync(nil, function(use, scope: typeof(scope), token)
        local currentRequest = use(request)
        if not currentRequest.Asset then
            return
        end

        local loadedModel =
            Actions.GetAssetModel(currentRequest.Asset, currentRequest.Data or {}, nil, currentRequest.Representation)
        if not token.cancelled then
            return {
                Request = currentRequest,
                Model = loadedModel
            }
        end
    end)

    -- Async computations retain their previous value while loading. Never expose a
    -- different asset's model.
    return scope:Computed(function(use)
        local currentRequest = use(request)
        local currentResult = use(result)
        if currentResult and currentResult.Request == currentRequest then
            return currentResult.Model
        end
    end)
end
