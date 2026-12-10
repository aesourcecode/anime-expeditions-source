local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
const RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local function onPlayerLoaded(player: Player, playerClass: PlayerClasses.Class)
    if RunService:IsStudio() and workspace:GetAttribute("SkipUpdateLog") == true then
        return
    end

    -- Don't show update log for new players
    if playerClass:Get({ "NewPlayer" }) then
        return
    end

    -- Only prompt update log on first join, not every teleport
    local joinData = player:GetJoinData() or {}
    local teleportData: Types.TeleportData? = joinData.TeleportData
    if teleportData then
        return
    end
    if not playerClass:HasGameAccess() then
        return
    end

    if playerClass:GetSettingValue("DisplayUpdateLog") then
        Nodes.UPDATE_LOG_READY:ConnectPlayerOnce(player, function()
            Nodes.PROMPT_UPDATE_LOG:FireClient(player)
        end)
    end
end

-- Ensure sheets synced first because some info doesn't live update
Information:WaitForSync()

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(onPlayerLoaded)
