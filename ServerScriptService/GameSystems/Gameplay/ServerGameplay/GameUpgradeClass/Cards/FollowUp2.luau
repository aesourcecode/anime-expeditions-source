local quickenedAttacks = setmetatable({}, { __mode = "k" })

return function(self, cardInfo: {})
    self.GameClass:ReplicateUnitVFX("Frieren", "Voltraak")

    self:ConnectUnits(function(unit)
        local queuedAttack = nil

        unit.Maid:GiveTask(unit.AttackEnded:Connect(function(skillName, attackType, attackData)
            if attackType ~= "Default" and attackType ~= "FollowUp" then
                return
            end
            if attackData and quickenedAttacks[attackData.AttackParams] then
                return
            end
            if math.random() > cardInfo.Value / 100 then
                return
            end
            if queuedAttack then
                return
            end

            local attackInfo = {
                AttackType = "FollowUp",
                VFXName = "Frieren",
                Damage = unit:GetDamage() * cardInfo.DamageMulti
            }

            quickenedAttacks[attackInfo] = true
            queuedAttack = unit:QueueAttack("Voltraak", attackInfo, -1)
            queuedAttack.Maid:Add(function()
                queuedAttack = nil
            end)
        end))
    end)
end
