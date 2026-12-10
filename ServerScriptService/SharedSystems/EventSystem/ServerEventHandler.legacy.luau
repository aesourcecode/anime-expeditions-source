local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local EventClass = require(script.Parent.EventClass)
local Information = require(ReplicatedStorage.Shared.Information)
local EventsFolder = script.Parent.Events
Information:WaitForSync()

local Events: { [string]: EventClass.Class } = {}

local function initializeEvent(eventName: string)
    local moduleScript = EventsFolder:FindFirstChild(eventName)
    local eventClass = moduleScript and require(moduleScript) or EventClass
    local event = eventClass.new(eventName)
    Events[eventName] = event

    event.Destroyed:Connect(function()
        Events[eventName] = nil
    end)

    event:Initialize()
end

for eventName, eventInfo in Information.Events do
    if not eventInfo.DataKey then
        continue
    end
    task.spawn(initializeEvent, eventName)
end

Nodes.EVENT_GET_BOOST:IgnoreClient()
Nodes.EVENT_GET_BOOST:Connect(function(eventName: string, boostType: string)
    local event = Events[eventName]
    if not event then
        return
    end
    return event:GetBoost(boostType)
end)

Nodes.EVENT_GET_GLOBAL_BOOST:IgnoreClient()
Nodes.EVENT_GET_GLOBAL_BOOST:Connect(function(boostType: string)
    local total = 0
    for eventName, event in Events do
        if not event:IsActive() then
            continue
        end
        local boost = event:GetBoost(boostType)
        if typeof(boost) ~= "number" then
            continue
        end
        total += boost
    end
    return total
end)

Nodes.EVENT_GET:IgnoreClient()
Nodes.EVENT_GET:Connect(function(eventName: string)
    return Events[eventName]
end)

Nodes.EVENT_GET_ALL:IgnoreClient()
Nodes.EVENT_GET_ALL:Connect(function()
    return Events
end)

Nodes.WAIT_FOR_EVENT:IgnoreClient()
Nodes.WAIT_FOR_EVENT:Connect(function(eventName: string)
    if not Events[eventName] then
        repeat
            task.wait(1)
        until Events[eventName]
    end
    return Events[eventName]
end)

Nodes.EVENT_IS_ACTIVE:Connect(function(eventName: string)
    local event: EventClass.Class? = Events[eventName]
    if event then
        return event:GetActive()
    end
    return false
end)
