local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On activation:
- Lady Giant alters her size to Giant Form for the next {4} $RegularAttacks:
- Damage is increased by {1}%
- SPA is increased by {2}%
- Range is increased by {3}%
]]

local Ability = {}

local function getBuffValue(index: number, parameters: {})
    return parameters[index] and parameters[index] / 100 or 0.2
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class)
    local activeBuffs = {}
    local attacksDuration = parameters[4] or 4
    local _owner = unit:GetOwner()

    local newCFrame = unit:GetCFrame() * CFrame.new(0, 0.5, 0)
    unit:StopVFX()
    unit:SetCFrame(newCFrame, true)
    unit:ScaleTo(1.2)

    -- Reset Size
    abilityMaid:Add(function()
        if unit.Replica.Destroyed then
            return
        end

        local newCFrame = unit:GetCFrame() * CFrame.new(0, -0.5, 0)
        unit:StopVFX()
        unit:SetCFrame(newCFrame, true)
        unit:ScaleTo(1)
    end)

    -- Apply buffs
    for index, stat in { "Damage", "SPA", "Range" } do
        local buff = unit:ApplyBuff(unit, {
            Value = getBuffValue(index, parameters),
            Stat = stat,
            Type = "Multiply",
            SourceText = "$" .. script.Name
        })
        table.insert(activeBuffs, buff)
    end
    abilityMaid:Add(activeBuffs)

    -- Replicate state
    unit.Replica:Set({ "CurrentForm" }, "Giant")
    abilityMaid:Add(function()
        unit.Replica:Set({ "CurrentForm" }, nil)
    end)

    -- Duration
    local newCounter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        Value = attacksDuration,
        MaxValue = attacksDuration,
        FillGradient = "GeoBrown"
    })

    abilityMaid:Add(newCounter)

    abilityMaid:Add(unit.AttackEnded:Connect(function(skillName, attackType)
        if attackType ~= "Default" then
            return
        end
        newCounter:Add(-1)
    end :: UnitClass.AttackListener))

    abilityMaid:Add(newCounter.Emptied:Connect(function()
        abilityMaid:Destroy()
    end))
end

return Ability
