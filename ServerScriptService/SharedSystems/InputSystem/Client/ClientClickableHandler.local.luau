local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local callbacks = {}

local function onClickInstance()
    local hoveringInstance = Nodes.GET_HOVERING_INSTANCE:InvokeSelf()

    if hoveringInstance and callbacks[hoveringInstance] then
        Nodes.INSTANCE_CLICKED:FireSelf(hoveringInstance)

        local instanceCallbacks = callbacks[hoveringInstance] or {}
        for _, callback in instanceCallbacks do
            callback()
        end
    end
end
Nodes.BIND_INPUT_ENDED:InvokeSelf("ClickInstance", onClickInstance)

Nodes.ADD_CLICK_CALLBACK:Connect(function(instance: Instance, callback: () -> ())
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
        Nodes.REMOVE_CLICK_CALLBACK:FireSelf(instance, callback)

        if destroyConnection then
            destroyConnection:Disconnect()
            destroyConnection = nil
        end
    end
end)

Nodes.REMOVE_CLICK_CALLBACK:Connect(function(instance: Instance, callback: () -> ())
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
