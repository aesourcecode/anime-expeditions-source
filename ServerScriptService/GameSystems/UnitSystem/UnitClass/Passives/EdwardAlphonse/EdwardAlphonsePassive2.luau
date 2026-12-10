local ServerScriptService = game:GetService("ServerScriptService")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every enemy with max $AlchemyMark will:

- Skip $Understand and cycle through $Deconstruct and $Reconstruct only

When an enemy with max $AlchemyMark dies:

- Apply {1} $AlchemyMark on next attack {2} second cooldown
]]

return function(unit: UnitClass.Class, parameters, maid: UnitClass.Maid)
    local parameters = parameters or {}
    local nextAttackMarks = parameters[1] or 1
    local cooldown = parameters[2] or 5
    local canGainNextAttackMarks = true

    unit.EdwardSkipUnderstandAtMaxMarks = true

    maid:Add(unit.Takedown:Connect(function(_, enemy: UnitClass.Enemy)
        if not canGainNextAttackMarks then
            return
        end
        if not enemy or not next(enemy) then
            return
        end

        local markCapacity = (unit.EdwardAlchemyMarkCapacity or 0) + (unit.EdwardAlchemyMarkCapacityBonus or 0)
        if markCapacity <= 0 then
            return
        end
        if enemy:GetStatusEffectCount("AlchemyMark") < markCapacity then
            return
        end

        canGainNextAttackMarks = false
        unit.EdwardNextAlchemyMarks = math.max(unit.EdwardNextAlchemyMarks or 0, nextAttackMarks)

        maid:Add(unit.TimeManager:Delay(cooldown, function()
            canGainNextAttackMarks = true
        end))
    end))

    maid:Add(function()
        if unit and next(unit) then
            unit.EdwardSkipUnderstandAtMaxMarks = nil
            unit.EdwardNextAlchemyMarks = nil
        end
    end)
end
