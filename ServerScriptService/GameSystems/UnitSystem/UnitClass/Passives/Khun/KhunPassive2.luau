local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
--[[
    Attached $KhunCubes will:
    - Increase Damage by {1}%
    - Increase Range by {2}%
    Bonuses stack (additively) if $KhunCubes are within range of eachother.
]]

local sharedStates = {}

local function getAllCubes(gameClass: Types.GameClass)
    local list = {}
    if not gameClass then
        return list
    end

    local unitList = gameClass:GetGamePlayerUnits() :: { [string]: UnitClass.Class }
    for _, otherUnitClass in unitList do
        if not otherUnitClass.ActiveCubes then
            continue
        end
        for _, cube in otherUnitClass.ActiveCubes do
            table.insert(list, cube)
        end
    end

    return list
end

local function getLinkCount(cubeData, allCubes)
    local count = 1
    local cubeCFrame = cubeData.CubeUnit:GetCFrame()
    if not cubeCFrame then
        return count
    end

    local cubePosition = cubeCFrame.Position
    local linkRange = cubeData.CubeUnit:GetStat("Range")
    for _, otherData in allCubes do
        if otherData == cubeData then
            continue
        end

        local otherCFrame = otherData.CubeUnit:GetCFrame()
        if otherCFrame and (otherCFrame.Position - cubePosition).Magnitude <= linkRange then
            count += 1
        end
    end
    return count
end

local function getSourceUnit(sharedBuffs): UnitClass.Class?
    for sourceUnit in sharedBuffs.Units do
        return sourceUnit
    end
    return nil
end

local function updateBuffs(sharedBuffs, gameClass)
    local sourceUnit = getSourceUnit(sharedBuffs)
    if not sourceUnit then
        return
    end

    local activeCubes = getAllCubes(gameClass)
    local desiredStacks = {}

    for _, cubeData in activeCubes do
        local targetUnit = cubeData.TargetUnit
        if not targetUnit then
            continue
        end
        desiredStacks[targetUnit] = (desiredStacks[targetUnit] or 0) + getLinkCount(cubeData, activeCubes)
    end

    for targetUnit, targetBuffs in sharedBuffs.ActiveBuffData do
        if desiredStacks[targetUnit] then
            continue
        end
        for _, buff in targetBuffs do
            buff:Destroy()
        end
        sharedBuffs.ActiveBuffData[targetUnit] = nil
    end

    for targetUnit, stacks in desiredStacks do
        local targetBuffs = sharedBuffs.ActiveBuffData[targetUnit]

        if not targetBuffs then
            targetBuffs = {}
            sharedBuffs.ActiveBuffData[targetUnit] = targetBuffs
        end

        for statName, multiplier in sharedBuffs.Buffs do
            local newValue = stacks * multiplier
            local currentBuff = targetBuffs[statName]
            if currentBuff then
                currentBuff:SetValue(newValue)
            else
                targetBuffs[statName] = sourceUnit:ApplyBuff(targetUnit, {
                    Stat = statName,
                    Type = "Multiply",
                    Value = newValue,
                    SourceText = "$" .. script.Name
                })
            end
        end
    end
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local gameClass: Types.GameClass = unit.GameClass

    local sharedBuffs = sharedStates[gameClass]
    if not sharedBuffs then
        sharedBuffs = {
            Units = {},
            ActiveBuffData = {},
            Buffs = {
                Damage = parameters[1] and parameters[1] / 100 or 0.1,
                Range = parameters[2] and parameters[2] / 100 or 0.1
            }
        }
        sharedStates[gameClass] = sharedBuffs
    end
    sharedBuffs.Units[unit] = true

    local function onChanged()
        updateBuffs(sharedBuffs, gameClass)
    end

    maid:Add(function()
        sharedBuffs.Units[unit] = nil
        for _, targetBuffs in sharedBuffs.ActiveBuffData do
            for _, buff in targetBuffs do
                buff:Destroy()
            end
        end
        table.clear(sharedBuffs.ActiveBuffData)
        if next(sharedBuffs.Units) then
            updateBuffs(sharedBuffs, gameClass)
        else
            sharedStates[gameClass] = nil
        end
    end)

    maid:Add(unit:GetSignal("CubeAdded"):Connect(onChanged))
    maid:Add(unit:GetSignal("CubeRemoved"):Connect(onChanged))

    updateBuffs(sharedBuffs, gameClass)
end
