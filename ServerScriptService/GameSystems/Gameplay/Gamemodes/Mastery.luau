local ServerScriptService = game:GetService("ServerScriptService")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local Mastery = {}
Mastery.__index = Mastery

type Mastery = typeof(setmetatable(
    {} :: {
        MapData: {
            ProgressionIndex: number
        },
        ActData: {
            ProgressionIndex: number,
            Waves: { [number]: GameClass.EnemyBatch }
        }
    },
    Mastery
))
export type Class = Mastery & GameClass.Class

function Mastery.new(params: GameClass.Parameters?): Class
    local self = setmetatable(GameClass.new(params) :: any, Mastery) :: Class
    setmetatable(Mastery, GameClass)

    return self
end

function Mastery.HasNextStage(self: Class)
    return false
end

return Mastery
