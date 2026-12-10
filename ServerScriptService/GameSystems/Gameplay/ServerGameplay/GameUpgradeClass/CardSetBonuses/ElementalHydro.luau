local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

return function(self)
    local gameClass = self.GameClass
    local config = GameUpgradesInfo:GetBonus(script.Name)

    if not gameClass.MapClass:IsLoaded() then
        gameClass.MapClass.MapLoaded:Wait()
    end

    local payload = gameClass.MapClass:GetPayload()
    if not payload then
        return
    end

    local cf = payload and payload.PrimaryPart.CFrame
    local zone = ZoneClass.New({
        Size = config.Radius,
        CFrame = cf
    })
    zone:ConnectTargets(gameClass)
    self.CardMaid:GiveTask(zone)

    gameClass.Replica:FireAllClients("ElementalHydro", cf * CFrame.new(0, 3, 0))
    self.CardMaid:GiveTask(function()
        if gameClass and next(gameClass) and gameClass.Replica then
            gameClass.Replica:FireAllClients("ElementalHydro")
        end
    end)

    local slowedEnemies = {}

    local function slowEnemy(enemy)
        if slowedEnemies[enemy] then
            return
        end
        local cleanup = enemy:AddDebuff("Speed", config.SlowAmount / 100)
        slowedEnemies[enemy] = cleanup
        enemy.Maid:GiveTask(function()
            slowedEnemies[enemy]()
            slowedEnemies[enemy] = nil
        end)
    end

    local function unslowEnemy(enemy)
        if not slowedEnemies[enemy] then
            return
        end
        slowedEnemies[enemy]()
        slowedEnemies[enemy] = nil
    end

    self.CardMaid:GiveTask(zone.Entered:Connect(function(enemy)
        if not enemy or not next(enemy) or not enemy.Alive then
            return
        end
        slowEnemy(enemy)
    end))

    self.CardMaid:GiveTask(zone.Exited:Connect(function(enemy)
        unslowEnemy(enemy)
    end))
end
