return function(self, cardData)
    local wavesRemaining = cardData.Value
    local resetOverrides = {}
    local isActive = true

    local function applyToUnit(unit)
        if not isActive then
            return
        end
        if not unit:IsFarm() then
            return
        end
        resetOverrides[unit] = unit:SetOverridedStats({ Farm = 0 })
    end

    self:ConnectUnits(applyToUnit)

    self.CardMaid:GiveTask(self.GameClass.WaveStarted:Connect(function()
        if not isActive then
            return
        end

        wavesRemaining -= 1
        if wavesRemaining > 0 then
            return
        end
        isActive = false

        for _, resetOverride in resetOverrides do
            if resetOverride then
                resetOverride()
            end
        end
        table.clear(resetOverrides)
    end))
end
