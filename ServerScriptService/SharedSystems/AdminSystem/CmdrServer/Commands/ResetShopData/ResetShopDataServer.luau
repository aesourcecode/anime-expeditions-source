local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local DefaultData = require(ServerScriptService.SharedSystems.DataSystem.ServerPlayerDataHandler.DefaultData)

return function(context)
    local player = context.Executor
    local playerClass = PlayerClasses[player]
    playerClass.Replica:Set({ "ShopData" }, TableUtils.Copy(DefaultData.ShopData, true))
end
