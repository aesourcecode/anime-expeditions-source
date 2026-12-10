local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))

return function(Registry)
    Registry:RegisterHook("BeforeRun", function(Context)
        local success, hasAccess = pcall(function()
            return Information:HasCommandAccess(Context.Executor)
        end)

        if not success or not hasAccess then
            return "NO PERMISSION"
        end

        Context.Executor:SetAttribute("CmdrAllowed", true)
    end)
end
