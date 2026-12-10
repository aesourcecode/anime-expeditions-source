local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local TutorialHotbar = require(script.Parent.TutorialHotbar)

local TutorialPlayer = {}
TutorialPlayer.__index = TutorialPlayer

type TutorialPlayer = typeof(setmetatable(
    {} :: {
        HotbarClass: TutorialHotbar.Class
    },
    TutorialPlayer
))
export type Class = TutorialPlayer & GamePlayerClass.Class

function TutorialPlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, TutorialPlayer) :: Class
    setmetatable(TutorialPlayer, GamePlayerClass)
    return self
end

function TutorialPlayer.RegisterHotbar(self: Class)
    return GamePlayerClass.RegisterHotbar(self, TutorialHotbar)
end

return TutorialPlayer
