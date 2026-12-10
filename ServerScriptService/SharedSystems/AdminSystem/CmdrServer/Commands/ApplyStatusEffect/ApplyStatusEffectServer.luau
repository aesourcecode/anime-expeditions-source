local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)
local StatusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)

return function(context, effectName: string)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame then
        return `Player {player.Name} is not in a game`
    end

    local effectClass = StatusEffectClass.GetClass(effectName)
    local appliedCount = 0

    for _, enemy in currentGame.Enemies do
        if not enemy.Alive then
            continue
        end

        local statusEffect = effectClass.new(enemy, {
            EffectName = effectName,
            IgnoreCooldown = true,
            IgnoreApplyCount = true,
            TimeManager = enemy.TimeManager
        })

        if statusEffect:CanApply() then
            statusEffect:Apply()
            -- local instanceCount = 0 for _, effect in enemy.StatusEffects do if
            -- effect.EffectName == "Wet" then instanceCount += 1 end end

            -- print("id", enemy:GetId(), "replica", enemy:GetStatusEffectCount("Wet"),
            -- "instances", instanceCount)
            appliedCount += 1
        else
            statusEffect:Destroy()
        end
    end

    return `Applied {effectName} to {appliedCount} enemies`
end
