local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

Nodes.ZONE_HANDLE:Connect(function(player: Player, system: string)
    local playerClass = PlayerClasses[player]

    if system == "Expedition" and not Nodes.GET_GAME_PLAYER:InvokeSelf(player) then
        local playerClass = PlayerClasses[player]

        if
            not RunService:IsStudio() and not Information:HasMinimumGroupRank(player, Information.RoleRanks.Expedition)
        then
            playerClass:PromptDialogue({
                Username = "iVorras",
                Dialogue = {
                    "You’re not allowed behind this door just yet! We’re still putting the final shine on this system.",
                    "Expeditions are going to be a BIG part of your adventure in the main game. Stay curious!"
                }
            })
            return
        end

        playerClass:TeleportCFrame(ReplicatedStorage.Assets.LobbyTeleportParts.Expedition.CFrame)
        Nodes.CHANGE_LIGHTING:FireClient(player, "Expedition")
    end

    if system == "Spawn" then
        playerClass:TeleportCFrame(ReplicatedStorage.Assets.LobbyTeleportParts.Spawn.CFrame)
        Nodes.CHANGE_LIGHTING:FireClient(player, "Default")
    end

    if system == "AFK" then
        playerClass:SendSuccess("Entering AFK Chamber...")

        Nodes.REQUEST_AFK:FireSelf(player)
    end
end)
