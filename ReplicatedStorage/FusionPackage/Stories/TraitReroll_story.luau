local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TraitReroll = require(Package.Components.Menu.TraitReroll),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

local function randomDictValue(dict: { [any]: any }): any
    local n = 0
    for _ in pairs(dict) do
        n += 1
    end
    if n == 0 then
        return nil
    end

    local target = math.random(1, n)
    local i = 0
    for k, v in pairs(dict) do
        i += 1
        if i == target then
            return k
        end
    end

    return nil
end

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local playerData = peek(Dependencies.PlayerData)
            local amount = scope:Value(100)

            playerData.Settings = {
                TraitFiltering = {
                    -- ["Divinity Unbound"] = true,
                }
            }
            playerData.UnitData["1"].Trait = nil
            playerData.ItemData.TraitReroll = {
                Amount = amount
            }

            local traits = Utils.Table.Keys(Dependencies.Information.Traits.TraitData)
            local traitHistory = {}
            for index, trait in traits do
                traitHistory[index] = { trait, os.time() - (index * 30) }
            end
            for _, unitData in playerData.UnitData do
                unitData.TraitHistory = traitHistory
            end
            Dependencies.SetUnitData(playerData.UnitData)

            scope:TraitReroll({
                UnitID = "1",
                Parent = target
            })
            scope:TooltipController({})

            scope:BindAction("RerollTrait", function(unitId: string, currentTrait: string)
                local unitData = playerData.UnitData[unitId]
                local traits = Dependencies.Information.Traits.TraitData

                unitData.Trait = randomDictValue(traits)
                unitData.TraitRollAmount = (unitData.TraitRollAmount or 0) + 1
                Dependencies.PlayerData:set(playerData)
                amount:set(peek(amount) - 1)

                return unitData.Trait
            end)
            scope:BindAction("ToggleTraitFilter", function(trait: string, newValue: boolean)
                playerData.Settings.TraitFiltering[trait] = newValue
                Dependencies.PlayerData:set(playerData)
            end)

            Actions.BindMockNode("UNIT_SWAP_TRAIT", function(unitId: string)
                local subTrait = Dependencies.Get({ "UnitData", unitId, "SubTrait" })
                local trait = Dependencies.Get({ "UnitData", unitId, "Trait" })

                Dependencies.ReconcileSet({ "UnitData", unitId, "Trait" }, subTrait)
                Dependencies.ReconcileSet({ "UnitData", unitId, "SubTrait" }, trait)
                return true
            end)
        end)
    )

    return function()
        scope:doCleanup()
    end
end
