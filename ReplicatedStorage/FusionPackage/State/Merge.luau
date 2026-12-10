local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local merge = require(Package.Utils.merge)

type ValidInput = { [any]: any }

local function Merge(
    scope: Fusion.Scope,
    mergeTo: Fusion.UsedAs<ValidInput?>,
    mergeWith: Fusion.UsedAs<ValidInput?>
): Fusion.Computed<ValidInput>
    return scope:Computed(function(use, scope: typeof(scope))
        local mergeTo = use(mergeTo)
        local mergeWith = use(mergeWith)

        if type(mergeTo) ~= "table" then
            mergeTo = {}
        end
        if type(mergeWith) ~= "table" then
            mergeWith = nil
        end
        if mergeWith then
            return merge(mergeTo, mergeWith)
        end
        return mergeTo
    end)
end

return Merge
