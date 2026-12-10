local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventClass = require("../EventClass")

local Summer2026Event = {}
Summer2026Event.__index = Summer2026Event

type Summer2026Event = typeof(setmetatable({} :: {}, Summer2026Event))
export type Class = Summer2026Event & EventClass.Class

function Summer2026Event.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, Summer2026Event) :: Class
    setmetatable(Summer2026Event, EventClass)

    return self
end

function Summer2026Event.OnStart(self: Class)
    EventClass.OnStart(self)
    self:SpawnNPC()
end

function Summer2026Event.OnEnd(self: Class)
    EventClass.OnEnd(self)
    self:DespawnNPC()
end

function Summer2026Event.SpawnNPC(self: Class)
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

function Summer2026Event.DespawnNPC(self: Class)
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

return Summer2026Event
