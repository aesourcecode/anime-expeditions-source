local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Nodes = require(ReplicatedStorage.Nodes)

-- Redirect action into Node invoke, which will yield until TopBar is initialized
return function(containerId: string, button: GuiObject)
    if not RunService:IsRunning() then
        return function() end
    end
    task.spawn(function()
        Nodes.TOP_BAR_ADD_BUTTON:InvokeSelf(containerId, button)
    end)
    return button
end
