local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("GamePath")

local Path = {}
Path.__index = Path

export type Parameters = {
    Waypoints: {
        [number]: Vector3
    }
}

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,

        -- Signals
        Changed: Signal.Signal<>,

        -- Cleaner
        Maid: Maid.Class
    },
    Path
))

function Path.new(parameters: Parameters?): Class
    local PathInfo: Parameters = parameters or {}
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                Waypoints = parameters.Waypoints or {},
                SegmentsLenght = {},
                WaypointCount = 0,
                TotalLenght = 0
            }
        }),

        -- Signals
        Changed = Signal.new(),

        -- Cleaner
        Maid = Maid.new()
    }, Path)

    -- Add Signals to maid
    for _, value in self :: any do
        if Signal.Is(value) then
            self.Maid:Add(value)
        end
    end

    self:Initialize()
    return self
end

function Path.Initialize(self: Class) end

function Path.GetSegmentLenght(self: Class, waypoint1: Vector3, waypoint2: Vector3): number end

function Path.GetTotalLenght(self: Class): number
    return self.Replica.Data.TotalLenght
end

function Path.GetWaypointCount(self: Class): number
    return self.Replica.Data.WaypointCount
end

function Path.Destroy(self: Class)
    self.Destroyed:Fire()
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Path
