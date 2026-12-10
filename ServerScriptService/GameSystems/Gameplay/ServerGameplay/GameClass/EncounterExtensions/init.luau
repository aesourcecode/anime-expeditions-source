local Extensions = {}

-- Runs one handler step so a failing extension can't break the match or its rewards.
local function try(name: string, step: string, callback: (...any) -> ...any, ...: any): (boolean, ...any)
    local result = table.pack(pcall(callback, ...))
    if not result[1] then
        warn(`[EncounterExtensions] {name}.{step} failed: {result[2]}`)
    end
    return table.unpack(result, 1, result.n)
end

local function getHandlers()
    local handlers = {}
    for _, child in script:GetChildren() do
        if child:IsA("ModuleScript") then
            local success, handler = try(child.Name, "require", require, child)
            if success then
                handlers[child.Name] = handler
            end
        end
    end
    return handlers
end

-- Clears what the client shows for an encounter (name, stage progress, swapped enemies).
local function clearEncounterDisplay(gameClass)
    for _, key in { "EncounterName", "EncounterStage", "EncounterStageCount", "EncounterEnemyTypes" } do
        gameClass.Replica:Set({ key }, nil)
    end
end

function Extensions.Begin(gameClass, restored: {}?)
    local hadExtensions = gameClass.EncounterExtensions and next(gameClass.EncounterExtensions) ~= nil
    gameClass.EncounterExtensions = {}
    clearEncounterDisplay(gameClass)
    local restored = restored or (gameClass.AutoRejoinData and gameClass.AutoRejoinData.EncounterExtensions) or {}
    for name, handler in getHandlers() do
        local success, state = try(name, "Begin", handler.Begin, gameClass, restored[name])
        if success and state then
            gameClass.EncounterExtensions[name] = { Handler = handler, State = state }
        end
    end
    if hadExtensions or next(gameClass.EncounterExtensions) ~= nil then
        gameClass:UpdateMapData()
    end
end

function Extensions.Transform(gameClass, mapData, actData)
    for name, extension in gameClass.EncounterExtensions or {} do
        local success, newMapData, newActData =
            try(name, "Transform", extension.Handler.Transform, gameClass, extension.State, mapData, actData)
        if success then
            mapData, actData = newMapData, newActData
        else
            -- Without its transform the encounter would be half applied, so run the stage
            -- normally.
            gameClass.EncounterExtensions[name] = nil
            if next(gameClass.EncounterExtensions) == nil then
                clearEncounterDisplay(gameClass)
            end
        end
    end
    return mapData, actData
end

function Extensions.GetHealthMultiplier(gameClass): number
    local multiplier = 1
    for _, extension in gameClass.EncounterExtensions or {} do
        multiplier *= extension.State.HealthMultiplier or 1
    end
    return multiplier
end

function Extensions.Reward(gameClass, player, isVictory): {}
    local rewards = {}
    for name, extension in gameClass.EncounterExtensions or {} do
        local success, extensionRewards =
            try(name, "Reward", extension.Handler.Reward, gameClass, extension.State, player, isVictory)
        for _, reward in (success and extensionRewards) or {} do
            table.insert(rewards, reward)
        end
    end
    return rewards
end

function Extensions.Snapshot(gameClass): {}
    local snapshot = {}
    for name, extension in gameClass.EncounterExtensions or {} do
        snapshot[name] = extension.State
    end
    return snapshot
end

return Extensions
