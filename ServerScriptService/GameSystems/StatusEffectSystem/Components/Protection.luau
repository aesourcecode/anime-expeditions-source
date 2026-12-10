--[[
Who may change an effect. Once a unit protects it, only that unit can change, refresh,
take over or consume it: anything that changes another unit's effect asks Allows first.
Protection lapses once the protecting unit is gone.
]]

local Protection = {}
Protection.__index = Protection

export type Class = typeof(setmetatable(
    {} :: {
        ProtectedBy: any?
    },
    Protection
))

function Protection.new(): Class
    return setmetatable({
        ProtectedBy = nil
    }, Protection)
end

function Protection.Set(self: Class, unit)
    self.ProtectedBy = unit
end

function Protection.Allows(self: Class, unit): boolean
    local protector = self.ProtectedBy
    if not protector or not next(protector) or protector.IsDestroying then
        return true
    end
    return protector == unit
end

function Protection.Destroy(_self: Class) end

return Protection
