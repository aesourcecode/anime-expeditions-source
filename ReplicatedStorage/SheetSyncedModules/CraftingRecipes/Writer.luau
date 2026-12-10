local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript = Shared:WaitForChild("Information"):WaitForChild("Crafting")
local Crafting = require(ModuleScript)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local isClient = RunService:IsClient()

-- TODO add NPC recipes info[UnitName] = {ItemName = {Amount = number, Requirements =
-- {...}}}

return function(info)
    Crafting.Recipes = info

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to Crafting Recipes")
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = Crafting
        })
    end

    return true
end
