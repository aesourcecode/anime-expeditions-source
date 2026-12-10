local WaveNode = require(script.Parent.WaveNode)

local _UNIT_SPEED = 20
local SAMPLE_SPACING = 4
local NEARBY_SEARCH_RADIUS = 5
local MAX_SEARCH_DISTANCE = SAMPLE_SPACING * NEARBY_SEARCH_RADIUS

local Elite = setmetatable({}, { __index = WaveNode })
Elite.__index = Elite

export type Class = WaveNode.Class

function Elite.new(gameClass: WaveNode.Game): Class
    local self: Class = setmetatable(WaveNode.new(gameClass, script.Name) :: any, Elite) :: Class
    return self
end

function Elite.OnNodeArrived(self: Class, sectionCF: CFrame)
    local gameClass = self.GameClass
    gameClass.NodeArrived:Fire(script.Name)
    gameClass:SetPayloadSpeed(0)
    gameClass:SetStatus("Elite")
end

function Elite.GetNewWaveData(self: Class)
    return self.GameClass.MapData.EliteWaves or self.GameClass.Waves
end

return Elite
