local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Constants = require(FusionPackage:WaitForChild("Constants"))
local FusionActions = require(FusionPackage:WaitForChild("Actions"))
local Information = require(Shared:WaitForChild("Information"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local ReplicaUtils = require(Shared:WaitForChild("ReplicaUtils"))
Information:WaitForSync()

local INTERACT_TAG = "InteractSystem"
local maid = Maid.new()

local systemSetups = {
    Dialogue = function(instance: Instance, maid: Maid.Class)
        maid:GiveTask(task.spawn(function()
            local dialogue = require(instance:WaitForChild("Dialogue"))
            local actionText = dialogue.ActionText or "Speak"

            instance:SetAttribute("ActionText", actionText)
            instance:SetAttribute("ObjectText", dialogue.Name or "???")
            instance:SetAttribute("Gradient", dialogue.Gradient)

            maid:GiveTask(Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(instance, function()
                Nodes.PROMPT_DIALOGUE:FireSelf(dialogue)
            end))
        end))
    end,
    Gamemode = function(instance: Instance, maid: Maid.Class)
        local gamemode = instance:GetAttribute("Gamemode")
        local gamemodeInfo = Information.Gamemodes[gamemode] or {}

        -- Quick temp hide future update gamemodes
        local update = gamemodeInfo.Update or Information.Update
        if update > Information.Update then
            if not Information:HasFutureAccess() then
                instance:RemoveTag("Interactable")
                return
            end
        end

        local gamemodeDisplayName = Constants.GamemodeDisplayNames[gamemode] or gamemode
        local gradient = Constants.GamemodeGradients[gamemode] or Colors.Gradients.BrightBlue

        instance:SetAttribute("ActionText", "View Gamemode")
        instance:SetAttribute("ObjectText", gamemodeDisplayName)
        instance:SetAttribute("Gradient", gradient)

        maid:GiveTask(Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(instance, function()
            FusionActions.ViewGamemode(gamemode)
        end))
    end,
    Shop = function(instance: Instance, maid: Maid.Class)
        local shopKey = instance:GetAttribute("ShopKey")
        local shopDataKey = instance:GetAttribute("ShopDataKey")
        local displayKey = instance:GetAttribute("ShopDisplayKey") or shopKey -- Uses display name/gradient from this shop
        local objectText = instance:GetAttribute("ObjectText")

        instance:SetAttribute("ActionText", "Open Shop")

        maid:GiveTask(Nodes.BIND_TO_SHOP_REPLICA:InvokeSelf(shopDataKey, function(shopReplica: ReplicaClient.Replica)
            if not objectText then
                maid:GiveTask(ReplicaUtils:BindReplicaValue(
                    shopReplica,
                    { "Shops", displayKey, "Name" },
                    function(newValue: string)
                        instance:SetAttribute("ObjectText", newValue)
                    end
                ))
            end
            maid:GiveTask(ReplicaUtils:BindReplicaValue(
                shopReplica,
                { "Shops", displayKey, "Gradient" },
                function(newValue: string)
                    local gradient = Colors.Gradients[newValue] or Colors.Gradients.BrightYellow
                    instance:SetAttribute("Gradient", gradient)
                end
            ))
        end))
        maid:GiveTask(Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(instance, function()
            Nodes.VIEW_SHOP:InvokeSelf({
                DataKey = shopDataKey,
                ShopKey = shopKey
            })
        end))
    end,
    AFKChamber = function(instance: Instance, maid: Maid.Class)
        instance:SetAttribute("ActionText", "Enter")
        instance:SetAttribute("ObjectText", "AFK Chamber")
        instance:SetAttribute("Gradient", Colors.Gradients.BrightPurple)

        maid:GiveTask(Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(instance, function()
            Nodes.REQUEST_AFK:FireServer()
        end))
    end,
    Menu = function(instance: Instance, maid: Maid.Class)
        local menuName = instance:GetAttribute("System")
        local displayName = Constants.MenuDisplayNames[menuName] or menuName
        local gradient = Colors.Gradients[menuName] or Colors.Gradients.BrightBlue

        instance:SetAttribute("ActionText", "Open Menu")
        instance:SetAttribute("ObjectText", displayName)
        instance:SetAttribute("Gradient", gradient)

        maid:GiveTask(function()
            instance:SetAttribute("ActionText", nil)
            instance:SetAttribute("ObjectText", nil)
            instance:SetAttribute("Gradient", nil)
        end)

        maid:GiveTask(Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(instance, function()
            Nodes.TOGGLE_MENU:FireSelf(menuName, true)
        end))
    end
}

local function setupSystemInteractable(instance: Instance)
    local system = instance:GetAttribute("System")
    local instanceMaid = Maid.new()
    maid[instance] = instanceMaid

    instance:AddTag("Interactable")
    instanceMaid:GiveTask(function()
        instance:RemoveTag("Interactable")
    end)

    if systemSetups[system] then
        systemSetups[system](instance, instanceMaid)
    elseif Nodes.IS_MENU:InvokeSelf(system, true) then
        systemSetups.Menu(instance, instanceMaid)
    end
end

local function cleanupSystemInteractable(instance: Instance)
    maid[instance] = nil
end

CollectionService:GetInstanceAddedSignal(INTERACT_TAG):Connect(setupSystemInteractable)

for _, tagged in CollectionService:GetTagged(INTERACT_TAG) do
    setupSystemInteractable(tagged)
end
