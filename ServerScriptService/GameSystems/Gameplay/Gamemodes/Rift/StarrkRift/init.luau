local Rift = require(script.Parent)
local Gates = require(script.Gates)
local Assignments = require(script.Gates.Assignments)

local StarrkRift = {}
StarrkRift.__index = StarrkRift
setmetatable(StarrkRift, Rift)

export type Class = Rift.Class & {
    Gates: { [number]: any }
}

function StarrkRift.new(params): Class
    local self = setmetatable(Rift.Create(params) :: any, StarrkRift) :: Class
    self.Gates = {}

    self.GameRestarted:Connect(function()
        Gates.Reset(self)
    end)

    self.GameStarted:Connect(function()
        Gates.Reset(self)
        Assignments.RefreshUnitRelocate(self)
    end)

    self.WaveStarted:Connect(function(wave: number)
        Gates.TryOpenForWave(self, wave)
    end)

    local function watchPlayer(gamePlayer)
        Assignments.WatchRelocate(self, gamePlayer)
    end
    for _, gamePlayer in self.GamePlayers do
        watchPlayer(gamePlayer)
    end
    self.GamePlayerAdded:Connect(watchPlayer)

    return self
end

function StarrkRift.Request_SendUnit(self: Class, player: Player, pathIndex: number, unitId: string)
    if typeof(pathIndex) ~= "number" or typeof(unitId) ~= "string" then
        return
    end
    Gates.SendUnit(self :: {}, player, pathIndex, unitId)
end

return StarrkRift
