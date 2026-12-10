local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions"))
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local HighlightGroup = require(Shared:WaitForChild("HighlightGroup"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local SharedStates = require(FusionPackage:WaitForChild("Shared"))

local beganCallbacks, endedCallbacks = {}, {}
local highlight = HighlightGroup.new("Hoverable", {
    FillColor = Colors.White,
    FillTransparency = 0.8,
    OutlineColor = Colors.White,
    OutlineTransparency = 0
})

local currentCamera = workspace.CurrentCamera
local raycastParams = RaycastParams.new()
local _hoveringActiveGui = SharedStates.Scope:GetState("HoveringActiveGui")

local hoverableSet = {} -- [instance] = true while tagged Hoverable
local uninteractableSet = {} -- [instance] = true while tagged Uninteractable
local hoverableListDirty = true

CollectionService:GetInstanceAddedSignal("Hoverable"):Connect(function(instance)
    hoverableSet[instance] = true
    hoverableListDirty = true
end)
CollectionService:GetInstanceRemovedSignal("Hoverable"):Connect(function(instance)
    hoverableSet[instance] = nil
    hoverableListDirty = true
end)
CollectionService:GetInstanceAddedSignal("Uninteractable"):Connect(function(instance)
    uninteractableSet[instance] = true
    hoverableListDirty = true
end)
CollectionService:GetInstanceRemovedSignal("Uninteractable"):Connect(function(instance)
    uninteractableSet[instance] = nil
    hoverableListDirty = true
end)

for _, instance in CollectionService:GetTagged("Hoverable") do
    hoverableSet[instance] = true
end
for _, instance in CollectionService:GetTagged("Uninteractable") do
    uninteractableSet[instance] = true
end

local function refreshHoverableFilter()
    if not hoverableListDirty then
        return
    end
    hoverableListDirty = false

    local hoverable = {}
    for instance in hoverableSet do
        if not uninteractableSet[instance] then
            table.insert(hoverable, instance)
        end
    end
    raycastParams.IncludeInstances = hoverable
end

local function update()
    local hitInstance

    if not Actions.GetHoveringActiveGui() then
        refreshHoverableFilter()

        local mousePosition = UserInputService:GetMouseLocation()
        local ray = currentCamera:ViewportPointToRay(mousePosition.X, mousePosition.Y)
        local raycastResult = workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)
        hitInstance = raycastResult and raycastResult.Instance

        if hitInstance and not hitInstance:HasTag("Hoverable") then
            repeat
                hitInstance = hitInstance.Parent
            until not hitInstance or hitInstance:HasTag("Hoverable")
        end

        local maxDistance = hitInstance and hitInstance:GetAttribute("MaxInteractionDistance")
        if maxDistance and raycastResult.Distance > maxDistance then
            hitInstance = nil
        end
    end

    local lastInstance = Nodes.HOVERING_INSTANCE:Get()
    if hitInstance ~= lastInstance then
        Nodes.HOVERING_INSTANCE:Set(hitInstance)

        -- Began callbacks
        if hitInstance then
            local callbacks = beganCallbacks[hitInstance] or {}
            for _, callback in callbacks do
                callback()
            end
        end
        -- Ended callbacks
        if lastInstance then
            local callbacks = endedCallbacks[lastInstance] or {}
            for _, callback in callbacks do
                callback()
            end
        end
    end
    return hitInstance
end
local RAYCAST_REFRESH_INTERVAL = 1 / 30
local lastUpdateMousePos: Vector2? = nil
local lastUpdateCameraCFrame: CFrame? = nil
local lastUpdateTime = 0

local function throttledUpdate()
    local mousePos = UserInputService:GetMouseLocation()
    local cameraCFrame = currentCamera.CFrame
    local now = os.clock()

    if
        not hoverableListDirty
        and mousePos == lastUpdateMousePos
        and cameraCFrame == lastUpdateCameraCFrame
        and now - lastUpdateTime < RAYCAST_REFRESH_INTERVAL
    then
        return
    end

    lastUpdateMousePos = mousePos
    lastUpdateCameraCFrame = cameraCFrame
    lastUpdateTime = now
    update()
end

Nodes.GET_HOVERING_INSTANCE:Connect(update)
RunService:BindToRenderStep("HoverableHandler", Enum.RenderPriority.Input.Value + 1, throttledUpdate)

Nodes.HOOK_NODE_VALUE:InvokeSelf(Nodes.HOVERING_INSTANCE, Dependencies.HoveringInstance)

Nodes.HOVERING_INSTANCE:GetSignal():Connect(function(newValue: Instance?)
    if newValue and newValue:HasTag("HighlightOnHover") then
        highlight:SetInstance(newValue)
    else
        highlight:RemoveAllInstances()
    end
end)

Nodes.FREECAM_ENABLED:GetSignal():Connect(function(isEnabled: boolean?)
    if isEnabled then
        highlight:Disable()
    else
        highlight:Enable()
    end
end)

Nodes.IS_HOVER_HIGHLIGHT_ENABLED:Connect(function()
    return highlight.Enabled
end)

Nodes.ADD_HOVER_BEGAN_CALLBACK:Connect(function(instance: Instance, callback: () -> ())
    local destroyConnection

    if not beganCallbacks[instance] then
        beganCallbacks[instance] = {}

        destroyConnection = instance.Destroying:Once(function()
            beganCallbacks[instance] = nil
            destroyConnection = nil
        end)
    end

    table.insert(beganCallbacks[instance], callback)

    return function()
        Nodes.REMOVE_HOVER_BEGAN_CALLBACK:FireSelf(instance, callback)

        if destroyConnection then
            destroyConnection:Disconnect()
            destroyConnection = nil
        end
    end
end)
Nodes.REMOVE_HOVER_BEGAN_CALLBACK:Connect(function(instance: Instance, callback: () -> ())
    if not beganCallbacks[instance] then
        return
    end

    local toRemove = table.find(beganCallbacks[instance], callback)
    if toRemove then
        table.remove(beganCallbacks[instance], toRemove)

        if not next(beganCallbacks[instance]) then
            beganCallbacks[instance] = nil
        end
    end
end)

Nodes.ADD_HOVER_ENDED_CALLBACK:Connect(function(instance: Instance, callback: () -> ())
    local destroyConnection

    if not endedCallbacks[instance] then
        endedCallbacks[instance] = {}

        destroyConnection = instance.Destroying:Once(function()
            endedCallbacks[instance] = nil
            destroyConnection = nil
        end)
    end

    table.insert(endedCallbacks[instance], callback)

    return function()
        Nodes.REMOVE_HOVER_ENDED_CALLBACK:FireSelf(instance, callback)

        if destroyConnection then
            destroyConnection:Disconnect()
            destroyConnection = nil
        end
    end
end)
Nodes.REMOVE_HOVER_ENDED_CALLBACK:Connect(function(instance: Instance, callback: () -> ())
    if not endedCallbacks[instance] then
        return
    end

    local toRemove = table.find(endedCallbacks[instance], callback)
    if toRemove then
        table.remove(endedCallbacks[instance], toRemove)

        if not next(endedCallbacks[instance]) then
            endedCallbacks[instance] = nil
        end
    end
end)
