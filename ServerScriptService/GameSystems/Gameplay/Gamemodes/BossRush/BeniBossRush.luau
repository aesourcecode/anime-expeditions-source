local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.BossRush.BaseBossRush)

local BossRush = {}
BossRush.__index = BossRush

export type Class = typeof(setmetatable({} :: {}, BossRush)) & GameClass.Class

function BossRush.new(params: GameClass.Parameters?): Class
    params.Settings = TableUtils.Merge(params.Settings or {}, {
        PortalCount = 6,
        MinGatesBeforeBoss = 2,
        CardElements = { "Flame", "Light", "Dark" },
        BossName = "Crimson Captain",
        BossModelName = "BenimaruEVO(Boss)",
        MainBossParameters = {
            Mechanics = { InfernalMechanic = {} }
        }
    })
    local self = setmetatable(BaseGamemode.new(params) :: any, BossRush) :: Class
    setmetatable(BossRush, BaseGamemode)

    return self
end

return BossRush
