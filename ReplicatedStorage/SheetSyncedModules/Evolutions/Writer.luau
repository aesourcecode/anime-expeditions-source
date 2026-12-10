local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = Shared:WaitForChild("Information")
local ModuleScript = Information:WaitForChild("Evolutions")
local Evolutions = require(ModuleScript)
local Helpers = require(Information:WaitForChild("Expeditions"):WaitForChild("Helpers"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local isClient = RunService:IsClient()

return function(info)
    Evolutions:SetRecipes(info)
    Helpers.UpdateList()

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to Evolutions")
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = Evolutions
        })
    end

    return true
end
