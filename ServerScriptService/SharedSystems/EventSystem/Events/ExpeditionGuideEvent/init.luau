local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Information = require(ReplicatedStorage.Shared.Information)
local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local ExpeditionGuideEvent = {}
ExpeditionGuideEvent.__index = ExpeditionGuideEvent

type ExpeditionGuideEvent = typeof(setmetatable(
    {} :: {
        NPC: NPCClass.Class?
    },
    ExpeditionGuideEvent
))
export type Class = ExpeditionGuideEvent & EventClass.Class

function ExpeditionGuideEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, ExpeditionGuideEvent) :: Class
    setmetatable(ExpeditionGuideEvent, EventClass)
    return self
end

function ExpeditionGuideEvent.OnStart(self: Class)
    EventClass.OnStart(self)
    self:SpawnNPC()
end

function ExpeditionGuideEvent.OnEnd(self: Class)
    EventClass.OnEnd(self)
    self:DespawnNPC()
end

function ExpeditionGuideEvent.UpdateNPCVisibility(self: Class, playerClass: PlayerClasses.Class)
    if not self.NPC then
        return
    end

    local playerData = playerClass:GetPlayerData()
    local isCompleted = self.EventInfo:IsCompleted(playerData)

    if isCompleted then
        self.NPC.Replica:Unsubscribe(playerClass.Player)
    else
        self.NPC.Replica:Subscribe(playerClass.Player)
    end
end

function ExpeditionGuideEvent.SpawnNPC(self: Class)
    if self.NPC or not self:IsActive() then
        return
    end

    self.Zone = script.ZoneVFX:Clone()
    self.Zone.Parent = workspace:WaitForChild("Lobby", 999)

    self.Dialogue = script.Dialogue:Clone()
    self.Dialogue.Name = self.EventName
    self.Dialogue.Parent = ReplicatedStorage.Dialogue

    local npcInfo = require(script.NPCZone.Info)
    self.NPC = NPCClass.new(
        self.EventName,
        TableUtils.Merge({
            CFrame = script.NPCZone:GetPivot(),
            Dialogue = self.Dialogue
        }, npcInfo)
    )
    self.NPC:LoadInfo(npcInfo)
    self.NPC:SetTeleportAllowed(true, Information.Areas.List.Expedition)

    self.NPC.Maid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(
        player: Player,
        playerClass: PlayerClasses.Class
    )
        self:UpdateNPCVisibility(playerClass)
    end))
    self.NPC.Maid:GiveTask(Nodes.QUEST_CLAIMED:Connect(function(player, category, questName)
        if category ~= self.EventInfo.QuestCategories[1] then
            return
        end

        if self.NPC.Replica.replication[player] then
            local playerClass = PlayerClasses[player]
            self:UpdateNPCVisibility(playerClass)
        end
    end))
end

function ExpeditionGuideEvent.DespawnNPC(self: Class)
    if self.NPC then
        self.NPC:Destroy()
    end
    if self.Zone then
        self.Zone:Destroy()
    end
    if self.Dialogue then
        self.Dialogue:Destroy()
    end
    self.NPC = nil
    self.Zone = nil
    self.Dialogue = nil
end

return ExpeditionGuideEvent
