local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local HalloweenTrickHotbar = require(script.Parent.HalloweenTrickHotbar)

local HalloweenTrickPlayer = {}
HalloweenTrickPlayer.__index = HalloweenTrickPlayer

type HalloweenTrickPlayer = typeof(setmetatable(
    {} :: {
        HotbarClass: HalloweenTrickHotbar.Class
    },
    HalloweenTrickPlayer
))
export type Class = HalloweenTrickPlayer & GamePlayerClass.Class
export type Parameters = GamePlayerClass.Parameters

function HalloweenTrickPlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, HalloweenTrickPlayer) :: Class
    setmetatable(HalloweenTrickPlayer, GamePlayerClass)
    return self
end

function HalloweenTrickPlayer.RegisterHotbar(self: Class)
    return GamePlayerClass.RegisterHotbar(self, HalloweenTrickHotbar)
end

return HalloweenTrickPlayer
