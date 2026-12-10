local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local TRIGGER = "Wet"
local HEAL_PERCENT_OF_MAX = 0.5

-- When Wet is applied: heal up to 50% of max health (never lowers HP) and remove own
-- crowd control.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:OnEvent(enemy.StatusEffectAdded, function()
        local maxHealth = enemy:GetMaxHealth()
        local floorHealth = maxHealth * HEAL_PERCENT_OF_MAX
        if enemy:GetHealth() < floorHealth then
            enemy:SetHealth(floorHealth)
        end

        for _, effect in enemy.StatusEffects do
            if not effect or not next(effect) then
                continue
            end
            if effect.EffectName == TRIGGER then
                continue
            end

            local effectInfo = Information.StatusEffects.Effects[effect.EffectName]
            if not effectInfo then
                continue
            end

            local tags = effectInfo.Tags or {}
            if table.find(tags, "SoftCrowdControl") or table.find(tags, "HardCrowdControl") then
                effect:Destroy()
            end
        end
    end, function(effectName)
        return effectName == TRIGGER
    end, "Cleanse")
end
