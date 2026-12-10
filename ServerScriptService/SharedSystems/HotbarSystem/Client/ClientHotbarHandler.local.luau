local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local ClientData = require(FusionPackage.ClientData)
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage:WaitForChild("Shared"))
local peek = Fusion.peek

local currentHotbar: ReplicaClient.Replica
local hotbarReplicas = {}
local scope = Shared.Scope
local maid = Maid.new()

local function updateHotbar()
    local newHotbar = hotbarReplicas[1]
    if newHotbar == currentHotbar then
        return
    end
    currentHotbar = newHotbar
    maid:DoCleaning()

    if newHotbar then
        ClientData.Hotbar:Set(newHotbar)
        -- Keep the legacy output until its remaining consumers migrate.
        maid:GiveTask(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(newHotbar, Dependencies.HotbarState))
    else
        ClientData.Hotbar:Clear()
    end
end

ReplicaClient.OnNew("HotbarData", function(replica: ReplicaClient.Replica)
    table.insert(hotbarReplicas, replica)
    table.sort(hotbarReplicas, function(a, b)
        local priorityA, priorityB = a.Data.Priority, b.Data.Priority

        if priorityA ~= priorityB then
            return priorityA > priorityB
        end
        return a.Id > b.Id
    end)
    updateHotbar()

    replica.Maid:Add(function()
        local index = table.find(hotbarReplicas, replica)
        if index then
            table.remove(hotbarReplicas, index)
            updateHotbar()
        end
    end)
end)

Nodes.GET_HOTBAR_REPLICA:Connect(function()
    return currentHotbar
end)

scope:Observer(Shared.SelectedHotbarIndex):onChange(function()
    local selectedHotbarIndex = peek(Shared.SelectedHotbarIndex)
    if selectedHotbarIndex and currentHotbar then
        currentHotbar:FireServer("SelectSlot", selectedHotbarIndex)
    end
end)
scope:Observer(Shared.PlacingUnitStates.Type):onChange(function()
    task.defer(function()
        local selectedType = peek(Shared.PlacingUnitStates.Type)
        if selectedType ~= "Unit" then
            Shared.SelectedHotbarIndex:set(nil)
        end
    end)
end)
