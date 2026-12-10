local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local Information = require(ReplicatedStorage.Shared.Information)
local PartyClass = require(ServerStorage.Modules.PartyClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

Nodes.PARTY_CREATE:HandleRequest(function(player: Player, queueData: Types.QueueData)
    local playerClass = PlayerClasses[player]
    if PartyClass.GetParty(player) or playerClass:IsInGame() or playerClass:IsInAFKChamber() then
        return
    end
    if typeof(queueData) == "table" then
        local gamemodeInfo = Information.Maps.GamemodeTypes[queueData.Gamemode] or {}
        if gamemodeInfo.IgnoreClientQueueData then
            return
        end
    end

    local party = PartyClass.new({
        Leader = player,
        QueueData = queueData
    })
    return true
end)

Nodes.PARTY_JOIN_BY_LEADER:Connect(function(player: Player, leader: Player)
    local party = PartyClass.GetParty(leader)
    if party then
        party:Request_JoinParty(player)
    end
end)
