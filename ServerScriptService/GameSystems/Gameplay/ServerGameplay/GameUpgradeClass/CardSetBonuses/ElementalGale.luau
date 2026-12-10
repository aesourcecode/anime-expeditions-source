local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StatusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local gameClass = self.GameClass
    local config = GameUpgradesInfo:GetBonus(script.Name)
    local lastFired = -config.Cooldown
    local pendingCheck = false

    if not gameClass.MapClass:IsLoaded() then
        gameClass.MapClass.MapLoaded:Wait()
    end

    local payload = gameClass.MapClass:GetPayload()
    if not payload then
        return
    end

    local function applyKnockback(enemy)
        gameClass.Replica:FireAllClients("ElementalGale", payload.PrimaryPart.CFrame, enemy:GetCFrame())

        local statusEffect = StatusEffectClass.GetClass("Knockback").new(enemy, {
            EffectName = "Knockback",
            Source = "Game",
            Damage = 0,
            TimeManager = gameClass.TimeManager,
            Duration = config.KnockbackDuration,
            IgnoreCooldown = true
        })
        if statusEffect:CanApply() then
            statusEffect:Apply()
            return statusEffect
        end
        statusEffect:Destroy()
        return false
    end

    local zone = ZoneClass.New({
        Size = config.Radius,
        CFrame = payload.PrimaryPart.CFrame
    })
    zone:ConnectTargets(gameClass)
    self.CardMaid:GiveTask(zone)

    self.CardMaid:GiveTask(zone.Entered:Connect(function(enemy)
        if not enemy or not next(enemy) or not enemy.Alive then
            return
        end

        if gameClass.TimeManager.Time - lastFired < config.Cooldown then
            if pendingCheck then
                return
            end
            pendingCheck = true

            local remaining = config.Cooldown - (gameClass.TimeManager.Time - lastFired)
            gameClass.TimeManager:Delay(
                remaining,
                function() -- Delay in case no enemy enters zone while cooldown clears, kinda trash but idek
                    pendingCheck = false
                    if not gameClass or not next(gameClass) or not gameClass.TimeManager then
                        return
                    end
                    if gameClass.TimeManager.Time - lastFired < config.Cooldown then
                        return
                    end

                    lastFired = gameClass.TimeManager.Time
                    for insideEnemy in zone.Inside do
                        if
                            insideEnemy
                            and typeof(insideEnemy) == "table"
                            and next(insideEnemy)
                            and insideEnemy.Alive
                        then
                            applyKnockback(insideEnemy)
                        end
                    end
                end
            )
            return
        end

        lastFired = gameClass.TimeManager.Time
        applyKnockback(enemy)
    end))
end
