local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local defaultParameters = {}

local BaseUnitClass = {}
BaseUnitClass.__index = BaseUnitClass

type BaseUnitClass = typeof(setmetatable({} :: {}, BaseUnitClass))
export type Class = BaseUnitClass & UnitClass.Class
export type Parameters = UnitClass.Parameters

function BaseUnitClass.new(params: UnitClass.Parameters?): Class
    local params: UnitClass.Parameters = TableUtils.Merge(defaultParameters, params or {})
    local self = setmetatable(UnitClass.new(params) :: any, BaseUnitClass) :: Class
    setmetatable(BaseUnitClass, UnitClass)
    self:UpdateStats()
    return self
end

-- Critical Chance less than or equal to 25% is truncated to 0% in competitive modes.
-- Adjusted before overrides and floors, like the rest of the calculated stats (see
-- Unit.CalculateStats)
function BaseUnitClass.CalculateStats(self: Class, baseStats: Types.UpgradeStats, parameters: {}): Types.UpgradeStats
    local stats = UnitUtils:GetCalculatedStats(baseStats, parameters)

    if stats.CritChance and stats.CritChance <= 25 then
        stats.CritChance = 0
    end

    return self:ApplyStatFloors(TableUtils.Merge(stats, self:GetOverridedStats()))
end

return BaseUnitClass
