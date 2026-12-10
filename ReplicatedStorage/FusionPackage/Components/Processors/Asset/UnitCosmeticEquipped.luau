local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local function processor(scope: Fusion.Scope, unitId: Fusion.UsedAs<string?>)
    local scope = innerScope(scope, Fusion, State)

    local cosmeticData = scope:Freeze(scope:KeyOf(Dependencies.PlayerData, "CosmeticData"))

    return scope:Computed(function(use, scope: typeof(scope))
        local unitId = use(unitId)
        if not unitId then
            return
        end

        local cosmeticData = use(cosmeticData) or {}
        for cosmeticType, equippedId in cosmeticData do
            if equippedId == unitId then
                return true
            end
        end
        return false
    end)
end

return processor
