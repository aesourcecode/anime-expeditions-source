local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ExpeditionShop = require(FusionPackage.Components.Expeditions.ExpeditionShop)
}

local scope = scoped(Fusion, State, Components)
local buildingData = scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Buildings", "ExpeditionShop")
local isShopUnlocked = scope:IsValid(buildingData, "table")

local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("ExpeditionShop", isEnabled)

scope:BindAction("ExpeditionShopPurchaseItem", function(...)
    local shopReplica = Nodes.GET_SHOP_REPLICA:InvokeSelf("ExpeditionShop")
    if shopReplica then
        shopReplica:FireServer("PurchaseItem", ...)
    end
end)

Nodes.EXPEDITION_OPEN_BUILDING_MENU:Connect(function(buildingName: string)
    if buildingName ~= "ExpeditionShop" or not peek(isShopUnlocked) then
        return
    end

    scope:ExpeditionShop({})
end)
