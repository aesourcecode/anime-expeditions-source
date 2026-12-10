local ServerScriptService = game:GetService("ServerScriptService")
const EnemyInterval = require("./EnemyInterval")

local EnemyPassiveUtils = {}

-- // Stuff
function EnemyPassiveUtils:SafeCall(callback): any
    local success, result = pcall(function()
        return callback()
    end)
    if not success then
        warn(result)
    end
    return success and result
end

function EnemyPassiveUtils:RunInterval(
    enemy: EnemyInterval.Enemy,
    interval: number,
    callback: (TotalExecutions: number) -> number?
): RBXScriptConnection
    return EnemyInterval(enemy, interval, callback)
end

function EnemyPassiveUtils:GetRandomUnits(
    enemy: {},
    params: {
        GameID: string?,
        Amount: number?,
        Range: number?,
        Filter: ((unit: {}) -> boolean)?
    }?
): { any }
    params = params or {}
    local gameId = params.GameID or enemy:GetGameID()
    local amount = params.Amount or 1
    local range = params.Range
    local filter = params.Filter

    local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

    local units = {}
    for _, unit in UnitClass.GetAll(gameId) do
        if not unit or not next(unit) then
            continue
        end
        if range then
            local mag = (enemy:GetCFrame().Position - unit:GetCFrame().Position).Magnitude
            if mag > range then
                continue
            end
        end
        if filter and not filter(unit) then
            continue
        end
        table.insert(units, unit)
    end

    local random = Random.new()
    random:Shuffle(units)

    local output = {}
    for i = 1, math.min(amount, #units) do
        table.insert(output, units[i])
    end
    return output
end

return EnemyPassiveUtils
