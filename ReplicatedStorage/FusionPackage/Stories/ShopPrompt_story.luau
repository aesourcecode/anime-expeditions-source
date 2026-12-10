local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ShopPrompt = require(Package.Components.Shop.ShopPrompt),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    peek(Dependencies.PlayerData).ItemData.RaidToken = {
        Amount = 500
    }
    peek(Dependencies.PlayerData).ItemData.SpiritCityToken = {
        Amount = 500
    }
    peek(Dependencies.PlayerData).ShopData = {
        PurchaseHistory = {
            RaidShop = {
                RaidShop2 = {
                    -- IchigoCyborgSkin = 1,
                }
            }
        }
    }

    local a = scope:ShopPrompt({
        DataKey = "RaidShop"
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
