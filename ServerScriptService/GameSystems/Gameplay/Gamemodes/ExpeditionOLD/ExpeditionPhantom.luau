local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local PhantomClass = require(ServerScriptService.GameSystems.PhantomSystem.PhantomUnitClass)

local DefaultParameters = {}

local ExpeditionPhantom = {}

ExpeditionPhantom.__index = ExpeditionPhantom

type ExpeditionPhantom = typeof(setmetatable({} :: {}, ExpeditionPhantom))
export type Class = ExpeditionPhantom & PhantomClass.Class
export type Parameters = UnitClass.Parameters

function ExpeditionPhantom.new(params: Parameters?): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params or {})
    local self = setmetatable(PhantomClass.new(params) :: any, ExpeditionPhantom) :: Class
    setmetatable(ExpeditionPhantom, PhantomClass)
    self.ClassName = "ExpeditionPhantom"
    return self
end

function ExpeditionPhantom.GetUnitData(self: Class): Types.UnitData?
    local unitId = self:GetUnitID()
    local unitData = self.Replica.Data.UnitData

    -- use replica data ideally, fallback to inventory if unit dat is missing. otherwise
    -- traits may show up incorrectly on unit during phantom placement
    if self.PlayerClass and (not unitData or not next(unitData)) then
        local playerUnitData = self.PlayerClass:GetUnitData(unitId)
        unitData = playerUnitData or unitData
    end

    local cloneUnitData = table.clone(unitData)
    if not table.isfrozen(cloneUnitData) then
        table.freeze(cloneUnitData)
    end

    return cloneUnitData
end

return ExpeditionPhantom
