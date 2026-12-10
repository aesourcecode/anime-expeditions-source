local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)

local productHandlers = {
    ["Premium Battlepass"] = function(player: Player, productName: string)
        return Nodes.SET_BATTLEPASS_PREMIUM_BY_PRODUCT:InvokeSelf(player, productName)
    end,
    ["Battlepass Levels"] = function(player: Player, productName: string)
        return Nodes.ADD_BATTLEPASS_LEVEL_BY_PRODUCT:InvokeSelf(player, productName)
    end,
    ["DisplayAllUnitsGamepass"] = function(player: Player, productName: string)
        return Nodes.REFRESH_UNIT_FOLLOWERS:InvokeSelf(player)
    end
}

local productCanPurchase = {
    ["Premium Battlepass"] = function(player: Player, productName: string)
        return Nodes.IS_PREMIUM_PRODUCT_ALLOWED:InvokeSelf(player, productName)
    end,
    ["Battlepass Levels"] = function(player: Player, productName: string)
        return Nodes.IS_LEVEL_SKIP_PRODUCT_ALLOWED:InvokeSelf(player, productName)
    end
}

local function handleProduct(player: Player, productName: string)
    local productInfo = Information.Products.List[productName] or {}
    local productHandler = productHandlers[productName] or productHandlers[productInfo.SubType]
    if not productHandler then
        return true
    end

    local success, result = pcall(productHandler, player, productName)
    if not success then
        warn(result)
        return
    end
    return success, result
end

local function canPurchaseProduct(player: Player, productName: string)
    local productInfo = Information.Products.List[productName] or {}
    local productHandler = productCanPurchase[productName] or productCanPurchase[productInfo.SubType]
    if not productHandler then
        return true
    end

    local success, result = pcall(productHandler, player, productName)
    if not success then
        warn(result)
        return
    end
    return success, result
end

-- Server
Nodes.PRODUCT_HANDLE_PURCHASE:IgnoreClient()
Nodes.PRODUCT_HANDLE_PURCHASE:Connect(handleProduct)

Nodes.PRODUCT_CAN_PURCHASE:IgnoreClient()
Nodes.PRODUCT_CAN_PURCHASE:Connect(canPurchaseProduct)
