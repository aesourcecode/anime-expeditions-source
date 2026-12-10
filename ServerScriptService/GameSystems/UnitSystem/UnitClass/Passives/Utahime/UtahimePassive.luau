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
local UPDATE_SIGNAL = Signal.new()
local GLOBAL_BUFFS = {}

local function canApplyBuff(unit: UnitClass.Class, otherUnit: UnitClass.Class): boolean
    if otherUnit == unit then
        return
    end
    if not unit or not next(unit) then
        return
    end
    if not otherUnit or not next(otherUnit) then
        return
    end
    if unit.IsDestroying or otherUnit.IsDestroying then
        return
    end
    if otherUnit:GetArchetype() ~= ARCHETYPE_TO_BUFF then
        return
    end
    if not unit:IsUnitInRange(otherUnit) then
        return
    end

    return true
end

local function getBuffValue(unit: UnitClass.Class, parameters: {}): number
    local buffPerUpgrade = parameters[1] and parameters[1] / 100 or 0.1
    local buffValue = buffPerUpgrade + (buffPerUpgrade * unit:GetUpgrade())
    local buffCap = 0.3
    return math.clamp(buffValue, buffPerUpgrade, buffCap)
end

local function createBuff(unit: UnitClass.Class, otherUnit: UnitClass.Class, parameters: {}): UnitClass.Buff
    if not canApplyBuff(unit, otherUnit) then
        return
    end

    GLOBAL_BUFFS[otherUnit] = unit:ApplyBuff(otherUnit, {
        Stat = "Damage",
        Type = "Multiply",
        Value = getBuffValue(unit, parameters),
        SourceText = "$" .. script.Name,
        RequiredArchetype = ARCHETYPE_TO_BUFF
    })

    -- The buff can end on its own (RequiredArchetype), so it stops being tracked when it
    -- does
    local appliedBuff = GLOBAL_BUFFS[otherUnit]
    appliedBuff.Maid.Untrack = function()
        if GLOBAL_BUFFS[otherUnit] == appliedBuff then
            GLOBAL_BUFFS[otherUnit] = nil
        end
    end

    GLOBAL_BUFFS[otherUnit].Maid.HostDestroying = unit.Destroying:Connect(function()
        GLOBAL_BUFFS[otherUnit]:Destroy()
        GLOBAL_BUFFS[otherUnit] = nil
        task.defer(UPDATE_SIGNAL.Fire, UPDATE_SIGNAL, unit, otherUnit)
    end)

    GLOBAL_BUFFS[otherUnit].Maid.HostMoved = unit.CFrameChanged:Connect(function()
        if not unit:IsUnitInRange(otherUnit) then
            GLOBAL_BUFFS[otherUnit]:Destroy()
            GLOBAL_BUFFS[otherUnit] = nil
            task.defer(UPDATE_SIGNAL.Fire, UPDATE_SIGNAL, unit, otherUnit)
        end
    end)

    GLOBAL_BUFFS[otherUnit].Maid.TargetDestroying = otherUnit.Destroying:Connect(function()
        GLOBAL_BUFFS[otherUnit]:Destroy()
        GLOBAL_BUFFS[otherUnit] = nil
    end)

    GLOBAL_BUFFS[otherUnit].Maid.TargetMoved = otherUnit.CFrameChanged:Connect(function()
        if not unit:IsUnitInRange(otherUnit) then
            GLOBAL_BUFFS[otherUnit]:Destroy()
            GLOBAL_BUFFS[otherUnit] = nil
        end
    end)

    return GLOBAL_BUFFS[otherUnit]
end

local function updateBuff(unit: UnitClass.Class, otherUnit: UnitClass.Class, parameters: {})
    if not canApplyBuff(unit, otherUnit) then
        return
    end

    local buff = GLOBAL_BUFFS[otherUnit] or createBuff(unit, otherUnit, parameters)
    local newBuffValue = getBuffValue(unit, parameters)

    if newBuffValue > buff:GetValue() then
        buff:SetValue(newBuffValue)

        GLOBAL_BUFFS[otherUnit].Maid.HostDestroying = unit.Destroying:Connect(function()
            GLOBAL_BUFFS[otherUnit]:Destroy()
            GLOBAL_BUFFS[otherUnit] = nil
            task.defer(UPDATE_SIGNAL.Fire, UPDATE_SIGNAL, unit, otherUnit)
        end)

        GLOBAL_BUFFS[otherUnit].Maid.HostMoved = unit.CFrameChanged:Connect(function()
            if not unit:IsUnitInRange(otherUnit) then
                GLOBAL_BUFFS[otherUnit]:Destroy()
                GLOBAL_BUFFS[otherUnit] = nil
                task.defer(UPDATE_SIGNAL.Fire, UPDATE_SIGNAL, unit, otherUnit)
            end
        end)

        GLOBAL_BUFFS[otherUnit].Maid.TargetDestroying = otherUnit.Destroying:Connect(function()
            GLOBAL_BUFFS[otherUnit]:Destroy()
            GLOBAL_BUFFS[otherUnit] = nil
        end)

        GLOBAL_BUFFS[otherUnit].Maid.TargetMoved = otherUnit.CFrameChanged:Connect(function()
            if not unit:IsUnitInRange(otherUnit) then
                GLOBAL_BUFFS[otherUnit]:Destroy()
                GLOBAL_BUFFS[otherUnit] = nil
            end
        end)
    end
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local gameClass: Types.GameClass = unit.GameClass
    local tracked = {}

    local function trackUnit(otherUnit: UnitClass.Class)
        if otherUnit == unit then
            return
        end
        if tracked[otherUnit] then
            return
        end
        tracked[otherUnit] = true

        updateBuff(unit, otherUnit, parameters)

        maid:Add(otherUnit.CFrameChanged:Connect(function()
            updateBuff(unit, otherUnit, parameters)
        end))

        if otherUnit.ArchetypeChanged then
            maid:Add(otherUnit.ArchetypeChanged:Connect(function()
                updateBuff(unit, otherUnit, parameters)
            end))
        end

        maid:Add(otherUnit.Destroying:Connect(function()
            tracked[otherUnit] = nil
        end))
    end

    -- track all units AND summons
    for _, otherUnit in gameClass:GetGamePlayerUnits(true) do
        trackUnit(otherUnit :: UnitClass.Class)
    end
    maid:Add(gameClass.UnitAdded:Connect(trackUnit))

    maid:Add(PassiveUtils:OnStatChanged(unit, "Range", function()
        PassiveUtils:CallOnUnitsInRange(unit, nil, function(otherUnit)
            updateBuff(unit, otherUnit, parameters)
        end)
    end))

    maid:Add(unit.Upgraded:Connect(function()
        PassiveUtils:CallOnUnitsInRange(unit, nil, function(otherUnit)
            updateBuff(unit, otherUnit, parameters)
        end)
    end))

    maid:Add(unit.CFrameChanged:Connect(function()
        PassiveUtils:CallOnUnitsInRange(unit, nil, function(otherUnit)
            updateBuff(unit, otherUnit, parameters)
        end)
    end))

    maid:Add(UPDATE_SIGNAL:Connect(function(fromUnit, otherUnit)
        if fromUnit == unit then
            return
        end
        if not unit:IsUnitInRange(otherUnit) then
            return
        end
        updateBuff(unit, otherUnit, parameters)
    end))
end
