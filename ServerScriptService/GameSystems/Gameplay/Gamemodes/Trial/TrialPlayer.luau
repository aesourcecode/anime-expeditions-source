local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TrialHotbar = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Trial.TrialHotbar)

local TrialPlayer = {}
TrialPlayer.__index = TrialPlayer

type TrialPlayer = typeof(setmetatable(
    {} :: {
        HotbarClass: TrialHotbar.Class
    },
    TrialPlayer
))
export type Class = TrialPlayer & GamePlayerClass.Class
export type Parameters = GamePlayerClass.Parameters

function TrialPlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, TrialPlayer) :: Class
    setmetatable(TrialPlayer, GamePlayerClass)
    return self
end

function TrialPlayer.RegisterHotbar(self: Class)
    return GamePlayerClass.RegisterHotbar(self, TrialHotbar)
end

return TrialPlayer
