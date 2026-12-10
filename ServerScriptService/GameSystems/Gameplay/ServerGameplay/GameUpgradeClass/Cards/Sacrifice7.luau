return function(self, cardData)
    for _, gamePlayer in self.GameClass.GamePlayers do
        local hotbar = gamePlayer.HotbarClass
        local filledSlots = {}
        for slotIndex = 1, hotbar:GetMaxSlots() do
            if hotbar:GetSlotData(slotIndex) then
                table.insert(filledSlots, slotIndex)
            end
        end
        if #filledSlots > 0 then
            local slotIndex = filledSlots[math.random(1, #filledSlots)]
            local unitId = hotbar:GetAssetIDFromSlotIndex(slotIndex)
            if unitId then
                local unitsToSell = gamePlayer:GetUnitsFromUnitID(unitId, true)
                for _, unit in unitsToSell do
                    gamePlayer:SellUnit(unit.ID)
                end
            end
            hotbar:ClearSlot(slotIndex)
        end
    end

    -- local candidates = {} for _, gamePlayer in self.GameClass.GamePlayers do local
    -- hotbar = gamePlayer.HotbarClass for slotIndex = 1, hotbar:GetMaxSlots() do if
    -- hotbar:GetSlotData(slotIndex) then table.insert(candidates, { GamePlayer =
    -- gamePlayer, SlotIndex = slotIndex }) end end end if #candidates <= 0 then return
    -- end

    -- local choice = candidates[math.random(1, #candidates)] local gamePlayer =
    -- choice.GamePlayer local hotbar = gamePlayer.HotbarClass local unitId =
    -- hotbar:GetAssetIDFromSlotIndex(choice.SlotIndex) if unitId then local unitsToSell =
    -- gamePlayer:GetUnitsFromUnitID(unitId, true) for _, unit in unitsToSell do
    -- gamePlayer:SellUnit(unit.ID) end end

    -- hotbar:ClearSlot(choice.SlotIndex)
end
