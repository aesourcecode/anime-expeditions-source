local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ShopPrompt = require(FusionPackage.Components.Shop.ShopPrompt)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local viewParameters = {}
local promptScope

scope:Observer(isEnabled):onChange(function()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    if peek(isEnabled) then
        promptScope = scope:ShopPrompt(viewParameters)

        table.insert(promptScope, function()
            viewParameters = {}
            promptScope = nil
            isEnabled:set(false)
        end)
    end
end)

-- Actions
local function purchaseItem(dataKey: string, shopKey: string, itemIndex: number, amount: number?): boolean?
    local shopReplica: ReplicaClient.Replica? = Nodes.GET_SHOP_REPLICA:InvokeSelf(dataKey)
    if not shopReplica then
        return
    end

    local replicaId = shopReplica.Id
    local requestSignal = Nodes[`SHOP_NODE_{replicaId}`]:Request("PurchaseItem", shopKey, itemIndex, amount)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end
local function refreshShop(dataKey: string, shopKey: string)
    local shopReplica: ReplicaClient.Replica? = Nodes.GET_SHOP_REPLICA:InvokeSelf(dataKey)
    if shopReplica then
        shopReplica:FireServer("Refresh", shopKey)
    end
end

local function closeShop()
    isEnabled:set(false)
end

local function viewShop(shopParameters: { any }, closeCurrentMenu: boolean?)
    closeShop()
    viewParameters = shopParameters or {}
    isEnabled:set(true)

    if closeCurrentMenu then
        Nodes.CLOSE_ALL_MENUS:FireSelf()
    end
end

scope:BindAction("ViewShop", viewShop)
scope:BindAction("CloseShop", closeShop)
scope:BindAction("ShopPurchaseItem", purchaseItem)
scope:BindAction("ShopRefresh", refreshShop)

Nodes.VIEW_SHOP:Connect(viewShop)
Nodes.CLOSE_SHOP:Connect(closeShop)

Nodes.TOGGLE_MENU:Connect(function(menuName: string)
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end
end)
