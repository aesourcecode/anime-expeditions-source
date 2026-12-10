local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

return function(self)
    local config = GameUpgradesInfo:GetBonus(script.Name)
    local lastFired = -config.Cooldown
    self.GameClass:ReplicateUnitVFX("Sabo", "Skill3")

    self:ConnectUnits(function(unit)
        if unit:GetElement() ~= "Flame" then
            return
        end

        self.CardMaid:GiveTask(unit.AttackEnded:Connect(function()
            if self.GameClass.TimeManager.Time - lastFired < config.Cooldown then
                return
            end
            if math.random(1, 100) > config.Chance then
                return
            end

            local enemy = unit:FindTarget()
            local enemyCF = enemy and enemy:GetCFrame()
            if not enemy or not enemyCF then
                return
            end

            lastFired = self.GameClass.TimeManager.Time

            self.GameClass.Replica:FireAllClients("ElementalFlame", enemyCF)
            PassiveUtils:CallOnEnemiesInRange(unit, { Range = 9, Origin = enemyCF }, function(enemy)
                if not PassiveUtils:IsValidEnemy(enemy) then
                    return
                end

                unit:DamageEnemy(enemy, {
                    Damage = unit:GetDamage() * (config.DamageMultiplier or 0.1),
                    AttackType = "Extra"
                })
            end)
        end))
    end)
end
