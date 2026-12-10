-- Villain Invasion's event module. Quests load from the Quests folder.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventClass = require("../EventClass")

local HalloweenEvent = {}
HalloweenEvent.__index = HalloweenEvent

type HalloweenEvent = typeof(setmetatable(
    {} :: {
        Dialogue: Instance?,
        Area: Instance?,
        Zone: Instance?
    },
    HalloweenEvent
))
export type Class = HalloweenEvent & EventClass.Class

function HalloweenEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, HalloweenEvent) :: Class
    setmetatable(HalloweenEvent, EventClass)

    return self
end

function HalloweenEvent.OnStart(self: Class)
    EventClass.OnStart(self)
    self:SpawnNPC()
end

function HalloweenEvent.OnEnd(self: Class)
    EventClass.OnEnd(self)
    self:DespawnNPC()
end

-- The lobby NPC only exists while the event runs. The zone is renamed to the event name,
-- which is also the Dialogue module the NPC system looks up.
function HalloweenEvent.SpawnNPC(self: Class)
    if self.Area or not self:IsActive() then
        return
    end

    local dialogue = script.Dialogue:Clone()
    dialogue.Name = self.EventName
    dialogue.Parent = ReplicatedStorage.Dialogue
    self.Dialogue = dialogue

    local area = script.NPCZone:Clone()
    area.Name = self.EventName
    area.Parent = workspace:WaitForChild("NPCZones")
    self.Area = area

    local zoneVFX = script:FindFirstChild("ZoneVFX")
    if zoneVFX then
        local zone = zoneVFX:Clone()
        zone.Parent = workspace:WaitForChild("Lobby", 999)
        self.Zone = zone
    end
end

function HalloweenEvent.DespawnNPC(self: Class)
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

return HalloweenEvent
