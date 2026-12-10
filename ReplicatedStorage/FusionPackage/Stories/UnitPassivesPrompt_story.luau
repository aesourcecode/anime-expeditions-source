local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    UnitPassivesPrompt = require(Package.Components.Prompts.UnitPassives),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitPassivesProcessor = require(Package.Components.Processors.Asset.UnitPassives),
    UnitAbilitiesProcessor = require(Package.Components.Processors.Asset.UnitAbilities)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local unitId = Dependencies.EquipEquipmentToUnit("KenpachiEVO", "KenpachiEquipment")
    local unitStates = scope:UnitProcessor({ ID = unitId })
    local unitPassives = scope:UnitPassivesProcessor({ UnitStates = unitStates, IgnoreUpgradeRequirements = true })
    local unitAbilities = scope:UnitAbilitiesProcessor({ UnitStates = unitStates, IgnoreUpgradeRequirements = true })

    table.insert(
        scope,
        task.spawn(function()
            scope:TooltipController({})
            scope:UnitPassivesPrompt({
                Passives = unitPassives,
                Abilities = unitAbilities,
                UnitStates = unitStates
            })
        end)
    )

    return function()
        scope:doCleanup()
    end
end
