local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameModifierClass = require(script.Parent.GameModifierClass)
local Types = require(ReplicatedStorage.Shared.Types)

local UpgradeCap = {}
UpgradeCap.__index = UpgradeCap
setmetatable(UpgradeCap, GameModifierClass)

export type Class = GameModifierClass.Class & typeof(setmetatable({} :: {}, UpgradeCap))

function UpgradeCap.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), UpgradeCap)

    return self
end

function UpgradeCap.Initialize(self: Class)
    self.Maid:GiveTask(self.GameClass.GameModifiers:OnGetUpgradeCap(function(params)
        return self.GameClass.GameModifiers:Get(self.Modifier) or 25
    end))
end

return UpgradeCap
