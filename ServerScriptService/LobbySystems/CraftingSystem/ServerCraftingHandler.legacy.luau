local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Crafting = require(ReplicatedStorage.Shared.Information.Crafting)
local EquipmentTransfer = require(script.Parent.EquipmentTransfer)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

local function consumeRecipe(player: Player, recipe: Types.Recipe, craftAmount: number?): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    local craftAmount = craftAmount or 1
    local source: Types.RewardSource = { SourceType = "Crafting" }

    local ok, err = pcall(function()
        if not playerClass:HasRecipe(recipe, craftAmount) then
            error("Does not have recipe items to consume")
        end

        if not playerClass:TryRemoveRequirements(recipe.Requirements, craftAmount, source) then
            error("Can not craft")
        end
    end)

    if not ok then
        warn("CONSUME ERROR: ", err)
        return false
    end
    return true
end

local function craftCustomRecipe(
    player: Player,
    resultAsset: string,
    recipe: Types.Recipe,
    craftAmount: number?,
    sourceEquipmentId: string?
)
    local craftAmount = craftAmount or 1
    assert(Utils:VerifyNumber(craftAmount, 1, 1e6, true), `{player.Name} sent an invalid craftAmount {craftAmount}`)
    assert(recipe, `{player.Name} sent an invalid recipe {recipe}`)

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end

    if recipe.EquipmentTransfer then
        assert(craftAmount == 1, "Select one equipment instance per craft")
        local result, message = EquipmentTransfer.Craft(playerClass, resultAsset, recipe, sourceEquipmentId)
        if not result then
            playerClass:SendWarning(message or "Unable to craft this equipment")
            return false
        end

        local grantedId = result[1]
        local grantedData = grantedId and playerClass:GetEquipmentData(grantedId)
        if grantedData then
            playerClass:PromptObtainedRewardSlots({ { Asset = resultAsset, Amount = 1, Data = grantedData } })
        end
        playerClass:IncrementQuestObjective("CraftAsset", 1, {
            AssetName = resultAsset,
            CraftingStation = recipe.Station
        })
        return result
    end

    local recipeAmount = recipe.Amount or 1
    local canReceive = playerClass:CanReceiveAsset(resultAsset, recipeAmount * craftAmount)

    if not canReceive then
        playerClass:SendWarning(`Unable to exceed inventory limit!`)
        return false
    end

    if consumeRecipe(player, recipe, craftAmount) then
        local result, grantedData = playerClass:AddReward(resultAsset, recipeAmount * craftAmount)
        if Information:GetAssetType(resultAsset) == "Portal" and grantedData and #grantedData > 0 then
            local displayedRewards = {}
            for _, portalData in grantedData do
                table.insert(displayedRewards, { Asset = portalData.Asset, Amount = 1, Data = portalData })
            end
            playerClass:PromptObtainedRewardSlots(displayedRewards)
        end
        playerClass:IncrementQuestObjective("CraftAsset", craftAmount, {
            AssetName = resultAsset,
            CraftingStation = recipe.Station
        })
        return result
    end
end

local function craftRecipe(
    player: Player,
    station: Crafting.CraftingStation,
    resultAsset: string,
    recipeIndex: number,
    craftAmount: number,
    sourceEquipmentId: string?
)
    local recipe = Information.Crafting:GetRecipe(resultAsset, recipeIndex, station)
    assert(recipe, `{player.Name} sent an invalid recipe {resultAsset} {recipeIndex}`)
    return craftCustomRecipe(player, resultAsset, recipe, craftAmount, sourceEquipmentId)
end

-- Restrict REQUEST_CRAFT_CRAFTING_RECIPE to "Crafting" station only
local function craftCraftingRecipe(
    player: Player,
    resultAsset: string,
    recipeIndex: number,
    craftAmount: number,
    sourceEquipmentId: string?
)
    return craftRecipe(player, "Crafting", resultAsset, recipeIndex, craftAmount, sourceEquipmentId)
end

-- Server
Nodes.CONSUME_RECIPE:IgnoreClient()
Nodes.CONSUME_RECIPE:Connect(consumeRecipe)

Nodes.CRAFT_RECIPE:IgnoreClient()
Nodes.CRAFT_RECIPE:Connect(craftRecipe)

Nodes.CRAFT_CUSTOM_RECIPE:IgnoreClient()
Nodes.CRAFT_CUSTOM_RECIPE:Connect(craftCustomRecipe)

-- Server/Client
Nodes.REQUEST_CRAFT_CRAFTING_RECIPE:Connect(craftCraftingRecipe)
