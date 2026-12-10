local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit has $VegetaMeter, starting at 0. On $Takedowns within this unit's range:
- Increase $VegetaMeter by {1}

If another unit $Transforms within this unit's range:
- Reset $VegetaMeter stacks to {2}
- Increase this unit's damage by {3}%

At {4} $VegetaMeter stacks:
- Transform this unit into $VegetaSuper
- Decrease SPA by {5}%
- Increase Critical Damage by {6}%
- Increase Critical Chance by {7}%
]]

local function getTransformationName(unit: UnitClass.Class)
    local transformationName = "VegetaTransformation"
    local skinName = unit:GetSkinName()

    if skinName == "VegetaBallinSkin" then
        transformationName = "VegetaBallinTransformation"
    end

    return transformationName
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local startingPatience = parameters[1] or 10
    local patienceDecreasePerTakedown = parameters[2] or 1
    local transformDamageBonus = parameters[3] and parameters[3] / 100 or 0.01

    local damageIncrease = parameters[4] and parameters[4] / 100 or 0.1
    local critDamageIncrease = parameters[5] or 50
    local critChanceIncrease = parameters[6] or 100

    local connections = {}

    local newMeter = unit:GetMeter(script.Name, {
        DisplayName = "Patience",
        MaxValue = startingPatience,
        Value = startingPatience,
        FillGradient = "Purple",
        Passive = parameters.Passive
    })
    maid:Add(newMeter)

    maid:Add(unit.Takedown:Connect(function()
        if newMeter and next(newMeter) then
            newMeter:Remove(patienceDecreasePerTakedown)
        end
    end))

    local function onUnitAdded(otherUnit: UnitClass.Class)
        if connections[otherUnit] then
            return
        end
        local unitConnections = {}

        table.insert(
            unitConnections,
            otherUnit.Takedown:Connect(function()
                if otherUnit == unit then
                    return
                end
                if not unit:IsUnitInRange(otherUnit) then
                    return
                end

                if newMeter and next(newMeter) then
                    newMeter:Remove(patienceDecreasePerTakedown)
                end
            end)
        )

        table.insert(
            unitConnections,
            otherUnit.Transformed:Connect(function(transformationName: string)
                if not transformationName then
                    return
                end
                if otherUnit == unit then
                    return
                end
                if not unit:IsUnitInRange(otherUnit) then
                    return
                end

                local newBuff = unit:ApplyBuff(otherUnit, {
                    Stat = "Damage",
                    Type = "Multiply",
                    Value = transformDamageBonus,
                    SourceText = "$" .. script.Name
                })
                maid[`{script.Name}_{otherUnit.ID}_Transformation`] = newBuff

                if newMeter and next(newMeter) then
                    newMeter:Empty()
                end
            end)
        )
        connections[otherUnit] = unitConnections
    end

    local function onUnitRemoved(otherUnit: UnitClass.Class)
        if not connections[otherUnit] then
            return
        end
        for _, connection in connections[otherUnit] do
            connection:Disconnect()
        end
        connections[otherUnit] = nil
    end

    maid:Add(PassiveUtils:ConnectUnitAddedInRange(unit, { IncludePlacedUnits = true }, function(otherUnit)
        onUnitAdded(otherUnit)
    end))

    maid:Add(PassiveUtils:ConnectUnitRemovedInRange(unit, nil, function(otherUnit)
        onUnitRemoved(otherUnit)
    end))

    onUnitAdded(unit)

    maid:Add(function()
        for _, unitConnections in connections do
            for _, connection in unitConnections do
                connection:Disconnect()
            end
        end
        table.clear(connections)
    end)

    local function transformationCallback()
        unit:ApplyBuff(unit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = damageIncrease,
            SourceText = "$" .. script.Name
        })

        unit:ApplyBuff(unit, {
            Stat = "CritDamage",
            Type = "Add",
            Value = critDamageIncrease,
            SourceText = "$" .. script.Name
        })

        unit:ApplyBuff(unit, {
            Stat = "CritChance",
            Type = "Add",
            Value = critChanceIncrease,
            SourceText = "$" .. script.Name
        })
    end

    maid:Add(newMeter.Emptied:Once(function()
        local transformationData = {
            TransformationName = getTransformationName(unit),
            VFXName = "GokuSS1",
            SkillName = "Skill4",
            CancelAttack = true,
            Maid = maid
        }
        newMeter:Destroy()
        newMeter = nil
        unit:Transform(transformationData, transformationCallback)
    end))
end
