local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EventClass = require("../EventClass")
local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)
const NPC_UNIT = "ItachiEVO"

local VillainInvasion = {}
VillainInvasion.__index = VillainInvasion

type VillainInvasion = typeof(setmetatable(
    {} :: {
        NPC: NPCClass.Class
    },
    VillainInvasion
))
export type Class = VillainInvasion & EventClass.Class

function VillainInvasion.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, VillainInvasion) :: Class
    setmetatable(VillainInvasion, EventClass)

    return self
end

function VillainInvasion.OnStart(self: Class)
    EventClass.OnStart(self)
    self:SpawnNPC()
end

function VillainInvasion.OnEnd(self: Class)
    EventClass.OnEnd(self)
    self:DespawnNPC()
end

function VillainInvasion.SpawnNPC(self: Class)
    if self.Area or not self:IsActive() then
        return
    end

    self.Dialogue = script.Dialogue:Clone()
    self.Dialogue.Name = self.EventName
    self.Dialogue.Parent = ReplicatedStorage.Dialogue

    self.Area = script.NPCZone:Clone()
    self.Area.Name = self.EventName
    self.Area.Parent = workspace:WaitForChild("NPCZones")

    self.Zone = script.ZoneVFX:Clone()
    self.Zone.Parent = workspace:WaitForChild("Lobby", 999)
end

function VillainInvasion.DespawnNPC(self: Class)
    if self.Dialogue then
        self.Dialogue:Destroy()
    end
    if self.Area then
        self.Area:Destroy()
    end
    if self.Zone then
        self.Zone:Destroy()
    end
    self.Dialogue = nil
    self.Area = nil
    self.Zone = nil
end

return VillainInvasion
