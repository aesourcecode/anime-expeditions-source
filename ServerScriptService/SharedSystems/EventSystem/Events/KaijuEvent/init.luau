local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventClass = require("../EventClass")
local IneptStoneQuest = require(script.IneptStoneQuest)

local KaijuEvent = {}
KaijuEvent.__index = KaijuEvent
setmetatable(KaijuEvent, EventClass)

function KaijuEvent.new(eventName: string)
    return setmetatable(EventClass.new(eventName), KaijuEvent)
end

function KaijuEvent.Initialize(self)
    -- Owned stones keep progressing in any stage, even outside the event schedule.
    IneptStoneQuest.Bind(self.Maid)
    EventClass.Initialize(self)
end

function KaijuEvent.OnStart(self)
    EventClass.OnStart(self)
    self:SpawnNPC()
end

function KaijuEvent.OnEnd(self)
    EventClass.OnEnd(self)
    self:DespawnNPC()
end

function KaijuEvent.SpawnNPC(self)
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

function KaijuEvent.DespawnNPC(self)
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

return KaijuEvent
