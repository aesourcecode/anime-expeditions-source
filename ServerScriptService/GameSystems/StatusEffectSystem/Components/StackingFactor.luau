--[[
A damage factor that grows in stacks: {Base} plus every boost added on top, up to
{MaxBonus} over the base. Boosts add (0.1 + 0.15 = 0.25), matching
StatusEffectClass.AddDamageFactor. Each boost that lands is one stack.
]]

local StackingFactor = {}
StackingFactor.__index = StackingFactor

-- Repeated float additions (0.15 * 5) land just under the cap, which would allow one
-- extra stack
local EPSILON = 1e-9

export type Options = {
    Base: number,
    MaxBonus: number
}

export type Class = typeof(setmetatable(
    {} :: {
        Base: number,
        MaxBonus: number,
        Bonus: number,
        Stacks: number
    },
    StackingFactor
))

function StackingFactor.new(options: Options): Class
    return setmetatable({
        Base = options.Base,
        MaxBonus = options.MaxBonus,
        Bonus = 0,
        Stacks = 0
    }, StackingFactor)
end

function StackingFactor.Get(self: Class): number
    return self.Base + self.Bonus
end

function StackingFactor.GetStacks(self: Class): number
    return self.Stacks
end

function StackingFactor.IsCapped(self: Class): boolean
    return self.Bonus >= self.MaxBonus - EPSILON
end

-- Returns whether it landed (false once the bonus is capped)
function StackingFactor.Add(self: Class, amount: number): boolean
    if self:IsCapped() then
        return false
    end

    self.Bonus = math.min(self.Bonus + amount, self.MaxBonus)
    self.Stacks += 1
    return true
end

-- Back to the base. Returns the stacks removed
function StackingFactor.Reset(self: Class): number
    local stacks = self.Stacks
    self.Bonus = 0
    self.Stacks = 0
    return stacks
end

function StackingFactor.Destroy(_self: Class) end

return StackingFactor
