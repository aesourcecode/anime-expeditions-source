local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local DefaultData = require(ServerScriptService.SharedSystems.DataSystem.ServerPlayerDataHandler.DefaultData)
local PlayerClasses = require(game.ServerStorage.Modules.PlayerClasses)

return function(context, player: Player?, key: string)
    local executor = context.Executor
    local playerToReset = player or executor

    if executor ~= playerToReset and not Information:IsTrusted(context.Executor) then
        return "No access. You can't reset someone else data."
    end

    local playerClass = PlayerClasses[player]
    local oldValue = playerClass:Get({ key })

    local defaultValue = DefaultData[key]
    if typeof(defaultValue) == "table" then
        defaultValue = TableUtils.Copy(defaultValue, true)
    end

    if defaultValue ~= nil then
        playerClass:Set({ key }, defaultValue)
    else
        if typeof(oldValue) == "table" then
            playerClass:Set({ key }, {})
        elseif typeof(oldValue) == "number" then
            playerClass:Set({ key }, 0)
        else
            playerClass:Set({ key }, nil)
        end
    end
    return "success"
end
