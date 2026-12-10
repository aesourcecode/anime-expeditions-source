local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Nodes = require(ReplicatedStorage.Nodes)

-- Redirect action into Node invoke, which will yield until TopBar is initialized
return function(action: string, callback: (() -> ())?)
    if not RunService:IsRunning() then
        return function() end
    end
    task.spawn(function()
        Nodes.TOP_BAR_ADD_DROPDOWN_ACTION:InvokeSelf(action, callback)
    end)
    return function()
        Nodes.TOP_BAR_REMOVE_DROPDOWN_ACTION:InvokeSelf(action, callback)
    end
end
