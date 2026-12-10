local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    QuickOpenLootbox = require(Package.Components.Menu.QuickOpenLootbox),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local playerData = peek(Dependencies.PlayerData)
            local amount = scope:Value(100)

            playerData.ItemData.ExpeditionGeode = {
                Amount = amount
            }

            scope:QuickOpenLootbox({
                Asset = "SummerCapsule",
                -- Assets = {"ExpeditionGeode", "ExpeditionGeodeT2"},
                Parent = target
            })
            scope:TooltipController({})

            scope:BindAction("QuickOpenLootbox", function()
                amount:set(peek(amount) - 1)

                local pool = Dependencies.Information:GetAsset("ExpeditionGeode").Rewards
                local reward = pool[math.random(1, #pool)]
                return { reward }
            end)

            Actions.BindMockNode(
                "CHANGE_LOOTBOX_AUTOSELL_SETTING",
                function(lootbox: string, asset: string, isShiny: boolean, newValue: boolean)
                    local key = if isShiny then `{asset}_Shiny` else asset
                    Dependencies.ReconcileSet({ "Settings", "LootboxAutoSell", lootbox, key }, newValue)
                end
            )
        end)
    )

    return function()
        scope:doCleanup()
    end
end
