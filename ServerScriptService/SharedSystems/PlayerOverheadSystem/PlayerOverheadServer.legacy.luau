local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local GuildService = require(ServerScriptService.SharedSystems.GuildSystem.GuildService)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local replicaToken = ReplicaServer.Token("PlayerOverheadData")

const REPLICATED_PATHS = {
    { "Level" },
    { "ProfileData", "EquippedBanner" }
}

local function updateOverheadData(player: Player, playerClass: PlayerClasses.Class, replica: ReplicaServer.Replica)
    local guildData = GuildService.GetPublicGuildDataFromUserId(player.UserId) or {}
    local equippedTitleId = playerClass:Get({ "ProfileData", "EquippedTitle" }) or ""

    local newValues = {
        VIP = playerClass:HasVIP(),
        TitleData = playerClass:Get({ "TitleData", equippedTitleId }),
        GuildName = guildData.Name,
        GuildImage = guildData.Image,
        GuildColoredImage = guildData.ColoredImage,
        GuildColor = guildData.Color
    }

    for _, key in { "VIP", "TitleData", "GuildName", "GuildImage", "GuildColoredImage", "GuildColor" } do
        local oldValue = replica.Data[key]
        local newValue = newValues[key]

        if newValue ~= oldValue then
            replica:Set({ key }, newValue)
        end
    end
end

Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player, playerClass: PlayerClasses.Class)
    if not playerClass or not next(playerClass) then
        return
    end

    local dataReplica = ReplicaServer.New({
        Token = replicaToken,
        Tags = {
            Player = player
        },
        Data = {}
    })

    updateOverheadData(player, playerClass, dataReplica)
    dataReplica:Replicate()
    playerClass.Maid:GiveTask(dataReplica)

    for _, path in REPLICATED_PATHS do
        local initialValue = playerClass:Get(path)
        ReplicaUtils:ReconcileSet(dataReplica, path, initialValue)

        playerClass.Maid:GiveTask(playerClass:OnDataChange(path, function(newValue)
            ReplicaUtils:ReconcileSet(dataReplica, path, newValue)
        end))
    end

    playerClass.Maid:GiveTask(task.spawn(function()
        while true do
            updateOverheadData(player, playerClass, dataReplica)

            local offset = 5 * math.random()
            task.wait(5 + offset)
        end
    end))
end)
