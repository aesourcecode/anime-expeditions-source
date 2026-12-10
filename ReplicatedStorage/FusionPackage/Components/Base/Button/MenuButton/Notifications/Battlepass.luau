local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    DataKey: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    DataKey = Dependencies.Information.Battlepass.CurrentSeason
}

return function(scope: Fusion.Scope, button: Fusion.Value<GuiObject?>, props: Properties?)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props or {})

    local battlepassData = scope:KeyOf(Dependencies.PlayerData, "BattlepassData", props.DataKey)

    return scope:Computed(function(use, scope: typeof(scope))
        local battlepassData = use(battlepassData) or {}
        local level = battlepassData.Level or 0
        local claimedRewards = battlepassData.Claimed or {}
        local isPremium = battlepassData.Premium
        local toCheck = { "Free" }

        if isPremium then
            table.insert(toCheck, "Premium")
        end

        if level > 0 then
            for _, key in toCheck do
                local claimed = claimedRewards[key] or {}
                for index = 1, level do
                    if not claimed[tostring(index)] then
                        return true
                    end
                end
            end
        end
        return false
    end)
end
