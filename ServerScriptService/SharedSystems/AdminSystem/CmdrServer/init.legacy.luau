local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Cmdr = require("@game/ServerStorage/Modules/CmdrBindings")
local Information = require(ReplicatedStorage.Shared.Information)

Information:WaitForSync()
task.wait()

-- Webhook
local hook = require(script.CustomHooks.AfterCommand)
Cmdr.Registry:RegisterHook("AfterRun", hook)

Cmdr:RegisterTypesIn(script.Hooks)
Cmdr:RegisterTypesIn(script.Types)
Cmdr:RegisterDefaultCommands()
Cmdr:RegisterCommandsIn(script.Commands)

if RunService:IsStudio() then
    Cmdr:RegisterCommandsIn(script.StudioCommands)
end

workspace:SetAttribute("CmdrReady", true)
