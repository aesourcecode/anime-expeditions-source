return function(self, buffData)
    self:ConnectUnits(function(unit)
        local archetype = unit:GetArchetype()
        if not archetype then
            return
        end

        unit:ApplyBuff(unit, {
            Stat = archetype,
            Value = buffData.Value,
            Type = "Add",
            HideValueChanges = true
        })
    end)
end
