local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ExpeditionBuilding = require(FusionPackage.Components.Expeditions.ExpeditionBuilding)
}

local scope = scoped(Fusion, State, Components)
local interactedBuilding = scope:GetState("ExpeditionBuilding")
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("ExpeditionBuilding", isEnabled)

scope:ScreenGui({
    Name = "ExpeditionBuilding",
    DisplayOrder = 10,

    [Children] = {
        scope:Computed(function(use, scope: typeof(scope))
            if use(isEnabled) then
                return scope:ExpeditionBuilding({
                    Building = interactedBuilding,
                    OnClose = function()
                        Actions.ToggleMenu("ExpeditionBuilding", false)
                    end
                })
            end
        end)
    }
})
scope:Observer(isEnabled):onChange(function()
    if not peek(isEnabled) then
        interactedBuilding:set(nil)
    end
end)

scope:BindAction("ExpeditionBuilding_Construct", function(...)
    Nodes.EXPEDITION_BUILDING_CONSTRUCT:FireServer(...)
end)
scope:BindAction("ExpeditionBuilding_Upgrade", function(...)
    Nodes.EXPEDITION_BUILDING_UPGRADE:FireServer(...)
end)

-- Resource Buildings
scope:BindAction("ExpeditionBuilding_AddFuel", function(...)
    Nodes.EXPEDITION_BUILDING_ADD_FUEL:FireServer(...)
end)
scope:BindAction("ExpeditionBuilding_ClaimRewards", function(...)
    Nodes.EXPEDITION_BUILDING_COLLECT:FireServer(...)
end)

-- Training Grounds
scope:BindAction("ExpeditionBuilding_SendUnit", function(...)
    Nodes.TRAININGGROUNDS_SEND_UNIT:FireServer(...)
end)
scope:BindAction("ExpeditionBuilding_RemoveUnit", function(...)
    Nodes.TRAININGGROUNDS_REMOVE_UNIT:FireServer(...)
end)

-- Armory
scope:BindAction("ExpeditionBuilding_RerollEquipment", function(...)
    Nodes.ARMORY_REROLL_EQUIPMENT:FireServer(...)
end)
scope:BindAction("ExpeditionBuilding_ForgeEquipment", function(...)
    Nodes.ARMORY_FORGE_EQUIPMENT:FireServer(...)
end)
scope:BindAction("ExpeditionBuilding_ScrapEquipment", function(...)
    local requestSignal = Nodes.ARMORY_SCRAP_EQUIPMENT:Request(...)
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)
scope:BindAction("ToggleEquipmentStatFilter", function(...)
    Nodes.CLIENT_TOGGLE_EQUIPMENT_STAT_FILTER:FireServer(...)
end)
scope:BindAction("ClearEquipmentFilters", function(...)
    Nodes.CLIENT_CLEAR_EQUIPMENT_STAT_FILTERS:FireServer(...)
end)

-- Research Lab
scope:BindAction("ExpeditionBuilding_ActivateProject", function(...)
    Nodes.RESEARCHLAB_ACTIVATE_PROJECT:FireServer(...)
end)

-- Expedition Shop
scope:BindAction("ExpeditionShopPurchaseItem", function(...)
    local shopReplica = Nodes.GET_SHOP_REPLICA:InvokeSelf("ExpeditionShop")
    if shopReplica then
        shopReplica:FireServer("PurchaseItem", ...)
    end
end)

-- Quest Board
scope:BindAction("ExpeditionBuilding_ClaimMilestoneReward", function(...)
    Nodes.QUESTBOARD_CLAIM_MILESTONE:FireServer(...)
end)
scope:BindAction("ExpeditionBuilding_ClaimAllMilestoneRewards", function(...)
    Nodes.QUESTBOARD_CLAIM_ALL_MILESTONES:FireServer(...)
end)

scope:BindAction("ExpeditionBuilding_RerollQuest", function(...)
    Nodes.QUESTBOARD_REROLL_QUEST:FireServer(...)
end)

scope:BindAction("ViewExpeditionBuilding", function(buildingName: string)
    interactedBuilding:set(buildingName)
    Actions.ToggleMenu("ExpeditionBuilding", true)
end)

Nodes.EXPEDITION_OPEN_BUILDING_MENU:Connect(function(buildingName: string)
    if peek(interactedBuilding) == buildingName then
        interactedBuilding:set(nil)
        Actions.ToggleMenu("ExpeditionBuilding", false)
    else
        interactedBuilding:set(buildingName)
        Actions.ToggleMenu("ExpeditionBuilding", true)
    end
end)
