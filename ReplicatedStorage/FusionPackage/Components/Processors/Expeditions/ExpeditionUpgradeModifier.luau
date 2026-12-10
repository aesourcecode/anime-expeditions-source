local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

type Properties = {
    Building: Fusion.UsedAs<string>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, modifiers: Fusion.UsedAs<{ string }>, stack: Fusion.UsedAs<boolean>?)
    local scope = innerScope(scope, Fusion, State)

    local upgrades = scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Upgrades")
    local ResearchTree = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree

    return scope:Computed(function(use)
        local upgrades = use(upgrades) or {}
        local modifiers = use(modifiers) or {}
        local stack = use(stack)
        local count = 0

        for upgradeKey, _ in upgrades do
            local upgradeInfo = ResearchTree:GetUpgradeInfo(upgradeKey) or {}
            if not upgradeInfo then
                continue
            end

            for _, modifierName in modifiers do
                local mod = upgradeInfo[modifierName]
                if not mod then
                    continue
                end

                count = stack and (count + mod) or math.max(count, mod)
            end
        end

        return count
    end)
end

export type State = typeof(processor())
return processor
