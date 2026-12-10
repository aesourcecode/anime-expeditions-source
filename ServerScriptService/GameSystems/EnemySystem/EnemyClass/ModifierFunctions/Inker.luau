local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local MaidClass = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local ModifierName = "Inked"

local function setPlayersInked(gameClass, isInked: boolean)
    local value = if isInked then true else nil
    for _, player in gameClass:GetPlayers() do
        Nodes.APPLY_FISHING_MODIFIER:InvokeSelf(player, ModifierName, value)
    end
end

-- On spawn, applies the Inked fishing modifier to all players (ref-counted across
-- Inkers). The spawn-time ink is the activation; if cancelled this Inker never inks.
-- Suppression releases this Inker's ink and release restores it, without a new
-- activation.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local gameClass = enemy.GameClass
    if not gameClass then
        return
    end

    local attempted = false
    local granted = false
    local inked = false

    modifier:WhileActive(function(activeMaid)
        -- Spawned suppressed: the spawn activation waits for the first release.
        if not attempted then
            attempted = true
            modifier:Try("Spawn", nil, function()
                granted = true
            end)
        end
        if not granted then
            return
        end

        inked = true
        gameClass.InkerCount = (gameClass.InkerCount or 0) + 1
        setPlayersInked(gameClass, true)

        -- Suppressed, enemy destroyed, or modifier removed: release this Inker's count;
        -- un-ink when none are left.
        activeMaid:Add(function()
            if not inked then
                return
            end
            inked = false
            gameClass.InkerCount = math.max(0, (gameClass.InkerCount or 1) - 1)
            if gameClass.InkerCount == 0 then
                setPlayersInked(gameClass, false)
            end
        end)
    end)

    maid.InkerPlayerAdded = gameClass.GamePlayerAdded:Connect(function(gamePlayer)
        if not inked then
            return
        end
        if (gameClass.InkerCount or 0) <= 0 then
            return
        end
        Nodes.APPLY_FISHING_MODIFIER:InvokeSelf(gamePlayer.Player, ModifierName, true)
    end)
end
