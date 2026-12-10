local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    If a unit of the same type is placed within {1}% of this unit's range:
    - Merge these units
    - Increase shield damage by {2}
    - Gain +{3}% to all stats
    - Increase size by {4}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local buffs = {}
    const rangeMulti = parameters[1] and parameters[1] / 100 or 0.1
    const shieldDamage = parameters[2] or 1
    const statMulti = parameters[3] and parameters[3] / 100 or 0.1
    const sizeMulti = parameters[4] and parameters[4] / 100 or 0.1

    local newZone = PassiveUtils:CreateZone(unit, {
        DetectionMode = "Units",
        SizeMultiplier = rangeMulti,
        Color = Color3.new(1, 0.631373, 0.262745)
    })
    maid:Add(newZone)
    maid:Add(buffs)

    local function updateBuff()
        local mergeCount = unit:GetAttribute(script.Name) or 0
        if mergeCount <= 0 then
            return
        end

        local buffValue = statMulti * mergeCount
        for _, stat in { "Damage", "Range", "SPA", "HitboxSize" } do
            local buff = buffs[stat]
            if stat == "SPA" or stat == "HitboxSize" then
                buffValue = -buffValue
            end

            if not buff then
                buffs[stat] = unit:ApplyBuff(unit, {
                    Stat = stat,
                    Type = "Multiply",
                    Value = buffValue,
                    SourceText = "$" .. script.Name
                })
                continue
            end

            if buff:GetValue() ~= buffValue then
                buff:SetValue(buffValue)
            end
        end
    end

    local function updateScale()
        local mergeCount = unit:GetAttribute(script.Name) or 0
        local newScale = 1 + (sizeMulti * mergeCount)
        local oldScale = unit:GetScale()
        unit:ScaleTo(newScale)

        local offset = (35 * sizeMulti) * (newScale - oldScale)
        local newCFrame = unit:GetCFrame() * CFrame.new(0, offset, 0)
        unit:SetCFrame(newCFrame, true)
    end

    local function merge(otherUnit)
        if otherUnit:GetUnitName() ~= unit:GetUnitName() then
            return
        end
        if otherUnit == unit then
            return
        end
        if otherUnit:IsClone() then
            return
        end
        if (otherUnit:GetAttribute(script.Name) or 0) >= 3 then
            return
        end

        local otherUnitScale = otherUnit:GetAttribute(script.Name) or 1
        local otherUnitName = otherUnit:GetUnitName()
        local otherGamePlayer = gameClass:GetGamePlayer(otherUnit:GetOwner())
        otherUnit:Destroy()

        -- Increment placement limit
        if otherGamePlayer then
            otherGamePlayer:IncrementUnitPlacementCount(otherUnitName)
        end

        local oldValue = unit:GetAttribute(script.Name) or 0
        unit:SetAttribute(script.Name, oldValue + otherUnitScale)

        updateBuff()
        updateScale()
    end

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local mergeCount = unit:GetAttribute(script.Name) or 0
        local shieldDamage = 1 + (mergeCount * shieldDamage)
        damageInfo.ShieldDamage = shieldDamage
        return damageInfo
    end))

    maid:Add(task.defer(function()
        unit.MatchTimeManager:Wait(1)
        for _, otherUnit in newZone.Inside do
            merge(otherUnit)
        end

        maid:Add((newZone.Entered :: UnitClass.Signal<UnitClass.Class>):Connect(function(otherUnit: UnitClass.Class)
            merge(otherUnit)
        end))
    end))
end
