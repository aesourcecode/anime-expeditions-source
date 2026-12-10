local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)

local GameModifierClass = require(script.Parent.GameModifierClass)

local Traitless = {}
Traitless.__index = Traitless
setmetatable(Traitless, GameModifierClass)

export type Class = GameModifierClass.Class & typeof(setmetatable({} :: {}, Traitless))

function Traitless.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable(GameModifierClass.new(gameClass, modifier, value), Traitless)
    return self
end

function Traitless.Initialize(self: Class)
    local function apply(unit)
        if not unit then
            return warn("trying to initialize traitless with no unit")
        end

        unit:UpdateStats()
        unit:HideTraitAura()
    end

    self.Maid:Add(task.defer(function()
        for _, unit in self.GameClass:GetGamePlayerUnits(true) do
            apply(unit)
        end
    end))

    self.Maid:Add(self.GameClass.UnitAdded:Connect(apply))
end

function Traitless.Destroy(self: Class)
    for _, unit in self.GameClass:GetGamePlayerUnits(true) do
        unit:UpdateStats()
        unit:ShowTraitAura()
    end
    GameModifierClass.Destroy(self)
end

return Traitless
