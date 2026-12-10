local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)

local EclipseEventPlayer = {}
EclipseEventPlayer.__index = EclipseEventPlayer

type EclipseEventPlayer = typeof(setmetatable({} :: {}, EclipseEventPlayer))
export type Class = EclipseEventPlayer & GamePlayerClass.Class
export type Parameters = GamePlayerClass.Parameters

function EclipseEventPlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, EclipseEventPlayer) :: Class
    setmetatable(EclipseEventPlayer, GamePlayerClass)

    return self
end

return EclipseEventPlayer
