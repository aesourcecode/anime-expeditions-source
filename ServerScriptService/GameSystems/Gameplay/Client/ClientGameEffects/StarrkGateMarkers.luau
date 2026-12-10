-- Client-only visuals. The match replica owns which gates are open.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Package = ReplicatedStorage.FusionPackage

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local Maid = require("@packages/Maid")

local Components = {
    GateMarker = require(Package.Components.Game.RiftGateMarker),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

local Marker = {}
Marker.__index = Marker

local function MakeIndicatorModel(scope, position: Vector3, name: string): Model
    local part = scope:New "Part" {
        Name = "StarrkGateMarkerPart",
        Size = Vector3.new(0.1, 0.1, 0.1),
        CFrame = CFrame.new(position),
        Transparency = 1,
        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        Anchored = true
    }
    local model = scope:New "Model" {
        Name = name,
        PrimaryPart = part,

        [Children] = part
    }
    model:SetAttribute("BoundingBoxSize", Vector3.zero)
    return model
end

function Marker.new(data, parent, replica)
    local scope = Fusion.scoped(Fusion, State, Components)
    local self = setmetatable({
        Destroyed = false,
        Label = data.Label,
        CloseDuration = data.CloseDuration,
        Scope = scope
    }, Marker)

    local model = MakeIndicatorModel(scope, data.Position, "StarrkGate_" .. tostring(data.PathIndex))
    model.Parent = parent
    self.Root = model

    local progress = scope:Value(0)
    local remaining = scope:Value(0)
    local closeDuration = data.CloseDuration
    if typeof(closeDuration) == "number" and closeDuration > 0 then
        local sessionNow = replica.Data.SessionTime or 0
        local startedAt = if typeof(data.CloseStartedAt) == "number" then data.CloseStartedAt else sessionNow
        local elapsed = math.max(0, sessionNow - startedAt)
        progress:set(math.clamp(elapsed / closeDuration, 0, 1))
        remaining:set(math.max(0, closeDuration - elapsed))
        local accumulated = 0
        table.insert(
            scope,
            RunService.Heartbeat:Connect(function(dt)
                if elapsed >= closeDuration then
                    return
                end
                local speed = replica.Data.GameSpeed or 1
                elapsed += dt * speed
                accumulated += dt
                if accumulated < 0.1 and elapsed < closeDuration then
                    return
                end
                accumulated = 0
                remaining:set(math.max(0, closeDuration - elapsed))
                progress:set(math.clamp(elapsed / closeDuration, 0, 1))
            end)
        )
    end
    local isSealing = data.Label == "DEFEATING GATE"
    local maxDistance = if isSealing then 50 else 500

    scope:New "BillboardGui" {
        Name = "AttackWarning",
        Size = UDim2.fromScale(if isSealing then 10.5 else 15, if isSealing then 6.6 else 6.45),
        StudsOffsetWorldSpace = Vector3.new(0, 14, 0),
        AlwaysOnTop = true,
        MaxDistance = maxDistance,
        LightInfluence = 0,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = model.PrimaryPart,

        [Children] = scope:GateMarker({
            PathIndex = data.PathIndex,
            GateNumber = data.GateNumber,
            IsSealing = isSealing,
            Progress = progress,
            Remaining = remaining
        })
    }
    return self
end

function Marker:Destroy()
    if self.Destroyed then
        return
    end
    self.Destroyed = true
    self.Scope:doCleanup()
    self.Root:Destroy()
end

return function(replica)
    local parameters = replica.Data.Parameters
    if not parameters or parameters.MapName ~= "StarrkRift" then
        return
    end

    local maid = Maid.new()
    local views = {}
    local root = Instance.new("Folder")
    root.Name = "StarrkGateMarkers_" .. tostring(replica.Id)
    root.Parent = workspace

    local function clear()
        for id, view in views do
            view:Destroy()
            views[id] = nil
        end
    end

    local function update()
        if not replica.Data or replica.Data.Active ~= true then
            clear()
            return
        end

        local markers = replica.Data.GateMarkers or {}
        for id, view in views do
            if not markers[id] then
                view:Destroy()
                views[id] = nil
            end
        end

        for id, data in markers do
            if typeof(data) ~= "table" or typeof(data.Position) ~= "Vector3" then
                continue
            end
            local view = views[id]
            if view and view.Label == data.Label and view.CloseDuration == data.CloseDuration then
                continue
            end
            if view then
                view:Destroy()
            end
            views[id] = Marker.new(data, root, replica)
        end
    end

    update()
    replica:OnSet({ "GateMarkers" }, update)
    replica:OnSet({ "Active" }, update)

    maid:Add(root)
    maid:Add(clear)
    replica.Maid:Add(maid)
end
