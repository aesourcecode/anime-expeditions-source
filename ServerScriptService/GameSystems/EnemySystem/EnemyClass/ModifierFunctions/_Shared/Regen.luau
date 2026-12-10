local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local MaidClass = require("@packages/Maid")
local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local TICK_INTERVAL = 1

-- Shared body for Regen1..Regen4. Each tick heals RegenPerTick% of max health and is an
-- activation, so it can be gated (e.g. AizenPassive3). Status effects with CancelRegen
-- still suppress it. The non-modifier regen bonus (Enemy.AddRegen) stays in
-- Enemy.UpdateRegen.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local regenPercent: number = (modifier.Data.RegenPerTick or 0) / 100
    if regenPercent <= 0 then
        return
    end

    modifier:OnInterval(TICK_INTERVAL, function()
        if not enemy or not next(enemy) or not enemy.Alive then
            return
        end
        if EnemyUtils:IsRegenCancelled(enemy.Replica.Data) then
            return
        end

        local currentHealth = enemy:GetHealth()
        local maxHealth = enemy:GetMaxHealth()
        if currentHealth >= maxHealth then
            return
        end

        local newHealth = math.min(maxHealth, currentHealth + maxHealth * regenPercent)
        local healedAmount = newHealth - currentHealth

        enemy:SetHealth(newHealth)
        enemy:DisplayDamageIndicator("Reg", healedAmount)
    end)
end
