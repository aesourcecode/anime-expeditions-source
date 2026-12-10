local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Areas = require(FusionPackage.Components.Menu.Areas)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local waypointBusy = scope:Value(false)
local waypointName = scope:Value("")
local waypointStatus = scope:Value("")
local pendingRequest
local pendingOperation
local timeoutThread

local function requestWaypoint(operation: string, value: string)
    if peek(waypointBusy) then
        return
    end
    local requestId = HttpService:GenerateGUID(false)
    pendingRequest, pendingOperation = requestId, operation
    waypointBusy:set(true)
    waypointStatus:set("Working...")
    Nodes.CUSTOM_WAYPOINT_ACTION:FireServer(requestId, operation, value)
    timeoutThread = task.delay(15, function()
        if pendingRequest ~= requestId then
            return
        end
        pendingRequest, pendingOperation, timeoutThread = nil, nil, nil
        waypointBusy:set(false)
        waypointStatus:set("The request timed out. Check your waypoints before trying again.")
    end)
end

table.insert(
    scope,
    Nodes.CUSTOM_WAYPOINT_RESULT:Connect(function(requestId: string, success: boolean, message: string)
        if requestId ~= pendingRequest then
            return
        end
        if timeoutThread then
            task.cancel(timeoutThread)
        end
        if success and pendingOperation == "Save" then
            waypointName:set("")
        end
        pendingRequest, pendingOperation, timeoutThread = nil, nil, nil
        waypointBusy:set(false)
        waypointStatus:set(message)
    end)
)
table.insert(scope, function()
    if timeoutThread then
        task.cancel(timeoutThread)
    end
end)

scope:BindAction("SaveCustomWaypoint", function(name: string)
    requestWaypoint("Save", name)
end)
scope:BindAction("DeleteCustomWaypoint", function(id: string)
    requestWaypoint("Delete", id)
end)
scope:BindAction("FavoriteCustomWaypoint", function(id: string)
    requestWaypoint("Favorite", id)
end)
scope:BindAction("TeleportToCustomWaypoint", function(id: string)
    requestWaypoint("Teleport", id)
end)

Nodes.REGISTER_MENU:InvokeSelf("Areas", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Areas",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Areas({
                WaypointName = waypointName,
                WaypointBusy = waypointBusy,
                WaypointStatus = waypointStatus
            })
        end
    end)
})

scope:BindAction("TeleportToArea", function(area: string)
    if peek(Shared.IsInAFKChamber) then
        return
    end

    Nodes.TELEPORT_TO_AREA:FireServer(area)
end)
scope:BindAction("FavoriteArea", function(area: string)
    Nodes.FAVORITE_AREA:FireServer(area)
end)
