local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GameModifierClass = require(script.Parent.GameModifierClass)
local Types = require(ReplicatedStorage.Shared.Types)

local Speedy = {}
Speedy.__index = Speedy
setmetatable(Speedy, GameModifierClass)

export type Class = GameModifierClass.Class & typeof(setmetatable({} :: {}, Speedy))

function Speedy.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), Speedy)

    return self
end

function Speedy.Initialize(self: Class)
    self.Maid:Add(self.GameClass.EnemyAdded:Connect(function(enemy: EnemyClass.Class)
        local defaultSpeed = enemy.Replica.Data.DefaultSpeed
        local multiplier = 1 + (self.Value / 100)
        enemy.Replica:Set({ "DefaultSpeed" }, defaultSpeed * multiplier)
        enemy:SetSpeed(enemy:GetCalculatedSpeed())
    end))
end

return Speedy
