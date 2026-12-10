local ServerScriptService = game:GetService("ServerScriptService")

local GameShopClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GameShopClass)
local ForgeEffects = require(script.Parent.ForgeEffects)

local ForgeShop = setmetatable({}, GameShopClass)
ForgeShop.__index = ForgeShop

function ForgeShop.new(gameClass, player)
    local self = setmetatable(
        GameShopClass.new({
            Player = player,
            GameClass = gameClass,
            DataKey = `SoulFurnaceForge_{gameClass.GameID}_{player.UserId}`,
            Shops = {},
            Replicates = true,
            DisableReplication = true
        }),
        ForgeShop
    )
    self.AttemptState = gameClass.SoulFurnaceState
    self:Refresh()
    return self
end

-- Recipes are fixed per attempt, so only availability can change. Replicate only when it
-- does.
function ForgeShop.Refresh(self)
    local config = self.AttemptState.Config
    local items = self.ForgeItems
    local changed = items == nil
    if not items then
        items = {}
        for index, recipeId in config.RecipeOrder do
            local recipe = config.Recipes[recipeId]
            local asset = ForgeEffects.GetRecipeAsset(recipeId, recipe)
            items[index] = {
                Name = asset,
                Asset = asset,
                Icon = ForgeEffects.GetRecipeIcon(recipeId, recipe),
                RecipeId = recipeId,
                Category = recipe.Category,
                Target = recipe.Target,
                Data = if recipe.Trait then { Asset = asset, Trait = recipe.Trait, Rarity = "Mythic" } else nil,
                DisplayName = recipe.Name,
                Price = recipe.Cost,
                Currency = "HalloweenSouls",
                Duration = recipe.Duration,
                RequiredHeat = recipe.RequiredHeat,
                Repeatable = if recipe.Repeatable == nil then true else recipe.Repeatable
            }
        end
        self.ForgeItems = items
    end
    for index, recipeId in config.RecipeOrder do
        local available, reason = self.GameClass:GetSoulFurnaceForgeAvailability(self.Player, recipeId)
        local item = items[index]
        if item.Available ~= available or item.DisabledReason ~= reason then
            item.Available = available
            item.DisabledReason = reason
            changed = true
        end
    end
    if not changed then
        return
    end
    self:SetShop("Forge", {
        Name = "Soul Furnace Smelt",
        Currency = "HalloweenSouls",
        -- Souls are a match currency, so the shop UI reads the balance from
        -- GamePlayerState.SoulFurnace.Souls.
        CurrencyPaths = { HalloweenSouls = { "SoulFurnace", "Souls" } },
        Items = items
    })
end

-- Reuse the normal shop transport and replica, but keep the debit, delayed effect, refund
-- and validation in one authoritative forge transaction.
function ForgeShop.PurchaseItem(self, player, shopKey, itemIndex, amount)
    if player ~= self.Player or self.GameClass.SoulFurnaceState ~= self.AttemptState then
        return false, "NotParticipant"
    end
    if shopKey ~= "Forge" or type(itemIndex) ~= "number" or itemIndex % 1 ~= 0 then
        return false, "InvalidRecipe"
    end
    if amount ~= nil and amount ~= 1 then
        return false, "InvalidAmount"
    end
    local recipeId = self.AttemptState.Config.RecipeOrder[itemIndex]
    if not recipeId then
        return false, "InvalidRecipe"
    end
    return self.GameClass:Request_SoulFurnaceForge(player, recipeId)
end

function ForgeShop.HandlePlayerRequest(self, player, requestName, ...)
    if requestName ~= "PurchaseItem" then
        return false, "InvalidRequest"
    end
    return self:PurchaseItem(player, ...)
end

return ForgeShop
