return function(self, buffData)
    self:ConnectUnits(function(unit)
        local element = unit:GetElement()
        if not element then
            return
        end

        unit:ApplyBuff(unit, {
            Stat = element,
            Value = buffData.Value,
            Type = "Add",
            HideValueChanges = true
        })
    end)
end
