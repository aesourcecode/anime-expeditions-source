local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    ItemNotifications = require(FusionPackage.Components.HUD.ItemNotifications)
}

local scope = scoped(Fusion, State, Components)

scope:ScreenGui({
    Name = "ItemNotifications",
    DisplayOrder = 6000,

    [Children] = scope:ItemNotifications({
        Position = UDim2.fromScale(0.9, 0.5),
        AnchorPoint = Vector2.new(1, 0.5)
    })
})

-- Detect gained items and send notifications accordingly
ReplicaClient.OnNew("PlayerData", function(replica: ReplicaClient.Replica)
    replica:OnChange(function(_, path: { string }, newValue, oldValue)
        if path[1] ~= "ItemData" then
            return
        end

        local changedItem = path[2]
        if not changedItem then
            return
        end

        local valueType = type(newValue)
        if valueType == "number" then
            -- If amount was changed
            local changedKey = path[3]
            if changedKey ~= "Amount" then
                return
            end

            local newValue = newValue or 0
            local oldValue = oldValue or 0
            local change = newValue - oldValue

            if change > 0 then
                Actions.SendItemNotification(changedItem, change)
            end
        elseif valueType == "table" and not oldValue then
            -- If new item was added to data
            Actions.SendItemNotification(changedItem, newValue.Amount or 1)
        end
    end)
end)

Nodes.SEND_ITEM_NOTIFICATION:Connect(Actions.SendItemNotification)
