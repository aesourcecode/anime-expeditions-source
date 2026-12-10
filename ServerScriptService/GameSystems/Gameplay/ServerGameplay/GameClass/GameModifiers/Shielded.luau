local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GameModifierClass = require(script.Parent.GameModifierClass)
local Types = require(ReplicatedStorage.Shared.Types)

local Shielded = {}
Shielded.__index = Shielded
setmetatable(Shielded, GameModifierClass)

export type Class = GameModifierClass.Class & typeof(setmetatable({} :: {}, Shielded))

function Shielded.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), Shielded)

    return self
end

function Shielded.Initialize(self: Class)
    self.Maid:Add(self.GameClass.EnemyAdded:Connect(function(enemy: EnemyClass.Class)
        enemy:AddShield(self.Value)
    end))
end

return Shielded
