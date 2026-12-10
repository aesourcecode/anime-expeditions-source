local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameModifierClass = require(script.Parent.GameModifierClass)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local ShortRange = {}
ShortRange.__index = ShortRange
setmetatable(ShortRange, GameModifierClass)

export type Class = GameModifierClass.Class & typeof(setmetatable({} :: {}, ShortRange))

function ShortRange.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), ShortRange)

    return self
end

function ShortRange.Initialize(self: Class)
    for _, gamePlayer in self.GameClass.GamePlayers do
        for _, unit: UnitClass.Class in gamePlayer.GameUnits do
            unit:UpdateStats()
        end
    end

    self.Maid:Add(function()
        for _, gamePlayer in self.GameClass.GamePlayers do
            for _, unit: UnitClass.Class in gamePlayer.GameUnits do
                unit:UpdateStats()
            end
        end
    end)
end

return ShortRange
