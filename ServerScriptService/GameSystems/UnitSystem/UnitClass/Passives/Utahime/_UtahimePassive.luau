local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Buff all Magical type units within range from 5-30%. Each upgrade will increase the buff quality by {1}%
]]

local ARCHETYPE_TO_BUFF = "Magical"
local BUFF_SOURCE = "$" .. script.Name
local UPDATE_SIGNAL = Signal.new()
local DEFEARED_UPDATE_DATA = {} :: { [UnitClass.Class]: { Value: number?, Thread: thread } }

local function canApplyBuff(unit: UnitClass.Class, otherUnit: UnitClass.Class): boolean
    if not unit or not next(unit) then
        return false
    end
    if not otherUnit or not next(otherUnit) then
        return false
    end
    if otherUnit:GetArchetype() ~= ARCHETYPE_TO_BUFF then
        return false
    end
    return true
end

local function getBuffValue(unit: UnitClass.Class, parameters: {}): number
    local buffPerUpgrade = parameters[1] and parameters[1] / 100 or 0.1
    local buffValue = buffPerUpgrade + (buffPerUpgrade * unit:GetUpgrade())
    local buffCap = 0.3
    return math.clamp(buffValue, buffPerUpgrade, buffCap)
end

local function findBuff(otherUnit: UnitClass.Class): UnitClass.Buff?
    for _, buff in otherUnit.ReceivedBuffs do
        if buff.Replica.Data.Source == BUFF_SOURCE then
            return buff
        end
    end
end

local function createBuff(unit: UnitClass.Class, otherUnit: UnitClass.Class, parameters: {}): UnitClass.Buff
    if not canApplyBuff(unit, otherUnit) then
        return
    end

    local newBuff = unit:ApplyBuff(otherUnit, {
        Stat = "Damage",
        Type = "Multiply",
        Value = getBuffValue(unit, parameters),
        SourceText = "$" .. script.Name
    })

    newBuff.Maid:Add(function()
        task.defer(UPDATE_SIGNAL.Fire, UPDATE_SIGNAL)
    end)

    return newBuff
end

local function updateBuff(unit: UnitClass.Class, otherUnit: UnitClass.Class, parameters: {})
    local newBuffValue = getBuffValue(unit, parameters)
    local buff = findBuff(otherUnit) or createBuff(unit, otherUnit, parameters)
    if not buff or buff:GetValue() > newBuffValue then
        return
    end

    buff:SetValue(newBuffValue)
    buff.Maid.Cleanup = unit.Destroying:Once(function()
        buff:Destroy()
    end)
end

local function deferUpdate(unit: UnitClass.Class, otherUnit: UnitClass.Class, parameters: {})
    local newBuffValue = getBuffValue(unit, parameters)
    if not DEFEARED_UPDATE_DATA[otherUnit] then
        DEFEARED_UPDATE_DATA[otherUnit] = {}
    end

    if DEFEARED_UPDATE_DATA[otherUnit].Value and DEFEARED_UPDATE_DATA[otherUnit].Value < newBuffValue then
        pcall(task.cancel, DEFEARED_UPDATE_DATA[otherUnit].Thread)
        DEFEARED_UPDATE_DATA[otherUnit].Thread = nil
        DEFEARED_UPDATE_DATA[otherUnit].Value = newBuffValue
    end

    DEFEARED_UPDATE_DATA[otherUnit].Value = newBuffValue
    DEFEARED_UPDATE_DATA[otherUnit].Thread = task.defer(function()
        updateBuff(unit, otherUnit, parameters)
        table.clear(DEFEARED_UPDATE_DATA[otherUnit])
    end)
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    PassiveUtils:ConnectUnitAddedInRange(unit, { IncludePlacedUnits = true }, function(otherUnit)
        deferUpdate(unit, otherUnit, parameters)
    end)

    PassiveUtils:OnStatChanged(unit, "Range", function()
        PassiveUtils:CallOnUnitsInRange(unit, nil, function(otherUnit)
            deferUpdate(unit, otherUnit, parameters)
        end)
    end)

    unit.Upgraded:Connect(function()
        PassiveUtils:CallOnUnitsInRange(unit, nil, function(otherUnit)
            deferUpdate(unit, otherUnit, parameters)
        end)
    end)

    unit.Maid:Add(UPDATE_SIGNAL:Connect(function()
        print("Update fired")
        PassiveUtils:CallOnUnitsInRange(unit, nil, function(otherUnit)
            deferUpdate(unit, otherUnit, parameters)
        end)
    end))
end
