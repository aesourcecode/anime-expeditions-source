local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    ExpeditionBuilding = require(Package.Components.Expeditions.ExpeditionBuilding)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.CreateMockShop("ExpeditionShop", "Shop")

    local playerData = peek(Dependencies.PlayerData)
    playerData.ExpeditionData = {
        Projects = {
            Project1 = {
                Active = true
            }
        },
        Buildings = {
            ExpeditionShop = {}
        },
        Upgrades = {
            IncreasedRewards1 = true,
            IncreasedRewards2 = true,
            IncreasedRewards3 = true,
            IncreasedRewards4 = true,
            IncreasedRewards5 = true,
            IncreasedRewards6 = true,
            IncreasedRewards7 = true,
            IncreasedRewards8 = true,
            IncreasedRewards9 = true
        }
    }

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:ExpeditionBuilding({
                Building = "ExpeditionShop"
            })
        }
    }

    scope:TooltipController({})

    scope:BindAction("ExpeditionShopPurchaseItem", function(index)
        local information = peek(Dependencies.Information)
        information.Shops.ExpeditionShop.Shop.Items[index].Stock -= 1
        Dependencies.Information:set(information)
    end)

    return function()
        scope:doCleanup()
    end
end
