local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

return function(self)
    local config = GameUpgradesInfo:GetBonus(script.Name)
    local lastFired = -config.Cooldown
    self.GameClass:ReplicateUnitVFX("DianeEVO", "Skill3")

    self:ConnectUnits(function(unit)
        if unit:GetElement() ~= "Terra" then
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
            if not enemy then
                return
            end

            lastFired = self.GameClass.TimeManager.Time

            local attackThread = task.spawn(function()
                PassiveUtils:FollowUp(unit, "RockStorm", -1, {
                    Damage = unit:GetDamage() * (config.Damage / 100),
                    VFXName = "DianeEVO",
                    HitboxType = "Single"
                })
            end)
            unit.Maid:Add(attackThread)
        end))
    end)
end
