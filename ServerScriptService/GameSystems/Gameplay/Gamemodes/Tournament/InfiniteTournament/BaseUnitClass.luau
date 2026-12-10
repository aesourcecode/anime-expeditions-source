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
    return self
end

-- Critical Chance less than or equal to 25% is truncated to 0% in competitive modes.
function BaseUnitClass.CalculateCrit(self: Class, damageParams: Types.DamageInfo): Types.DamageInfo
    if damageParams.IsCrit == nil and damageParams.Damage then
        local currentStats = table.clone(self:GetCurrentStats())
        local critChance = currentStats.CritChance or 0

        if critChance <= 25 then
            critChance = 0
        end

        damageParams.IsCrit = UnitUtils:IsCrit(critChance, damageParams)
        damageParams.Damage = damageParams.IsCrit and self:GetCritDamage(damageParams.Damage) or damageParams.Damage
        return damageParams
    end
    return damageParams
end

-- Critical Damage is decreased from 100% multiplier to 50% multiplier in **ALL**
-- competitive modes.
function BaseUnitClass.GetCritDamage(self: Class, baseDamage: number?)
    local currentStats = self:GetCurrentStats()
    local damage = baseDamage or currentStats.Damage or 0
    local critDamage = currentStats.CritDamage or 0

    critDamage = math.max(critDamage - 50, 0)

    return damage * (1 + (critDamage / 100))
end

return BaseUnitClass
