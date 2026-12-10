local ServerScriptService = game:GetService("ServerScriptService")

local MaidClass = require("@packages/Maid")

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

-- When health drops to HealthThreshold%, swaps model to TransformationName and heals to
-- full. Fires once. If the activation is cancelled, it retries on the next HealthChanged
-- (i.e. once it leaves Aizen's range and is hit).
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local threshold = modifier.Data.HealthThreshold / 100
    local transformationName = modifier.Data.TransformationName

    local connection
    connection = modifier:OnEvent(enemy.HealthChanged, function()
        enemy:SetModelName(transformationName)
        enemy:SetHealthRaw(enemy:GetMaxHealth())

        if connection then
            connection:Disconnect()
            connection = nil
        end
    end, function()
        return enemy:GetRemainHealthPercent() <= threshold
    end, "Transform")

    -- Crossing the threshold while suppressed uses the transformation up
    maid:Add(enemy.HealthChanged:Connect(function()
        if not connection or not modifier:IsSuppressed() then
            return
        end
        if enemy:GetRemainHealthPercent() > threshold then
            return
        end

        connection:Disconnect()
        connection = nil
    end))
end
