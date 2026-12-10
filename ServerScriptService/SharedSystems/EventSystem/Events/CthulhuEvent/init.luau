local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage.Shared.CthulhuRules)
local PlayerClasses = require(game:GetService("ServerStorage").Modules.PlayerClasses)
local EventClass = require(script.Parent.Parent.EventClass)
local CthulhuEvent = {}
CthulhuEvent.__index = CthulhuEvent

function CthulhuEvent.new(eventName)
    local self = setmetatable(EventClass.new(eventName), CthulhuEvent)
    setmetatable(CthulhuEvent, EventClass)
    self.WindowOpen = nil
    return self
end

function CthulhuEvent.OnStart(self)
    EventClass.OnStart(self)
    self.PublishedWindow = nil
    self:CheckAndUpdateEventReplica()
    self.ActiveMaid:Add(task.spawn(function()
        while true do
            task.wait(1)
            self:CheckAndUpdateEventReplica()
        end
    end))
end

function CthulhuEvent.CheckAndUpdateEventReplica(self)
    local now = os.time()
    local open = self.EventInfo:IsPlayWindowOpen(now)
    local window = self.EventInfo:GetNextWindowTime(now)
    local weakness, rotatesAt = Rules.GetWeakness(now)
    self.WindowOpen = open
    if self.PublishedWindow == window and self.PublishedOpen == open and self.PublishedWeakness == weakness then
        return
    end
    self.PublishedWindow, self.PublishedOpen, self.PublishedWeakness = window, open, weakness
    self.Replica:SetValues({ "Info" }, {
        WindowOpen = open,
        NextWindowTime = window,
        CurrentWeakness = weakness,
        WeaknessRotatesAt = rotatesAt
    })
    -- Set explicitly so closing clears the old timestamp; nil entries vanish from table
    -- literals.
    self.Replica:Set({ "Info", "WindowEndsAt" }, if open then window + self.EventInfo.DespawnInterval else nil)
end

function CthulhuEvent.CanPlayerPlay(self, player)
    local now = os.time()
    if not self.EventInfo:IsPlayWindowOpen(now) then
        return false, "The Ancient One rises again next hour."
    end
    local playerClass = player and PlayerClasses[player]
    if not playerClass then
        return false, "Player data is not ready."
    end
    if self.EventInfo:HasWonWindow(playerClass.Replica.Data, self.EventInfo:GetPlayWindowStart(now)) then
        return false, "You already defeated the Ancient One this hour."
    end
    return true
end

function CthulhuEvent.CanAccessEvent(self, players, queueData)
    for _, player in players do
        local allowed, reason = self:CanPlayerPlay(player)
        if not allowed then
            return false, reason
        end
    end
    return self.EventInfo:IsPlayWindowOpen(os.time())
end

return CthulhuEvent
