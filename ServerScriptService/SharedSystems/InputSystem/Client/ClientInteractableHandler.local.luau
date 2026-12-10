local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local HighlightGroup = require(Shared:WaitForChild("HighlightGroup"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Signal = require("@packages/Signal")

local maid = Maid.new()
local toggleSignal = Signal.new()
local isInteractionEnabled = true
local callbacks = {}

local highlight = HighlightGroup.new("Highlighted", {
    FillColor = Colors.White,
    FillTransparency = 1,
    OutlineColor = Colors.White,
    OutlineTransparency = 0
})

local function bindAttributeToProperty(source: Instance, toBind: Instance, attribute: string): RBXScriptConnection
    local function updateProperty()
        local attributeValue = source:GetAttribute(attribute)
        if attributeValue ~= nil then
            toBind[attribute] = attributeValue
        end
    end
    updateProperty()
    return source:GetAttributeChangedSignal(attribute):Connect(updateProperty)
end

local function bindAttributeToAttribute(source: Instance, toBind: Instance, attribute: string): RBXScriptConnection
    local function updateAttribute()
        local attributeValue = source:GetAttribute(attribute)
        toBind:SetAttribute(attribute, attributeValue)
    end
    updateAttribute()
    return source:GetAttributeChangedSignal(attribute):Connect(updateAttribute)
end

local function addInteractable(instance: Instance)
    local instanceMaid = Maid.new()
    maid[instance] = instanceMaid

    local proximityPrompt = Instance.new("ProximityPrompt")
    proximityPrompt.RequiresLineOfSight = false
    proximityPrompt.Parent = instance
    proximityPrompt.Enabled = isInteractionEnabled
    proximityPrompt.Style = Enum.ProximityPromptStyle.Custom
    instanceMaid:GiveTask(proximityPrompt)

    instanceMaid:GiveTask(bindAttributeToProperty(instance, proximityPrompt, "MaxActivationDistance"))
    instanceMaid:GiveTask(bindAttributeToProperty(instance, proximityPrompt, "ActionText"))
    instanceMaid:GiveTask(bindAttributeToProperty(instance, proximityPrompt, "ObjectText"))
    instanceMaid:GiveTask(bindAttributeToAttribute(instance, proximityPrompt, "Gradient"))

    proximityPrompt.PromptShown:Connect(function()
        highlight:AddInstance(instance)
    end)
    proximityPrompt.PromptHidden:Connect(function()
        highlight:RemoveInstance(instance)
    end)

    proximityPrompt.Triggered:Connect(function()
        Nodes.INTERACTABLE_TRIGGERED:Fire(instance)

        local instanceCallbacks = callbacks[instance] or {}
        for _, callback in instanceCallbacks do
            callback()
        end
    end)

    instanceMaid:GiveTask(toggleSignal:Connect(function(enabled: boolean?)
        if enabled ~= nil then
            proximityPrompt.Enabled = enabled
        else
            proximityPrompt.Enabled = not proximityPrompt.Enabled
        end
    end))
end

local function removeInteractable(instance: Instance)
    maid[instance] = nil
end

for _, tagged in CollectionService:GetTagged("Interactable") do
    addInteractable(tagged)
end
CollectionService:GetInstanceAddedSignal("Interactable"):Connect(addInteractable)

Nodes.ADD_INTERACT_CALLBACK:Connect(function(instance: Instance, callback: () -> ())
    local destroyConnection

    if not callbacks[instance] then
        callbacks[instance] = {}

        destroyConnection = instance.Destroying:Once(function()
            callbacks[instance] = nil
            destroyConnection = nil
        end)
    end

    table.insert(callbacks[instance], callback)

    return function()
        Nodes.REMOVE_INTERACT_CALLBACK:FireSelf(instance, callback)

        if destroyConnection then
            destroyConnection:Disconnect()
            destroyConnection = nil
        end
    end
end)

Nodes.REMOVE_INTERACT_CALLBACK:Connect(function(instance: Instance, callback: () -> ())
    if not callbacks[instance] then
        return
    end

    local toRemove = table.find(callbacks[instance], callback)
    if toRemove then
        table.remove(callbacks[instance], toRemove)

        if not next(callbacks[instance]) then
            callbacks[instance] = nil
        end
    end
end)

Nodes.TOGGLE_INTERACTIONS:Connect(function(isEnabled: boolean?)
    if isEnabled ~= nil then
        isInteractionEnabled = isEnabled
    else
        isInteractionEnabled = not isInteractionEnabled
    end
    toggleSignal:Fire(isEnabled)
end)
