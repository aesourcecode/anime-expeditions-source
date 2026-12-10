return function(self, cardData)
    self.GameClass.GameModifiers:AddModifier("Traitless")

    self:ConnectUnits(function(unit)
        unit:UpdateStats()
        unit:UpdatePassives()
    end)
end
