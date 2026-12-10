local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript = Shared:WaitForChild("Information"):WaitForChild("Keywords")
local Module = require(ModuleScript)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local isClient = RunService:IsClient()

return function(info)
    Module.Keywords = info

    if script.Parent:GetAttribute("LogChanges") then
        print(`LiveSyncLog: Changes where made to {script.Parent.Name}`)
        warn(info)
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = Module
        })
    end

    return true
end
