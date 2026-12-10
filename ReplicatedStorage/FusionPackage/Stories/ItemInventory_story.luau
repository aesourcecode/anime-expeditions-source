local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ItemInventory = require(Package.Components.Menu.ItemInventory),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    for itemName in Dependencies.Information.Items do
        playerData.ItemData[itemName] = {
            Amount = 1
        }
    end
    playerData.ItemData.EquipmentTome = {
        Amount = 1,
        Equipment = Dependencies.Information.Equipment:RollRandomEquipment("Kunai")
    }

    -- MockPlayerData only has TestSkin, which isn't a synced skin, so the grid filtered
    -- every entry out
    playerData.SkinData = {}
    for skinName in Dependencies.Information.Skins do
        playerData.SkinData[skinName] = {
            Asset = skinName
        }
    end
    Dependencies.PlayerData:set(playerData)

    Shared.UINavigation:set("FeedUnit")

    scope:ItemInventory({
        Selection = "FoodItem1",
        Category = "Item",
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
