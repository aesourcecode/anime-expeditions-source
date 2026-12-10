-- Event menu lighting override on Ricky's player, in steps driven from MCP probes: Begin
-- -> ViewEvents(id) / ViewSingle(id) / ChangeLighting(name) / SetSetting(name, value) ->
-- End. Begin clones DevTools.EventMenuLightingProbe into PlayerGui; End removes it and
-- restores the data snapshot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes) :: any

const PROBE_NAME = "EventMenuLightingProbe"

local Steps = {}

function Steps.Begin(H: any)
    H.BeginSession()
    local playerGui = H.GetPlayer():WaitForChild("PlayerGui")
    local oldProbe = playerGui:FindFirstChild(PROBE_NAME)
    if oldProbe then
        oldProbe:Destroy()
    end
    ServerStorage.DevTools[PROBE_NAME]:Clone().Parent = playerGui
    return true
end

function Steps.ViewEvents(H: any, eventId: string)
    Nodes.CLIENT_VIEW_EVENTS:FireClient(H.GetPlayer(), eventId)
    return true
end

function Steps.ViewSingle(H: any, eventId: string)
    Nodes.CLIENT_VIEW_SINGLE_EVENT:FireClient(H.GetPlayer(), eventId)
    return true
end

function Steps.ChangeLighting(H: any, name: string)
    Nodes.CHANGE_LIGHTING:FireClient(H.GetPlayer(), name)
    return true
end

function Steps.SetSetting(H: any, name: string, value: any)
    H.SetData({ "Settings", name }, value)
    return true
end

function Steps.End(H: any)
    local probe = H.GetPlayer().PlayerGui:FindFirstChild(PROBE_NAME)
    if probe then
        probe:Destroy()
    end
    local result = H.EndSession()
    return { Restored = result.Restored, Remaining = result.Remaining }
end

return function(H: any, step: string, ...: any): any
    local callback = (Steps :: any)[step]
    assert(callback, `[EventMenuLighting] unknown step {step}`)
    return callback(H, ...)
end
