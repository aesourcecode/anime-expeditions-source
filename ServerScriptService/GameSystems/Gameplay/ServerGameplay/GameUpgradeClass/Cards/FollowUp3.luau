return function(self, cardInfo: {})
    local function createBat(unit)
        local unitData = { Asset = "YutaBatSpirit" }
        local unitId = nil
        local forcePlace = true

        local owner = unit:GetOwner()
        local gamePlayer = self.GameClass.GamePlayers[owner]
        if not gamePlayer then
            warn("no game player")
            return
        end

        local offset = CFrame.new(math.random(-3, 3), 0, math.random(-3, 3))
        local unitCFrame = unit:GetCFrame()

        local newUnit = gamePlayer:CreateUnit(unitData, unitId, unitCFrame * offset, forcePlace, {
            SelectedOnPlacement = false,
            IsClone = true
        })
        unit.Maid:Add(newUnit)

        gamePlayer:AddGameUnit(newUnit, { Init = true })
        newUnit:SetSellable(false)
        newUnit:SetUpgradeable(false)

        newUnit:SetOverridedStats({
            Damage = unit:GetStat("Damage") * cardInfo.BatDamageMulti,
            SPA = cardInfo.BatSPA,
            Range = unit:GetStat("Range") * cardInfo.BatRangeMulti
        })

        local attackCount = 0
        newUnit.Maid:Add(newUnit.AttackEnded:Connect(function()
            attackCount += 1
            if attackCount >= 3 then
                newUnit:Destroy()
            end
        end))
        self.GameClass.GameMaid:Add(newUnit)
    end

    self:ConnectUnits(function(unit)
        local followUpCount = 0
        local lastAttackId = nil

        unit.Maid:GiveTask(unit:BeforeDamageDealt(function(damageInfo)
            if damageInfo.AttackType ~= "FollowUp" then
                return
            end
            local isNewAttack = damageInfo.AttackId ~= lastAttackId
            if not isNewAttack then
                return
            end
            lastAttackId = damageInfo.AttackId
            followUpCount += 1
            if followUpCount % cardInfo.Value == 0 then
                createBat(unit)
            end
            return damageInfo
        end))
    end)
end
