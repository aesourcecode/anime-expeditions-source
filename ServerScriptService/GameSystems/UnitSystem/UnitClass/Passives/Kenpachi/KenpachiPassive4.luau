local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    After {1} $Takedowns enter Berserk State for {2} seconds:
    - Increase DMG by {3}%
    - Decrease SPA by {4}%
    - Apply $Dismember on every attack
]]

local BERSERK_ATTRIBUTE = "KenpachiBerserk"

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local takedowns = parameters[1] or 10
    local duration = parameters[2] or 10
    local damageMulti = parameters[3] and parameters[3] / 100 or 0.2
    local spaMulti = parameters[4] and parameters[4] / 100 or 0.2

    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Takedowns",
        MaxValue = takedowns,
        FillGradient = "Secret",
        Passive = parameters.Passive
    })
    maid:Add(newCounter)

    maid:Add(unit.Takedown:Connect(function()
        newCounter:Add(1)
    end))

    local berserkStateMaid = Maid.new()
    maid:Add(berserkStateMaid)

    maid:Add(newCounter.Maxed:Connect(function()
        berserkStateMaid:Destroy()
        newCounter:Empty()
        newCounter:Pause()

        unit.Transformed:Fire(nil)
        unit.Transformed:Fire(script.Name)

        -- Read by other units' passives ($UnohanaPassive2). Cleared however Berserk ends:
        -- timing out, a new Berserk, the unit being removed or its passives refreshing
        unit:SetAttribute(BERSERK_ATTRIBUTE, true)
        berserkStateMaid:Add(function()
            if next(unit) and unit:IsActive() then
                unit:SetAttribute(BERSERK_ATTRIBUTE, nil)
            end
        end)

        local damageBuff = unit:ApplyBuff(unit, {
            Stat = "Damage",
            Value = damageMulti,
            Type = "Multiply",

            Duration = duration,
            Source = unit,
            SourceText = "$" .. script.Name
        })
        berserkStateMaid:Add(damageBuff)

        berserkStateMaid:Add(unit:ApplyBuff(unit, {
            Stat = "SPA",
            Value = -spaMulti,
            Type = "Multiply",

            Duration = duration,
            Source = unit,
            SourceText = "$" .. script.Name
        }))

        berserkStateMaid:Add(unit:BeforeDamageDealt(function(damageInfo)
            if not damageInfo.Enemy then
                return
            end
            if damageInfo.AttackType == "Extra" or damageInfo.AttackType == "Zone" then
                return
            end
            unit:ApplyStatusEffect(damageInfo.Enemy, "Dismember")
        end))

        berserkStateMaid:Add(unit.TimeManager:delay(duration, function()
            newCounter:Resume()
            berserkStateMaid:Destroy()
            unit.Transformed:Fire(nil)
        end))
    end))
end
